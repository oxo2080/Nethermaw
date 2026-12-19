--!strict
-- Głód i pragnienie aktywnej postaci (01_Swiat_i_Otchlan.md §7): spadek pasków zależny od warstwy, walki, pływania i statystyk
-- ras/Brzemion, skutki niskich wartości (brak regeneracji, utrata HP, wolniejsza stamina i ruch). Liczby: Config/Survival,
-- reguły: Shared/Util/SurvivalRules. Stan dla HUD idzie atrybutami gracza (Hunger, Thirst, Hungry, Thirsty).
--
-- Jedzenie i picie z ekwipunku wołają consume i vomit (InventoryService); vomit czeka też na Klątwę Wynurzenia.
-- shortcut: sprint nie przyspiesza spadku (nie ma sprintu); Napar Kotwicy dojdzie z rzemiosłem.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Layers = require(ReplicatedStorage.Shared.Config.Layers)
local Survival = require(ReplicatedStorage.Shared.Config.Survival)
local InventoryRules = require(ReplicatedStorage.Shared.Util.InventoryRules)
local StatMods = require(ReplicatedStorage.Shared.Util.StatMods)
local SurvivalRules = require(ReplicatedStorage.Shared.Util.SurvivalRules)
local CombatTag = require(script.Parent.Parent.Util.CombatTag)
local CombatService = require(script.Parent.CombatService)
local SlotService = require(script.Parent.SlotService)

local MAX_DT = 5 -- po dłuższej przerwie (lag serwera) nie nadrabiamy więcej niż tyle sekund naraz

local SurvivalService = {}

local lastTick: { [Player]: number } = {}

local function tickPlayer(player: Player, dt: number)
	local data = SlotService.getActiveCharacter(player)
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if data == nil or character == nil or humanoid == nil or root == nil or humanoid.Health <= 0 then
		return
	end

	local common = Survival.LayerDrain[Layers.layerAt(root.Position.Y)] or 1
	if CombatTag.isTagged(player) then
		common *= Survival.CombatDrain
	end
	if humanoid:GetState() == Enum.HumanoidStateType.Swimming then
		common *= Survival.SwimDrain
	end
	SurvivalRules.step(
		data,
		dt,
		common * StatMods.multiplier(data, "HungerDrain"),
		common * StatMods.multiplier(data, "ThirstDrain")
	)
	local effects = SurvivalRules.effects(data)

	-- HP: maksimum, utrata z głodu, naturalna regeneracja
	local baseMax = math.max(1, math.floor(data.stats.maxHP * StatMods.multiplier(data, "MaxHealth")))
	local targetMax = math.max(1, math.floor(baseMax * effects.maxHealthMult))
	if humanoid.MaxHealth ~= targetMax then
		humanoid.MaxHealth = targetMax
	end
	if effects.hpLossPerSecond > 0 then
		humanoid:TakeDamage(effects.hpLossPerSecond * dt)
	elseif effects.naturalRegen and not CombatTag.isTagged(player) and humanoid.Health < humanoid.MaxHealth then
		local heal = Survival.NaturalRegenPerSecond * StatMods.multiplier(data, "HealingReceived") * dt
		humanoid.Health = math.min(humanoid.MaxHealth, humanoid.Health + heal)
	end

	CombatService.setModifiers(character, effects.staminaRegenMult, effects.maxStaminaMult)
	local walkSpeed = Survival.BaseWalkSpeed
		* StatMods.multiplier(data, "WalkSpeed")
		* effects.moveMult
		* InventoryRules.moveMult(data) -- ciężki plecak spowalnia (Config/Inventory)
	if humanoid.WalkSpeed ~= walkSpeed then
		humanoid.WalkSpeed = walkSpeed
	end

	player:SetAttribute("Hunger", math.floor(data.hunger * 10) / 10)
	player:SetAttribute("Thirst", math.floor(data.thirst * 10) / 10)
	player:SetAttribute("Hungry", effects.hungry)
	player:SetAttribute("Thirsty", effects.thirsty)
end

-- Jedzenie i picie (wartości dodatnie); nil = nic nie zrobiono (gracz w menu).
function SurvivalService.consume(player: Player, hunger: number, thirst: number): boolean
	local data = SlotService.getActiveCharacter(player)
	if data == nil or hunger ~= hunger or thirst ~= thirst or math.abs(hunger) > 1000 or math.abs(thirst) > 1000 then
		return false
	end
	SurvivalRules.consume(data, hunger, thirst)
	return true
end

-- Wymioty: −50% obu pasków (Klątwa Wynurzenia stopnia 2, zatruta mikstura).
function SurvivalService.vomit(player: Player): boolean
	local data = SlotService.getActiveCharacter(player)
	if data == nil then
		return false
	end
	SurvivalRules.vomit(data)
	return true
end

function SurvivalService.start()
	local function onPlayerAdded(player: Player)
		player.CharacterAdded:Connect(function(character)
			lastTick[player] = os.clock()
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if humanoid == nil then
				return
			end
			humanoid.Died:Once(function()
				local data = SlotService.getActiveCharacter(player)
				if data ~= nil then
					data.hunger = math.max(data.hunger, Survival.RespawnFill)
					data.thirst = math.max(data.thirst, Survival.RespawnFill)
				end
			end)
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		lastTick[player] = nil
	end)

	local sinceTick = 0
	RunService.Heartbeat:Connect(function(dt)
		sinceTick += dt
		if sinceTick < Survival.TICK_SECONDS then
			return
		end
		sinceTick = 0
		local now = os.clock()
		for _, player in Players:GetPlayers() do
			local last = lastTick[player]
			lastTick[player] = now
			if last ~= nil then
				tickPlayer(player, math.min(now - last, MAX_DT))
			end
		end
	end)
end

return SurvivalService
