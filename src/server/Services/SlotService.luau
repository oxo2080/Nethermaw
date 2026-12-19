--!strict
-- Menu główne po stronie serwera (04_Rzemioslo_i_Postac.md §0): lista slotów, gra wybraną postacią,
-- tworzenie i usuwanie postaci, kody. Klient tylko prosi — każdy argument jest tu sprawdzany.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextService = game:GetService("TextService")

local PlayerDataService = require(script.Parent.PlayerDataService)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local Codes = require(script.Parent.Parent.Config.Codes)
local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local Races = require(ReplicatedStorage.Shared.Config.Races)
local Appearance = require(ReplicatedStorage.Shared.Config.Appearance)
local CharacterLook = require(ReplicatedStorage.Shared.Util.CharacterLook)
local SlotLook = require(ReplicatedStorage.Shared.Util.SlotLook)
local TearRules = require(ReplicatedStorage.Shared.Util.TearRules)
local InventoryRules = require(ReplicatedStorage.Shared.Util.InventoryRules)
local Items = require(ReplicatedStorage.Shared.Config.Items)
local CampRegistry = require(script.Parent.Parent.Util.CampRegistry)
local CharacterChoices = require(script.Parent.Parent.Util.CharacterChoices)
local CombatTag = require(script.Parent.Parent.Util.CombatTag)
local LeaveGuard = require(script.Parent.Parent.Util.LeaveGuard)
local DeathPenalty = require(script.Parent.Parent.Util.DeathPenalty)
local Layers = require(ReplicatedStorage.Shared.Config.Layers)

type Account = PlayerDataTypes.Account
type Character = PlayerDataTypes.Character
type SlotSummary = PlayerDataTypes.SlotSummary
type AccountSummary = PlayerDataTypes.AccountSummary
type ActionResult = PlayerDataTypes.ActionResult

local Errors = Strings.Errors
local PLAYTIME_TICK = 30 -- sekundy
local RESPAWN_RETRIES = 5 -- ile razy próbujemy załadować ciało po śmierci, zanim się poddamy
local random = Random.new()
local shuttingDown = false -- wyłączanie serwera to nie ucieczka z walki
local lastY: { [Player]: number } = {} -- wysokość postaci przy jej usunięciu (przy wyjściu gracza postaci już nie ma)

local SlotService = {}

-- Który slot gracz aktualnie gra (klucz "1".."6"); nil = jest w menu.
local activeSlot: { [Player]: string } = {}
local slotStartedCallbacks: { (Player, Character) -> () } = {}

local function fail(message: string): ActionResult
	return { ok = false, message = message }
end

-- Numer slotu od klienta → klucz "1".."6" albo nil, jeśli to nie jest liczba całkowita 1..MAX_SLOTS.
local function toSlotKey(index: unknown): string?
	if typeof(index) ~= "number" or index ~= index or index % 1 ~= 0 then
		return nil
	end
	if index < 1 or index > AccountConfig.MAX_SLOTS then
		return nil
	end
	return tostring(index)
end

local function summarizeSlot(index: number, character: Character): SlotSummary
	return {
		index = index,
		state = "filled",
		name = character.name,
		race = character.race,
		raceLine = character.raceLine,
		raceVariant = character.raceVariant,
		appearance = character.appearance,
		burdens = character.burdens,
		level = character.level,
		whistle = character.whistle,
		deepestLayer = character.deepestLayer,
		playTime = character.playTime,
	}
end

-- Klient dostaje tylko zajęte sloty; o karcie „+” decyduje slotsUnlocked.
local function summarize(account: Account): AccountSummary
	local slots = {}
	for i = 1, AccountConfig.MAX_SLOTS do
		local character = account.slots[tostring(i)]
		if character ~= nil then
			table.insert(slots, summarizeSlot(i, character))
		end
	end
	return { slots = slots, slotsUnlocked = account.slotsUnlocked, variantSpins = account.variantSpins }
end

-- Postać w świecie: R6 (Woman / Man wg płci) z wyglądem ze slotu (Util/CharacterLook). Bez avatara gracza z Robloxa.
-- Model budujemy sami i podajemy jako player.Character — LoadCharacter wziąłby typ ciała z ustawień gry.
local function loadCharacter(player: Player, character: Character)
	local look = character.appearance
	local model =
		Players:CreateHumanoidModelFromDescriptionAsync(CharacterLook.description(look.gender), Enum.HumanoidRigType.R6)
	model.Name = player.Name
	-- Look z Util/SlotLook: ten sam co w kreatorze i na ekranie slotów; podarcie ubrań zostaje po Customize i wejściu do gry.
	CharacterLook.apply(
		model,
		SlotLook.build(
			character.race,
			character.raceLine,
			character.raceVariant,
			look,
			TearRules.stateFor(character.tearDamage or 0)
		)
	)
	-- Odrodzenie przy ostatnim obozowisku (spawnCamp); bez niego przy SpawnLocation albo w punkcie zerowym.
	local camp = CampRegistry.spawnCFrame(character.spawnCamp)
	if camp ~= nil then
		model:PivotTo(camp)
	else
		local spawn = workspace:FindFirstChildWhichIsA("SpawnLocation", true)
		local base = if spawn ~= nil then spawn.CFrame else CFrame.new(0, 5, 0)
		model:PivotTo(base + Vector3.new(0, 4, 0))
	end
	local previous = player.Character
	player.Character = model
	if previous ~= nil then
		previous:Destroy() -- poprzednie ciało (odrodzenie po śmierci)
	end
	model.Parent = workspace
end

-- Pola wyglądu z kreatora / Customize (bez ubrania — to wybór tylko przy tworzeniu).
local APPEARANCE_KEYS = {
	"gender",
	"skinTone",
	"hair",
	"hair2",
	"coat",
	"headParts",
	"traitParts",
	"hairColor",
	"hairCustom",
	"face",
	"mark2",
	"eyes",
	"eyeColor",
	"eyeCustom",
	"brows",
	"nose",
	"mouth",
}

local function success(account: Account, message: string?): ActionResult
	return { ok = true, message = message, account = summarize(account) }
end

-- Imię: 3–20 znaków, litery / spacje / ' / -, zaczyna się literą, przechodzi filtr tekstu Robloxa.
local function validateName(player: Player, raw: unknown): (string?, string?)
	if typeof(raw) ~= "string" or #raw > 100 then
		return nil, Errors.NameLength
	end
	local name = string.match(string.gsub(raw, "%s+", " "), "^%s*(.-)%s*$") or ""
	if #name < AccountConfig.NAME_MIN or #name > AccountConfig.NAME_MAX then
		return nil, Errors.NameLength
	end
	if string.find(name, "[^%a '%-]") ~= nil or string.find(name, "^%a") == nil then
		return nil, Errors.NameChars
	end
	-- Roblox wymaga: tekst widoczny dla innych — maks. jedno zgłoszenie na minutę na gracza.
	if not RateLimit.allow(player, "NameFilter", 1 / 60, 1) then
		return nil, Errors.NameCooldown
	end
	local okFilter, result = pcall(function()
		return TextService:FilterStringAsync(name, player.UserId)
	end)
	if not okFilter then
		return nil, Errors.TryAgain
	end
	local okBroadcast, filtered = pcall(function()
		return result:GetNonChatStringForBroadcastAsync()
	end)
	if not okBroadcast then
		return nil, Errors.TryAgain
	end
	if filtered ~= name then
		return nil, Errors.NameFiltered
	end
	return name, nil
end

local function onGetAccount(player: Player): AccountSummary?
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return nil
	end
	local account = PlayerDataService.waitForAccount(player)
	return if account ~= nil then summarize(account) else nil
end

local function countFilled(account: Account): number
	local count = 0
	for _ in account.slots do
		count += 1
	end
	return count
end

-- Pierwszy wolny klucz slotu, jeśli gracz ma jeszcze wolne miejsce (slotsUnlocked = ile postaci może mieć).
local function freeSlotKey(account: Account): string?
	if countFilled(account) >= account.slotsUnlocked then
		return nil
	end
	for i = 1, AccountConfig.MAX_SLOTS do
		if account.slots[tostring(i)] == nil then
			return tostring(i)
		end
	end
	return nil
end

local function onCreateCharacter(player: Player, payload: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local account = PlayerDataService.getAccount(player)
	if account == nil then
		return fail(Errors.TryAgain)
	end
	if activeSlot[player] ~= nil then
		return fail(Errors.AlreadyPlaying)
	end
	if freeSlotKey(account) == nil then
		return fail(Errors.NoFreeSlot)
	end
	local choices = CharacterChoices.validate(payload)
	if choices == nil then
		return fail(Errors.InvalidChoice)
	end
	-- Imię na końcu: filtr Robloxa ma limit 1 próby na minutę, nie marnujemy go na inne błędy.
	local name, nameError = validateName(player, choices.name)
	if name == nil then
		return fail(nameError or Errors.TryAgain)
	end

	-- Filtr tekstu czeka na odpowiedź — po nim sprawdzamy stan jeszcze raz (gracz mógł wyjść albo zająć slot).
	account = PlayerDataService.getAccount(player)
	local key = if account ~= nil then freeSlotKey(account) else nil
	if account == nil or key == nil then
		return fail(Errors.NoFreeSlot)
	end

	local race = Races.ById[choices.race]
	local character = PlayerDataService.newCharacter()
	character.name = name
	character.race = race.id
	character.raceLine = choices.lineage
	-- Wariant z kreatora (krok Variant); bez szkicu losujemy teraz. Szkic się zużywa.
	character.raceVariant = account.variantDrafts[race.id] or Races.pickVariant(race, random:NextNumber(0, 100))
	account.variantDrafts[race.id] = nil
	character.burdens = choices.burdens
	for _, field in APPEARANCE_KEYS do
		(character.appearance :: any)[field] = (choices :: any)[field]
	end
	character.appearance.outfit = choices.outfit
	for _, item in Appearance.StarterItems do
		InventoryRules.add(character, item.id, item.count)
	end
	for _, outfit in Appearance.Outfits do
		if outfit.id == choices.outfit then
			for _, item in outfit.items do
				InventoryRules.add(character, item.id, item.count)
			end
		end
	end
	-- Pasek: broń, bukłak, jedzenie, narzędzia; startowa broń od razu w ręku.
	InventoryRules.autoHotbar(character)
	for _, stack in character.inventory do
		local item = Items.get(stack.id)
		if item ~= nil and item.kind == "Weapon" then
			InventoryRules.equipWeapon(character, InventoryRules.keyOf(stack))
			break
		end
	end
	account.slots[key] = character

	local result = success(account, Strings.Success.CharacterCreated)
	result.created = summarizeSlot(tonumber(key) :: number, character)
	return result
end

local function onDeleteCharacter(player: Player, index: unknown, typedName: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local key = toSlotKey(index)
	local account = PlayerDataService.getAccount(player)
	if key == nil or account == nil or account.slots[key] == nil then
		return fail(Errors.SlotUnavailable)
	end
	if activeSlot[player] ~= nil then
		return fail(Errors.AlreadyPlaying)
	end
	if typeof(typedName) ~= "string" or #typedName > 100 then
		return fail(Errors.DeleteNameMismatch)
	end
	local typed = string.match(typedName, "^%s*(.-)%s*$") or ""
	if string.lower(typed) ~= string.lower(account.slots[key].name) then
		return fail(Errors.DeleteNameMismatch)
	end
	account.slots[key] = nil
	return success(account, Strings.Success.CharacterDeleted)
end

local function onRedeemCode(player: Player, rawCode: unknown): ActionResult
	if not RateLimit.allow(player, "Code", 5 / 60, 5) then
		return fail(Errors.CodeCooldown)
	end
	local account = PlayerDataService.getAccount(player)
	if account == nil then
		return fail(Errors.TryAgain)
	end
	if typeof(rawCode) ~= "string" or #rawCode > 32 then
		return fail(Errors.CodeInvalid)
	end
	local code = string.upper(string.match(rawCode, "^%s*(.-)%s*$") or "")
	local entry = Codes[code]
	if entry == nil then
		return fail(Errors.CodeInvalid)
	end
	if account.redeemedCodes[code] then
		return fail(Errors.CodeUsed)
	end
	if entry.expiresAt ~= nil and os.time() > entry.expiresAt then
		return fail(Errors.CodeExpired)
	end
	local message = Strings.Success.CodeSlot
	if entry.reward == "slot" then
		if account.slotsUnlocked >= AccountConfig.MAX_SLOTS then
			return fail(Errors.CodeSlotMax)
		end
		account.slotsUnlocked += 1
	elseif entry.reward == "spins" then
		local amount = entry.amount or 1
		account.variantSpins += amount
		message = string.format(Strings.Success.CodeSpins, amount)
	end
	account.redeemedCodes[code] = true
	return success(account, message)
end

-- Wspólne sprawdzenie dla akcji na istniejącej postaci (Customize): slot zajęty i gracz jest w menu.
local function ownedSlot(player: Player, index: unknown): (Account?, string?, string?)
	local key = toSlotKey(index)
	local account = PlayerDataService.getAccount(player)
	if key == nil or account == nil or account.slots[key] == nil then
		return nil, nil, Errors.SlotUnavailable
	end
	if activeSlot[player] ~= nil then
		return nil, nil, Errors.AlreadyPlaying
	end
	return account, key, nil
end

-- Customize: zmiana wyglądu istniejącej postaci (ciało, skóra, włosy, twarz, oczy, usta). Darmowa.
local function onUpdateAppearance(player: Player, index: unknown, payload: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local account, key, err = ownedSlot(player, index)
	if account == nil or key == nil then
		return fail(err or Errors.TryAgain)
	end
	local slot = account.slots[key]
	local appearance = CharacterChoices.validateAppearance(payload, slot.race, slot.raceLine)
	if appearance == nil then
		return fail(Errors.InvalidChoice)
	end
	for _, field in APPEARANCE_KEYS do
		(slot.appearance :: any)[field] = (appearance :: any)[field]
	end
	return success(account, Strings.Success.AppearanceSaved)
end

-- Customize: ponowne losowanie wariantu za 1 spin (szanse jak w kreatorze, mogą wypaść te same).
local function onRerollVariant(player: Player, index: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local account, key, err = ownedSlot(player, index)
	if account == nil or key == nil then
		return fail(err or Errors.TryAgain)
	end
	if account.variantSpins < 1 then
		return fail(Errors.NoSpins)
	end
	local character = account.slots[key]
	local race = Races.ById[character.race or ""]
	if race == nil then
		return fail(Errors.TryAgain)
	end
	account.variantSpins -= 1
	character.raceVariant = Races.pickVariant(race, random:NextNumber(0, 100))
	local result = success(account)
	result.created = summarizeSlot(tonumber(key) :: number, character)
	return result
end

-- Kreator → krok Variant: wariant-szkic dla rasy. Pierwsze losowanie jest darmowe i zapisane na koncie
-- (zamknięcie kreatora go nie zmienia); reroll = 1 spin. Szkic zużywa onCreateCharacter.
local function onDraftVariant(player: Player, raceId: unknown, reroll: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local account = PlayerDataService.getAccount(player)
	local race = if typeof(raceId) == "string" then Races.ById[raceId] else nil
	if account == nil or race == nil or race.hidden or typeof(reroll) ~= "boolean" then
		return fail(Errors.InvalidChoice)
	end
	if activeSlot[player] ~= nil then
		return fail(Errors.AlreadyPlaying)
	end
	local current = account.variantDrafts[race.id]
	if reroll then
		if account.variantSpins < 1 then
			return fail(Errors.NoSpins)
		end
		account.variantSpins -= 1
		current = nil
	end
	if current == nil then
		current = Races.pickVariant(race, random:NextNumber(0, 100))
		account.variantDrafts[race.id] = current
	end
	local result = success(account)
	result.variant = current
	return result
end

local function onPlaySlot(player: Player, index: unknown): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local key = toSlotKey(index)
	local account = PlayerDataService.getAccount(player)
	if key == nil or account == nil or account.slots[key] == nil then
		return fail(Errors.SlotUnavailable)
	end
	if activeSlot[player] ~= nil then
		return fail(Errors.AlreadyPlaying)
	end
	activeSlot[player] = key
	local ok = pcall(loadCharacter, player, account.slots[key])
	if not ok then
		activeSlot[player] = nil
		return fail(Errors.TryAgain)
	end
	for _, callback in slotStartedCallbacks do
		task.spawn(callback, player, account.slots[key])
	end
	return success(account)
end

-- Powrót do menu bez ponownego dołączania: postać znika ze świata, zapis zostaje, slot się zwalnia. Serwer sam sprawdza walkę.
local function onLeaveToMenu(player: Player): ActionResult
	if not RateLimit.allow(player, "Menu", 4, 8) then
		return fail(Errors.TooFast)
	end
	local account = PlayerDataService.getAccount(player)
	if account == nil or activeSlot[player] == nil then
		return fail(Errors.NotPlaying)
	end
	local blocked = LeaveGuard.message(player) -- walka albo poza bezpiecznym miejscem (Util/LeaveGuard)
	if blocked ~= nil then
		return fail(blocked)
	end
	activeSlot[player] = nil
	lastY[player] = nil
	local model = player.Character
	player.Character = nil
	if model ~= nil then
		model:Destroy()
	end
	return success(account)
end

-- Klucz slotu, którym gracz gra (dla innych serwisów); nil = gracz jest w menu.
function SlotService.getActiveSlot(player: Player): string?
	return activeSlot[player]
end

-- Dane postaci, którą gracz gra (żywa tabela z zapisu — zmiany trafiają do ProfileStore); nil = gracz jest w menu.
function SlotService.getActiveCharacter(player: Player): Character?
	local key = activeSlot[player]
	local account = PlayerDataService.getAccount(player)
	return if key ~= nil and account ~= nil then account.slots[key] else nil
end

-- Wołane po wejściu gracza do gry postacią ze slotu (dla serwisów z własnym stanem, np. XpService).
function SlotService.onSlotStarted(callback: (Player, Character) -> ())
	table.insert(slotStartedCallbacks, callback)
end

function SlotService.init()
	-- Postać pojawia się dopiero po wybraniu slotu w menu, nie od razu po wejściu.
	Players.CharacterAutoLoads = false

	Remotes.getFunction(Remotes.Names.GetAccount).OnServerInvoke = onGetAccount :: any
	Remotes.getFunction(Remotes.Names.CreateCharacter).OnServerInvoke = onCreateCharacter :: any
	Remotes.getFunction(Remotes.Names.DeleteCharacter).OnServerInvoke = onDeleteCharacter :: any
	Remotes.getFunction(Remotes.Names.RedeemCode).OnServerInvoke = onRedeemCode :: any
	Remotes.getFunction(Remotes.Names.PlaySlot).OnServerInvoke = onPlaySlot :: any
	Remotes.getFunction(Remotes.Names.LeaveToMenu).OnServerInvoke = onLeaveToMenu :: any
	Remotes.getFunction(Remotes.Names.UpdateAppearance).OnServerInvoke = onUpdateAppearance :: any
	Remotes.getFunction(Remotes.Names.RerollVariant).OnServerInvoke = onRerollVariant :: any
	Remotes.getFunction(Remotes.Names.DraftVariant).OnServerInvoke = onDraftVariant :: any
end

function SlotService.start()
	local function onPlayerAdded(player: Player)
		player.CharacterRemoving:Connect(function(character)
			lastY[player] = character:GetPivot().Position.Y
		end)
		-- Śmierć: kara wg warstwy, w której zginęła postać, potem odrodzenie (CharacterAutoLoads jest wyłączone).
		player.CharacterAdded:Connect(function(character)
			local humanoid = character:WaitForChild("Humanoid") :: Humanoid
			humanoid.Died:Connect(function()
				CombatTag.clear(player) -- po śmierci wyjście z gry nie karze drugi raz
				local dead = SlotService.getActiveCharacter(player)
				if dead ~= nil then
					DeathPenalty.apply(dead, Layers.layerAt(character:GetPivot().Position.Y))
				end
				task.delay(AccountConfig.RESPAWN_DELAY, function()
					-- Nieudane ładowanie ciała (np. błąd HTTP przy awatarze) zostawiałoby gracza bez postaci do końca sesji.
					for attempt = 1, RESPAWN_RETRIES do
						local slot = SlotService.getActiveCharacter(player)
						if player.Parent ~= Players or slot == nil then
							return
						end
						local ok, err = pcall(loadCharacter, player, slot)
						if ok then
							return
						end
						warn(`[SlotService] odrodzenie {player.Name}, próba {attempt}/{RESPAWN_RETRIES}: {err}`)
						task.wait(2 * attempt)
					end
				end)
			end)
		end)
	end
	for _, player in Players:GetPlayers() do
		onPlayerAdded(player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	-- Wyjście z gry w walce = śmierć z karą warstwy (04_Rzemioslo_i_Postac.md §0). Przed zapisem danych gracza.
	PlayerDataService.onBeforeRelease(function(player, account)
		local key = activeSlot[player]
		local character = player.Character
		local y = if character ~= nil then character:GetPivot().Position.Y else lastY[player] or 0
		activeSlot[player] = nil
		lastY[player] = nil
		if shuttingDown or key == nil or account.slots[key] == nil or not CombatTag.isTagged(player) then
			return
		end
		local result = DeathPenalty.apply(account.slots[key], Layers.layerAt(y))
		print(`[Slots] {player.Name} left in combat: layer {result.layer}, lost {result.currencyLost} currency`)
	end)
	game:BindToClose(function()
		shuttingDown = true
	end)

	-- Gołe modele R6 do podglądu w kreatorze, po jednym na płeć (klient klonuje i ubiera przez CharacterLook).
	for _, gender in Appearance.Genders do
		task.spawn(function()
			local ok, rig = pcall(function()
				return Players:CreateHumanoidModelFromDescriptionAsync(
					CharacterLook.description(gender),
					Enum.HumanoidRigType.R6
				)
			end)
			if ok then
				rig.Name = `PreviewRig{gender}`
				rig.Parent = ReplicatedStorage
			else
				warn(`[SlotService] preview rig {gender} failed: {rig}`)
			end
		end)
	end

	-- shortcut: czas gry liczony co 30 s, więc przy wyjściu ginie do 30 s; wystarczy do karty slotu.
	task.spawn(function()
		while true do
			task.wait(PLAYTIME_TICK)
			for player, key in activeSlot do
				local account = PlayerDataService.getAccount(player)
				local character = account and account.slots[key]
				if character ~= nil then
					character.playTime += PLAYTIME_TICK
				end
			end
		end
	end)
end

return SlotService
