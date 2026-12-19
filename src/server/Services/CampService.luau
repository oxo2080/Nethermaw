--!strict
-- Obozowiska i źródła wody (01_Swiat_i_Otchlan.md §2, §6, §7). Obozowisko w świecie to model albo część z tagiem „Campfire” i atrybutem
-- CampId (Config/Camps); źródło wody — tag „WaterSource” (atrybut Dirty = true wymusza skażoną wodę). Mapę i modele robi kolega/Studio,
-- serwis sam dokłada do nich podpowiedzi (ProximityPrompt), więc nic w grafice nie trzeba zmieniać.
--
-- Odpoczynek (przytrzymanie „Rest”): pełne HP i stamina, ubrania znów całe (TearService.reset), obozowisko staje się punktem odrodzenia.
-- Pieczenie i gotowanie („Cook”): surowe mięso → upieczone, skażona woda w bukłaku → czysta. Napełnianie („Fill”): bukłak przy źródle;
-- od warstwy Inventory.DirtyWaterFromLayer woda jest skażona (01 §7).
-- Klawisze: Rest = E, Cook = R, Fill = T. Osobne, bo dwa prompty na tym samym klawiszu obok siebie blokują się (działa tylko najbliższy).
-- shortcut: odpoczynek nie przerywa się ruchem ani obrażeniami po przytrzymaniu (puszczenie przycisku przerywa); animacji siedzenia nie ma.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Camps = require(ReplicatedStorage.Shared.Config.Camps)
local Inventory = require(ReplicatedStorage.Shared.Config.Inventory)
local Layers = require(ReplicatedStorage.Shared.Config.Layers)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local InventoryRules = require(ReplicatedStorage.Shared.Util.InventoryRules)
local CampRegistry = require(script.Parent.Parent.Util.CampRegistry)
local CombatTag = require(script.Parent.Parent.Util.CombatTag)
local Notice = require(script.Parent.Parent.Util.Notice)
local CombatService = require(script.Parent.CombatService)
local InventoryService = require(script.Parent.InventoryService)
local SlotService = require(script.Parent.SlotService)
local TearService = require(script.Parent.TearService)

local CampService = {}

local lastRest: { [Player]: number } = {}

local function anchorOf(instance: Instance): BasePart?
	if instance:IsA("BasePart") then
		return instance
	elseif instance:IsA("Model") then
		return instance.PrimaryPart or instance:FindFirstChildWhichIsA("BasePart", true)
	end
	return nil
end

-- Gracz może korzystać, gdy gra żywą postacią i stoi blisko kotwicy (odległość liczy serwer, nie klient).
local function validUser(player: Player, anchor: BasePart): (any?, Model?)
	local character = SlotService.getActiveCharacter(player)
	local model = player.Character
	local humanoid = if model ~= nil then model:FindFirstChildOfClass("Humanoid") else nil
	local root = if model ~= nil then model:FindFirstChild("HumanoidRootPart") else nil
	if
		character == nil
		or model == nil
		or humanoid == nil
		or humanoid.Health <= 0
		or root == nil
		or not root:IsA("BasePart")
	then
		return nil, nil
	end
	if (root.Position - anchor.Position).Magnitude > Inventory.CampInteractDistance + anchor.Size.Magnitude / 2 then
		Notice.send(player, Strings.Notice.TooFar)
		return nil, nil
	end
	return character, model
end

local function makePrompt(
	anchor: BasePart,
	name: string,
	action: string,
	objectText: string,
	hold: number,
	key: Enum.KeyCode,
	offset: number
): ProximityPrompt
	local existing = anchor:FindFirstChild(name)
	if existing ~= nil then
		existing:Destroy()
	end
	local prompt = Instance.new("ProximityPrompt")
	prompt.Name = name
	prompt.ActionText = action
	prompt.ObjectText = objectText
	prompt.HoldDuration = hold
	prompt.MaxActivationDistance = Inventory.PromptDistance
	prompt.RequiresLineOfSight = false
	prompt.KeyboardKeyCode = key
	prompt.UIOffset = Vector2.new(0, offset)
	prompt.Parent = anchor
	return prompt
end

local function rest(player: Player, anchor: BasePart, campId: string)
	local character, model = validUser(player, anchor)
	if character == nil or model == nil then
		return
	end
	if CombatTag.isTagged(player) then
		Notice.send(player, Strings.Notice.RestBusy)
		return
	end
	local now = os.clock()
	if now - (lastRest[player] or -math.huge) < Inventory.RestCooldown then
		Notice.send(player, Strings.Notice.RestWait)
		return
	end
	lastRest[player] = now
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.Health = humanoid.MaxHealth
	CombatService.restoreStamina(model)
	TearService.reset(player) -- zakończony odpoczynek przy ognisku naprawia ubranie (04 §4)
	local changedCamp = character.spawnCamp ~= campId
	character.spawnCamp = campId
	Notice.send(player, Strings.Notice.Rested)
	if changedCamp then
		Notice.send(player, Strings.Notice.RestedSpawn)
	end
end

local function cook(player: Player, anchor: BasePart)
	local character = validUser(player, anchor)
	if character == nil then
		return
	end
	if CombatTag.isTagged(player) then
		Notice.send(player, Strings.Notice.RestBusy)
		return
	end
	local cooked = InventoryRules.cook(character)
	local boiled = InventoryRules.boilWater(character)
	if cooked == 0 and boiled == 0 then
		Notice.send(player, Strings.Notice.NothingToCook)
		return
	end
	if cooked > 0 then
		Notice.send(player, string.format(Strings.Notice.Cooked, cooked))
	end
	if boiled > 0 then
		Notice.send(player, Strings.Notice.Boiled)
	end
	InventoryService.sync(player)
end

local function fill(player: Player, anchor: BasePart)
	local character = validUser(player, anchor)
	if character == nil then
		return
	end
	local dirty = anchor:GetAttribute("Dirty") == true
		or (anchor:GetAttribute("Dirty") == nil and Layers.layerAt(anchor.Position.Y) >= Inventory.DirtyWaterFromLayer)
	if not InventoryRules.fill(character, if dirty then "Dirty" else "Clean") then
		Notice.send(player, Strings.Notice.FillNone)
		return
	end
	Notice.send(player, if dirty then Strings.Notice.FilledDirty else Strings.Notice.Filled)
	InventoryService.sync(player)
end

local function setupCamp(instance: Instance)
	local anchor = anchorOf(instance)
	if anchor == nil then
		warn(`[CampService] {instance:GetFullName()} ma tag {Camps.CampTag}, ale nie ma żadnej części`)
		return
	end
	local campId = instance:GetAttribute("CampId")
	if typeof(campId) ~= "string" then
		campId = Camps.Default
	end
	if Camps.ById[campId] == nil then
		warn(`[CampService] {instance:GetFullName()}: nieznane CampId {campId}`)
		return
	end
	local campName = Strings.Camps[campId] or Strings.Camps.Campfire
	makePrompt(anchor, "RestPrompt", Strings.Camps.Rest, campName, Inventory.RestHoldSeconds, Enum.KeyCode.E, 0).Triggered:Connect(
		function(player)
			rest(player, anchor, campId)
		end
	)
	makePrompt(anchor, "CookPrompt", Strings.Camps.Cook, campName, Inventory.CookHoldSeconds, Enum.KeyCode.R, -64).Triggered:Connect(
		function(player)
			cook(player, anchor)
		end
	)
	CampRegistry.add(campId, anchor)
end

local function setupWater(instance: Instance)
	local anchor = anchorOf(instance)
	if anchor == nil then
		warn(`[CampService] {instance:GetFullName()} ma tag {Camps.WaterTag}, ale nie ma żadnej części`)
		return
	end
	makePrompt(
		anchor,
		"FillPrompt",
		Strings.Camps.FillWater,
		Strings.Camps.WaterSource,
		Inventory.FillHoldSeconds,
		Enum.KeyCode.T,
		0
	).Triggered:Connect(function(player)
		fill(player, anchor)
	end)
end

function CampService.start()
	CollectionService:GetInstanceAddedSignal(Camps.CampTag):Connect(setupCamp)
	for _, instance in CollectionService:GetTagged(Camps.CampTag) do
		setupCamp(instance)
	end
	CollectionService:GetInstanceAddedSignal(Camps.WaterTag):Connect(setupWater)
	for _, instance in CollectionService:GetTagged(Camps.WaterTag) do
		setupWater(instance)
	end
	Players.PlayerRemoving:Connect(function(player)
		lastRest[player] = nil
	end)
end

return CampService
