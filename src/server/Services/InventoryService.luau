--!strict
-- Ekwipunek i pasek szybkiego dostępu aktywnej postaci (04_Rzemioslo_i_Postac.md §2/§5, 01_Swiat_i_Otchlan.md §7).
-- Dane żyją w danych postaci (inventory, hotbar, equipped), reguły w Shared/Util/InventoryRules; ten serwis tylko waliduje prośby
-- klienta (InventoryAction), stosuje efekty (jedzenie, picie, broń) i odsyła pełny stan (InventorySync).
-- Klient niczego nie rozstrzyga: nie wybiera efektu ani liczby sztuk poza własnym stosem.
--
-- shortcut: bez upuszczania na ziemię i toreb po śmierci (01 §6) — „Discard” niszczy przedmiot; torby dojdą z mapą.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Inventory = require(ReplicatedStorage.Shared.Config.Inventory)
local ItemArt = require(ReplicatedStorage.Shared.Config.ItemArt)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local InventoryRules = require(ReplicatedStorage.Shared.Util.InventoryRules)
local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local StatMods = require(ReplicatedStorage.Shared.Util.StatMods)
local Notice = require(script.Parent.Parent.Util.Notice)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local CombatService = require(script.Parent.CombatService)
local SlotService = require(script.Parent.SlotService)
local SurvivalService = require(script.Parent.SurvivalService)

type Result = { ok: boolean, message: string? }

local random = Random.new()

local InventoryService = {}

local ACTIONS =
	{ Use = true, UseHotbar = true, Equip = true, Unequip = true, SetHotbar = true, Move = true, Discard = true }

local function result(ok: boolean, message: string?): Result
	return { ok = ok, message = message }
end

-- Pełny stan dla klienta: stosy, pasek (pozycje stosów albo 0), założona broń (pozycja albo 0), waga.
local function snapshot(character: any): { [string]: any }
	local stacks = {}
	for i, stack in character.inventory do
		stacks[i] = {
			id = stack.id,
			count = stack.count,
			uid = stack.uid,
			charges = stack.charges,
			water = stack.water,
			durability = stack.durability,
		}
	end
	local equipped = 0
	local key = character.equipped.weapon
	if key ~= nil then
		local _, index = InventoryRules.find(character, key)
		equipped = index or 0
	end
	return {
		stacks = stacks,
		hotbar = InventoryRules.hotbarList(character),
		equipped = equipped,
		weight = InventoryRules.weight(character),
		maxWeight = Inventory.MaxWeight,
		softWeight = Inventory.SoftWeight,
		slots = Inventory.Slots,
	}
end

function InventoryService.sync(player: Player)
	local character = SlotService.getActiveCharacter(player)
	if character ~= nil and player.Parent ~= nil then
		Remotes.getEvent(Remotes.Events.InventorySync):FireClient(player, snapshot(character))
	end
end

-- Model broni/narzędzia w ręku (Assets/Items/<nazwa z ItemArt.Models>); bez modelu nic nie dodajemy (modele robi kolega).
local function refreshHeld(player: Player)
	local model = player.Character
	local character = SlotService.getActiveCharacter(player)
	if model == nil or character == nil then
		return
	end
	local old = model:FindFirstChild("HeldItem")
	if old ~= nil then
		old:Destroy()
	end
	local key = character.equipped.weapon
	local stack = if key ~= nil then InventoryRules.find(character, key) else nil
	local modelName = if stack ~= nil then ItemArt.Models[stack.id] else nil
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local folder = if assets ~= nil then assets:FindFirstChild("Items") else nil
	local template = if folder ~= nil and modelName ~= nil then folder:FindFirstChild(modelName) else nil
	local arm = model:FindFirstChild("Right Arm")
	if template == nil or arm == nil or not arm:IsA("BasePart") or stack == nil then
		return
	end
	local held = Instance.new("Folder")
	held.Name = "HeldItem"
	local grip = arm:FindFirstChild("RightGripAttachment")
	local origin = if grip ~= nil and grip:IsA("Attachment")
		then grip.WorldCFrame
		else arm.CFrame * CFrame.new(0, -1, 0)
	local offset = ItemArt.Grips[stack.id] or CFrame.identity
	local piece = template:Clone()
	local root: BasePart? = if piece:IsA("Model") then piece.PrimaryPart else piece :: any
	if root == nil or not root:IsA("BasePart") then
		piece:Destroy()
		warn(`[InventoryService] model {modelName} nie ma PrimaryPart ani nie jest MeshPart`)
		return
	end
	for _, part in piece:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
			part.CanCollide = false
			part.CanTouch = false
			part.Massless = true
		end
	end
	root.Anchored = false
	root.CanCollide = false
	root.Massless = true
	if piece:IsA("Model") then
		piece:PivotTo(origin * offset)
	else
		root.CFrame = origin * offset
	end
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = arm
	weld.Part1 = root
	weld.Parent = root
	piece.Parent = held
	held.Parent = model
end

local function heal(player: Player, amount: number)
	local character = SlotService.getActiveCharacter(player)
	local humanoid = if player.Character ~= nil then player.Character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or humanoid == nil or humanoid.Health <= 0 or amount <= 0 then
		return
	end
	humanoid.Health =
		math.min(humanoid.MaxHealth, humanoid.Health + amount * StatMods.multiplier(character, "HealingReceived"))
end

local function useFood(player: Player, character: any, stack: any): Result
	local item = Items.ById[stack.id] :: Items.Item
	local food = item.food :: Items.FoodEffect
	if character.hunger >= 99.9 and (food.heal or 0) <= 0 then
		return result(false, Strings.Notice.NotHungry)
	end
	local name = Strings.Items[stack.id]
	local effect = InventoryRules.eat(character, InventoryRules.keyOf(stack))
	if effect == nil then
		return result(false, Strings.Notice.NotUsable)
	end
	SurvivalService.consume(player, effect.hunger, effect.thirst or 0)
	heal(player, effect.heal or 0)
	if effect.vomitChance ~= nil and random:NextNumber() < effect.vomitChance then
		SurvivalService.vomit(player)
		Notice.send(player, Strings.Notice.SickMeal)
	else
		Notice.send(player, string.format(Strings.Notice.Ate, name))
	end
	return result(true)
end

local function useContainer(player: Player, character: any, stack: any): Result
	if (stack.charges or 0) < 1 then
		return result(false, Strings.Notice.WaterEmpty)
	end
	local effect, water = InventoryRules.sip(character, InventoryRules.keyOf(stack))
	if effect == nil then
		return result(false, Strings.Notice.NotUsable)
	end
	SurvivalService.consume(player, effect.hunger, effect.thirst or 0)
	if water == "Dirty" and random:NextNumber() < Inventory.DirtyWaterVomitChance then
		SurvivalService.vomit(player)
		Notice.send(player, Strings.Notice.SickWater)
	else
		Notice.send(player, Strings.Notice.Drank)
	end
	return result(true)
end

local function equip(player: Player, character: any, stack: any): Result
	local key = InventoryRules.keyOf(stack)
	if character.equipped.weapon == key then
		InventoryRules.equipWeapon(character, nil)
		Notice.send(player, Strings.Notice.Unequipped)
	else
		if not InventoryRules.equipWeapon(character, key) then
			return result(false, Strings.Notice.NotUsable)
		end
		Notice.send(player, string.format(Strings.Notice.Equipped, Strings.Items[stack.id]))
	end
	if player.Character ~= nil then
		CombatService.setWeapon(player.Character, InventoryRules.equippedWeaponId(character))
	end
	refreshHeld(player)
	return result(true)
end

local function useStack(player: Player, character: any, stack: any): Result
	local item = Items.get(stack.id)
	if item == nil then
		return result(false, Strings.Errors.ItemUnknown)
	end
	if item.kind == "Food" then
		return useFood(player, character, stack)
	elseif item.kind == "Container" then
		return useContainer(player, character, stack)
	elseif item.kind == "Weapon" then
		return equip(player, character, stack)
	end
	return result(false, Strings.Notice.NotUsable)
end

-- Liczba całkowita w zakresie albo nil (NaN, ułamki, nie-liczby i nieskończoność odpadają).
local function integerIn(value: unknown, low: number, high: number): number?
	if typeof(value) ~= "number" or value ~= value or value % 1 ~= 0 or value < low or value > high then
		return nil
	end
	return value
end

local function onAction(player: Player, action: unknown, a: unknown, b: unknown): Result
	if not RateLimit.allow(player, "Inventory", 8, 16) then
		return result(false, Strings.Errors.TooFast)
	end
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return result(false, Strings.Errors.NotPlaying)
	end
	if typeof(action) ~= "string" or not ACTIONS[action] then
		return result(false, Strings.Errors.ItemBadAction)
	end
	local humanoid = if player.Character ~= nil then player.Character:FindFirstChildOfClass("Humanoid") else nil
	if humanoid == nil or humanoid.Health <= 0 then
		return result(false, Strings.Errors.ItemBadAction)
	end
	local size = #character.inventory
	local outcome: Result

	if action == "Use" or action == "Equip" or action == "Unequip" then
		local index = integerIn(a, 1, size)
		local stack = if index ~= nil then character.inventory[index] else nil
		if stack == nil then
			return result(false, Strings.Errors.ItemUnknown)
		end
		if action == "Use" then
			outcome = useStack(player, character, stack)
		elseif (Items.get(stack.id) or Items.List[1]).kind ~= "Weapon" then
			outcome = result(false, Strings.Notice.NotUsable)
		else
			local equipped = character.equipped.weapon == InventoryRules.keyOf(stack)
			outcome = if (action == "Equip") == equipped then result(true) else equip(player, character, stack)
		end
	elseif action == "UseHotbar" then
		local slot = integerIn(a, 1, Inventory.HotbarSlots)
		local key = if slot ~= nil then character.hotbar[tostring(slot)] else nil
		local stack = if key ~= nil then InventoryRules.find(character, key) else nil
		if stack == nil then
			return result(false)
		end
		outcome = useStack(player, character, stack)
	elseif action == "SetHotbar" then
		local slot = integerIn(a, 1, Inventory.HotbarSlots)
		local index = integerIn(b, 0, size)
		if slot == nil or index == nil then
			return result(false, Strings.Errors.ItemBadAction)
		end
		local stack = if index > 0 then character.inventory[index] else nil
		outcome =
			result(InventoryRules.setHotbar(character, slot, if stack ~= nil then InventoryRules.keyOf(stack) else nil))
	elseif action == "Move" then
		local from, to = integerIn(a, 1, size), integerIn(b, 1, size)
		outcome = result(from ~= nil and to ~= nil and InventoryRules.move(character, from, to))
	else -- Discard
		local index = integerIn(a, 1, size)
		local stack = if index ~= nil then character.inventory[index] else nil
		local count = integerIn(b, 1, 1000)
		if stack == nil or count == nil then
			return result(false, Strings.Errors.ItemBadAction)
		end
		local wasEquipped = character.equipped.weapon == InventoryRules.keyOf(stack)
		InventoryRules.remove(character, InventoryRules.keyOf(stack), count)
		if wasEquipped and character.equipped.weapon == nil then
			if player.Character ~= nil then
				CombatService.setWeapon(player.Character, nil)
			end
			refreshHeld(player)
		end
		outcome = result(true)
	end

	if outcome.message ~= nil and not outcome.ok then
		Notice.send(player, outcome.message)
	end
	InventoryService.sync(player)
	return outcome
end

-- Dodaje przedmioty aktywnej postaci (łup, nagrody, zakupy). Zwraca, ile weszło; reszta nie zmieściła się (sloty albo waga).
function InventoryService.give(player: Player, id: string, count: number): number
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return 0
	end
	local added = InventoryRules.add(character, id, count)
	if added < count then
		Notice.send(player, Strings.Notice.PackFull)
	end
	InventoryService.sync(player)
	return added
end

function InventoryService.init()
	Remotes.getEvent(Remotes.Events.InventorySync)
	Remotes.getEvent(Remotes.Events.Notice)
	Remotes.getFunction(Remotes.Names.InventoryAction).OnServerInvoke = onAction :: any
end

function InventoryService.start()
	-- Wejście do gry postacią: napraw dane (config mógł się zmienić), wypełnij pasek, pokaż stan i broń w ręku.
	SlotService.onSlotStarted(function(player, character)
		InventoryRules.sanitize(character)
		InventoryRules.autoHotbar(character)
		InventoryService.sync(player)
		refreshHeld(player)
	end)
	-- Odrodzenie = nowe ciało: broń w ręku od nowa (walka bierze broń z danych w CombatService).
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function()
			task.defer(refreshHeld, player)
			task.defer(InventoryService.sync, player)
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
end

return InventoryService
