--!strict
-- Walka (02_Walka_i_Implanty.md): M1 z Kopnięciem Kończącym, Blok, Unik, Feint, Złamanie Gardy, Rytm i Odrzut.
-- Serwer jest autorytatywny: klient wysyła tylko intencje (CombatAction), serwer sprawdza stan, stamina i cooldowny,
-- liczy trafienia i odsyła wynik (CombatFeedback). Reguły rozstrzygania ciosu: Shared/Util/CombatRules.
-- Walczący to model z Humanoidem: gracz dostaje stan przy odrodzeniu, potwory przez registerNpc (to samo API co intencje gracza).
--
-- shortcut: bez kompensacji opóźnienia (liczy się czas odebrania intencji, nie znacznik klienta) — dopisać razem z potworami i PvP.
-- shortcut: bez Clash (QTE), Ciosu Mocy, glifów, statusów, powalenia i odcinania kończyn (02 §3–5); ogłuszenie nie spowalnia ruchu.
-- Max HP i max stamina liczy StatMods (rasa, wariant, Brzemiona); skutki głodu i pragnienia nakłada SurvivalService przez setModifiers.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)
local Layers = require(ReplicatedStorage.Shared.Config.Layers)
local CombatRules = require(ReplicatedStorage.Shared.Util.CombatRules)
local InventoryRules = require(ReplicatedStorage.Shared.Util.InventoryRules)
local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local StatMods = require(ReplicatedStorage.Shared.Util.StatMods)
local CombatTag = require(script.Parent.Parent.Util.CombatTag)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local SlotService = require(script.Parent.SlotService)

export type State = "Idle" | "Windup" | "Recovery" | "Block" | "Dodge" | "Stun" | "GuardBroken"

export type Combatant = {
	model: Model,
	humanoid: Humanoid,
	root: BasePart,
	player: Player?,
	weapon: Combat.Weapon,
	baseMaxStamina: number, -- bez skutków głodu i pragnienia
	maxStamina: number,
	regenMult: number, -- mnożnik regeneracji staminy (Spragniony)
	stamina: number,
	regenAt: number,
	rhythm: number,
	rhythmDecayAt: number,
	state: State,
	stateUntil: number,
	step: number, -- krok serii w toku (od zamachu do ciosu)
	combo: number, -- ile kroków serii już wykonano
	comboUntil: number,
	wantBlock: boolean, -- gracz trzyma Blok (działa, gdy wróci do Idle)
	dodgeReadyAt: number,
	invulnUntil: number,
	critNext: boolean,
	critUntil: number, -- 0 = brak oczekującego Krytyka; inaczej do kiedy trwa (Combat.CriticalWindow)
	published: string,
	publishAt: number,
	parented: boolean, -- czy model był już kiedyś w świecie (nie usuwamy walczącego, który jeszcze nie dostał rodzica)
}

type Target = { model: Model, humanoid: Humanoid, root: BasePart, combatant: Combatant? }

local combatants: { [Model]: Combatant } = {}
local lastAttacker: { [Humanoid]: { attacker: Player?, at: number } } = setmetatable({}, { __mode = "k" }) :: any
local killCallbacks: { (Model, Player?) -> () } = {}
local KNOCKBACK_LAUNCH_SECONDS = 0.3 -- jak długo odrzut pcha gracza (klient trzyma prędkość tyle czasu)
local KILL_CREDIT_SECONDS = 15 -- zabójstwo liczy się, jeśli ostatni cios padł nie dawniej niż tyle sekund temu

local CombatService = {}

local feedbackEvent: RemoteEvent

local function now(): number
	return os.clock()
end

local function isFinite(n: number): boolean
	return n == n and math.abs(n) < 1e6
end

local function setState(c: Combatant, state: State, duration: number?)
	c.state = state
	c.stateUntil = if duration ~= nil then now() + duration else math.huge
end

-- Wraca do Idle albo od razu do Bloku, jeśli gracz dalej trzyma klawisz.
local function toIdle(c: Combatant)
	if c.wantBlock and c.stamina > 0 then
		setState(c, "Block", nil)
	else
		setState(c, "Idle", nil)
	end
end

local function spend(c: Combatant, amount: number)
	c.stamina = math.max(0, c.stamina - amount)
	c.regenAt = now() + Combat.Stamina.regenDelay
end

local function gainRhythm(c: Combatant)
	c.rhythm = math.min(Combat.Rhythm.max, c.rhythm + Combat.Rhythm.perHit)
	c.rhythmDecayAt = now() + Combat.Rhythm.decayDelay
end

local function tag(c: Combatant)
	if c.player ~= nil then
		CombatTag.tag(c.player)
	end
end

local function feedback(c: Combatant, kind: string, data: { [string]: any }?)
	if c.player ~= nil then
		feedbackEvent:FireClient(c.player, kind, data)
	end
end

-- Gracz może zmienić prędkość własnej postaci tylko u siebie (klient jest jej właścicielem sieciowym), więc dla graczy
-- serwer odsyła polecenie ruchu, a potwory (własność serwera) dostają prędkość od razu.
local function launch(c: Combatant, velocity: Vector3, duration: number)
	if c.player ~= nil then
		feedback(c, "Launch", { velocity = velocity, duration = duration })
	else
		c.root.AssemblyLinearVelocity = velocity
	end
end

local function trackKill(target: Target, attacker: Player?)
	local info = lastAttacker[target.humanoid]
	if info ~= nil then
		info.attacker = attacker
		info.at = now()
		return
	end
	lastAttacker[target.humanoid] = { attacker = attacker, at = now() }
	target.humanoid.Died:Once(function()
		local last = lastAttacker[target.humanoid]
		lastAttacker[target.humanoid] = nil
		if last ~= nil and now() - last.at <= KILL_CREDIT_SECONDS then
			for _, callback in killCallbacks do
				task.spawn(callback, target.model, last.attacker)
			end
		end
	end)
end

local function rootOf(model: Model): BasePart?
	local root = model:FindFirstChild("HumanoidRootPart")
	return if root ~= nil and root:IsA("BasePart") then root else nil
end

-- Model z Humanoidem, w którym siedzi dana część (Look i cechy ras są w podfolderach postaci).
local function targetOf(part: Instance): Target?
	local node = part.Parent
	for _ = 1, 6 do
		if node == nil or node == Workspace then
			return nil
		end
		if node:IsA("Model") then
			local humanoid = node:FindFirstChildOfClass("Humanoid")
			local root = rootOf(node)
			if humanoid ~= nil and root ~= nil then
				return { model = node, humanoid = humanoid, root = root, combatant = combatants[node] }
			end
		end
		node = node.Parent
	end
	return nil
end

local function isSafeFromPlayer(attacker: Combatant, target: Target): boolean
	if attacker.player == nil or target.combatant == nil or target.combatant.player == nil then
		return false
	end
	return Combat.PvpSafeLayers[Layers.layerAt(target.root.Position.Y)] == true
end

local function findTargets(c: Combatant, range: number, halfAngle: number): { Target }
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { c.model }
	local box = c.root.CFrame * CFrame.new(0, 0, -range / 2)
	local parts = Workspace:GetPartBoundsInBox(box, Vector3.new(range * 1.8, 7, range), params)
	local seen: { [Model]: boolean } = {}
	local found: { Target } = {}
	for _, part in parts do
		local target = targetOf(part)
		if target ~= nil and not seen[target.model] then
			seen[target.model] = true
			if
				target.humanoid.Health > 0
				and CombatRules.inCone(c.root.CFrame, target.root.Position, range, halfAngle)
				and not isSafeFromPlayer(c, target)
			then
				table.insert(found, target)
			end
		end
	end
	return found
end

-- Cios w cel: rozstrzyga obronę, zmienia HP, stamina, ogłuszenie i Rytm. Zwraca wynik rozstrzygnięcia.
local function applyHit(attacker: Combatant, target: Target, damage: number, knockback: number?): CombatRules.Result
	local victim = target.combatant
	local result: CombatRules.Result
	if victim ~= nil then
		local defender: CombatRules.Defender = {
			blocking = victim.state == "Block",
			invulnerable = now() < victim.invulnUntil,
			stamina = victim.stamina,
			critNext = victim.critNext,
		}
		result =
			CombatRules.resolve(defender, damage, CombatRules.isFrontal(victim.root.CFrame, attacker.root.Position))
		if defender.stamina < victim.stamina then
			victim.regenAt = now() + Combat.Stamina.regenDelay
		end
		victim.stamina = defender.stamina
		victim.critNext = defender.critNext
	else
		result = { outcome = "hit", damage = damage, staminaLost = 0 }
	end

	tag(attacker)
	if victim ~= nil then
		tag(victim)
	end
	if result.outcome == "dodged" then
		if victim ~= nil then
			feedback(victim, "Dodged", nil)
		end
		return result
	end

	gainRhythm(attacker)
	if result.outcome == "hit" or result.outcome == "critical" then
		target.humanoid:TakeDamage(result.damage)
		trackKill(target, attacker.player)
		if victim ~= nil then
			gainRhythm(victim)
			if victim.state ~= "GuardBroken" then
				setState(victim, "Stun", Combat.HitStun) -- trafienie przerywa zamach i blokuje akcje
			end
		end
		if knockback ~= nil then
			local push = attacker.root.CFrame.LookVector * knockback
			if victim ~= nil then
				launch(victim, Vector3.new(push.X, 18, push.Z), KNOCKBACK_LAUNCH_SECONDS)
			else
				target.root.AssemblyLinearVelocity = Vector3.new(push.X, 18, push.Z)
			end
		end
	elseif result.outcome == "guardBroken" and victim ~= nil then
		gainRhythm(victim)
		setState(victim, "GuardBroken", Combat.Block.guardBreakStun)
	end
	if victim ~= nil then
		feedback(victim, "Contact", { outcome = result.outcome, damage = result.damage, taken = true })
	end
	feedback(attacker, "Contact", { outcome = result.outcome, damage = result.damage, taken = false })
	return result
end

local function strike(c: Combatant)
	local weapon = c.weapon
	local step = weapon.combo[c.step]
	for _, target in findTargets(c, weapon.range, weapon.halfAngle) do
		applyHit(c, target, step.damage, step.knockback)
	end
	c.combo = if c.step >= #weapon.combo then 0 else c.step
	c.comboUntil = now() + step.recovery + weapon.comboWindow
	setState(c, "Recovery", step.recovery)
end

local function startAttack(c: Combatant)
	if c.state ~= "Idle" then
		return
	end
	if now() > c.comboUntil then
		c.combo = 0
	end
	local weapon = c.weapon
	if c.stamina < weapon.staminaCost then
		return
	end
	spend(c, weapon.staminaCost)
	c.step = c.combo + 1
	setState(c, "Windup", weapon.combo[c.step].windup)
end

local function startDodge(c: Combatant, direction: Vector3?)
	if c.state ~= "Idle" and c.state ~= "Block" and c.state ~= "Recovery" then
		return -- z Windup ucieka się Feintem, a ogłuszony nie robi uniku
	end
	local t = now()
	if t < c.dodgeReadyAt or c.stamina < Combat.Dodge.staminaCost then
		return
	end
	spend(c, Combat.Dodge.staminaCost)
	c.dodgeReadyAt = t + Combat.Dodge.cooldown
	c.invulnUntil = t + Combat.Dodge.iframes
	setState(c, "Dodge", Combat.Dodge.duration)

	local dir = Vector3.zero
	if direction ~= nil then
		dir = Vector3.new(direction.X, 0, direction.Z)
	end
	if dir.Magnitude < 0.1 then
		local back = c.root.CFrame.LookVector
		dir = Vector3.new(-back.X, 0, -back.Z) -- bez kierunku: odskok do tyłu
	end
	launch(c, dir.Unit * Combat.Dodge.speed, Combat.Dodge.launchSeconds)
end

local function startFeint(c: Combatant)
	if c.state ~= "Windup" or c.stamina < Combat.Feint.staminaCost then
		return
	end
	spend(c, Combat.Feint.staminaCost)
	setState(c, "Recovery", Combat.Feint.recovery) -- zamach przerwany, seria bez zmian
end

local function startKnockback(c: Combatant)
	if c.state ~= "Idle" and c.state ~= "Recovery" and c.state ~= "Block" then
		return
	end
	local cost = Combat.Rhythm.knockbackCost
	if c.rhythm < cost then
		return
	end
	c.rhythm -= cost
	local affected = 0
	local params = OverlapParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { c.model }
	local seen: { [Model]: boolean } = {}
	for _, part in Workspace:GetPartBoundsInRadius(c.root.Position, Combat.Knockback.radius, params) do
		local target = targetOf(part)
		if target ~= nil and not seen[target.model] then
			seen[target.model] = true
			local victim = target.combatant
			if target.humanoid.Health > 0 and not isSafeFromPlayer(c, target) then
				local away = Vector3.new(
					target.root.Position.X - c.root.Position.X,
					0,
					target.root.Position.Z - c.root.Position.Z
				)
				local velocity = (if away.Magnitude > 0.1 then away.Unit else c.root.CFrame.LookVector)
						* Combat.Knockback.force
					+ Vector3.new(0, 20, 0)
				if victim == nil then
					target.root.AssemblyLinearVelocity = velocity
					affected += 1
				else
					local blocked = victim.state == "Block"
						and CombatRules.isFrontal(victim.root.CFrame, c.root.Position)
					if not blocked and now() >= victim.invulnUntil then
						if victim.state ~= "GuardBroken" then
							setState(victim, "Stun", Combat.Knockback.stun)
						end
						launch(victim, velocity, KNOCKBACK_LAUNCH_SECONDS)
						affected += 1
					end
					tag(victim)
				end
			end
		end
	end
	tag(c)
	-- Zablokowany albo chybiony Odrzut ogłusza rzucającego (02 §2).
	setState(c, if affected > 0 then "Recovery" else "Stun", if affected > 0 then 0.3 else Combat.Knockback.selfStun)
end

-- Jedyne wejście dla akcji walczącego — używa go zarówno klient (przez remote), jak i AI potworów.
function CombatService.perform(c: Combatant, action: string, direction: Vector3?)
	if c.humanoid.Health <= 0 then
		return
	end
	if action == "M1" then
		startAttack(c)
	elseif action == "BlockStart" then
		c.wantBlock = true
		if c.state == "Idle" and c.stamina > 0 then
			setState(c, "Block", nil)
		end
	elseif action == "BlockEnd" then
		c.wantBlock = false
		if c.state == "Block" then
			setState(c, "Idle", nil)
		end
	elseif action == "Dodge" then
		startDodge(c, direction)
	elseif action == "Feint" then
		startFeint(c)
	elseif action == "Knockback" then
		startKnockback(c)
	end
end

local ACTIONS: { [string]: boolean } = {
	M1 = true,
	BlockStart = true,
	BlockEnd = true,
	Dodge = true,
	Feint = true,
	Knockback = true,
}

local function onAction(player: Player, action: unknown, payload: unknown)
	if not RateLimit.allow(player, "Combat", Combat.IntentRate, Combat.IntentBurst) then
		return
	end
	if typeof(action) ~= "string" or not ACTIONS[action] then
		return
	end
	local character = player.Character
	local c = if character ~= nil then combatants[character] else nil
	if c == nil then
		return
	end
	local direction: Vector3? = nil
	if typeof(payload) == "Vector3" and isFinite(payload.X) and isFinite(payload.Z) then
		direction = payload
	end
	CombatService.perform(c, action, direction)
end

local function publish(c: Combatant)
	local text = `{math.floor(c.stamina * 10)}|{c.maxStamina}|{math.floor(c.rhythm)}|{c.state}`
	if text == c.published then
		return
	end
	c.published = text
	local holder: Instance = c.player or c.model
	holder:SetAttribute("Stamina", math.floor(c.stamina * 10) / 10)
	holder:SetAttribute("MaxStamina", c.maxStamina)
	holder:SetAttribute("Rhythm", math.floor(c.rhythm))
	holder:SetAttribute("CombatState", c.state)
end

local function update(c: Combatant, dt: number)
	local t = now()
	if c.state == "Windup" and t >= c.stateUntil then
		strike(c)
	elseif
		(c.state == "Recovery" or c.state == "Dodge" or c.state == "Stun" or c.state == "GuardBroken")
		and t >= c.stateUntil
	then
		toIdle(c)
	end
	if c.state == "Block" and c.stamina <= 0 then
		setState(c, "GuardBroken", Combat.Block.guardBreakStun) -- stamina wyczerpana w trakcie bloku
		c.critNext = true
	end
	-- Krytyk po Złamaniu Gardy wygasa, jeśli nikt nie trafi w odpowiednim czasie.
	if not c.critNext then
		c.critUntil = 0
	elseif c.critUntil == 0 then
		c.critUntil = t + Combat.CriticalWindow
	elseif t >= c.critUntil then
		c.critNext = false
		c.critUntil = 0
	end
	-- Gracz dalej trzyma Blok, a stamina wróciła: wracamy do Bloku bez ponownego wciskania klawisza.
	if c.state == "Idle" and c.wantBlock and c.stamina >= Combat.Block.reenterStamina then
		setState(c, "Block", nil)
	end
	if c.state ~= "Block" and t >= c.regenAt then
		c.stamina = math.min(c.maxStamina, c.stamina + Combat.Stamina.regenPerSecond * c.regenMult * dt)
	end
	if t >= c.rhythmDecayAt and c.rhythm > 0 then
		c.rhythm = math.max(0, c.rhythm - Combat.Rhythm.decayPerSecond * dt)
	end
	if t >= c.publishAt then
		c.publishAt = t + Combat.TICK_SECONDS
		publish(c)
	end
end

local function create(model: Model, player: Player?, maxStamina: number, weaponId: string?): Combatant?
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = rootOf(model)
	local weapon = Combat.Weapons[weaponId or Combat.DefaultWeapon]
	if humanoid == nil or root == nil or weapon == nil then
		return nil
	end
	local c: Combatant = {
		model = model,
		humanoid = humanoid,
		root = root,
		player = player,
		weapon = weapon,
		baseMaxStamina = maxStamina,
		maxStamina = maxStamina,
		regenMult = 1,
		stamina = maxStamina,
		regenAt = 0,
		rhythm = 0,
		rhythmDecayAt = 0,
		state = "Idle",
		stateUntil = math.huge,
		step = 0,
		combo = 0,
		comboUntil = 0,
		wantBlock = false,
		dodgeReadyAt = 0,
		invulnUntil = 0,
		critNext = false,
		critUntil = 0,
		published = "",
		publishAt = 0,
		parented = false,
	}
	combatants[model] = c
	publish(c)
	return c
end

-- Skutki przetrwania i innych systemów: mnożnik regeneracji i mnożnik max staminy (stamina nie przekracza nowego maksimum).
function CombatService.setModifiers(model: Model, regenMult: number, maxStaminaMult: number)
	local c = combatants[model]
	if c == nil then
		return
	end
	c.regenMult = math.max(0, regenMult)
	c.maxStamina = math.max(1, math.floor(c.baseMaxStamina * math.max(0, maxStaminaMult)))
	c.stamina = math.min(c.stamina, c.maxStamina)
end

-- Zmiana broni w trakcie gry (założenie z ekwipunku): nil = pięści. Nie zmienia broni w środku ciosu.
function CombatService.setWeapon(model: Model, weaponId: string?): boolean
	local c = combatants[model]
	local weapon = Combat.Weapons[weaponId or Combat.DefaultWeapon]
	if c == nil or weapon == nil or c.state == "Windup" then
		return false
	end
	c.weapon = weapon
	c.step = 0
	c.combo = 0
	return true
end

-- Odpoczynek przy ognisku: pełna stamina.
function CombatService.restoreStamina(model: Model)
	local c = combatants[model]
	if c ~= nil then
		c.stamina = c.maxStamina
	end
end

function CombatService.getCombatant(model: Model): Combatant?
	return combatants[model]
end

-- Rejestruje potwora (lub manekina) jako walczącego: dostaje stamina, blok, unik i resztę akcji przez `perform`.
function CombatService.registerNpc(model: Model, options: { maxStamina: number?, weapon: string? }?): Combatant?
	local opts = options or {}
	return create(model, nil, opts.maxStamina or 100, opts.weapon)
end

function CombatService.remove(model: Model)
	combatants[model] = nil
end

-- Wołane po śmierci potwora albo gracza, gdy ostatni cios zadał gracz: (model ofiary, gracz-zabójca albo nil).
-- Tu podepnie się XP za potwory: XpService.award.
function CombatService.onKill(callback: (Model, Player?) -> ())
	table.insert(killCallbacks, callback)
end

function CombatService.init()
	feedbackEvent = Remotes.getEvent(Remotes.Events.CombatFeedback)
	Remotes.getEvent(Remotes.Events.CombatAction).OnServerEvent:Connect(onAction :: any)
end

function CombatService.start()
	local function onPlayerAdded(player: Player)
		local function onCharacter(character: Model)
			local data = SlotService.getActiveCharacter(player)
			local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
			if player.Character ~= character then
				return -- w międzyczasie przyszło nowe ciało
			end
			if data == nil or humanoid == nil or rootOf(character) == nil then
				warn(
					`[CombatService] {player.Name}: brak danych postaci albo Humanoida, walka wyłączona do odrodzenia`
				)
				return
			end
			local maxHealth = math.max(1, math.floor(data.stats.maxHP * StatMods.multiplier(data, "MaxHealth")))
			humanoid.MaxHealth = maxHealth
			humanoid.Health = maxHealth
			create(
				character,
				player,
				math.max(1, math.floor(data.stats.maxStamina * StatMods.multiplier(data, "MaxStamina"))),
				InventoryRules.equippedWeaponId(data) -- broń założona w ekwipunku; nil = pięści
			)
		end
		player.CharacterAdded:Connect(onCharacter)
		player.CharacterRemoving:Connect(function(character)
			combatants[character] = nil
		end)
		if player.Character ~= nil then
			task.spawn(onCharacter, player.Character)
		end
	end
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)

	RunService.Heartbeat:Connect(function(dt)
		for model, c in combatants do
			if model.Parent ~= nil then
				c.parented = true
			end
			if (c.parented and model.Parent == nil) or c.humanoid.Health <= 0 then
				combatants[model] = nil
			else
				update(c, dt)
			end
		end
	end)
end

return CombatService
