--!strict
-- Zapis i odczyt danych gracza (04_Rzemioslo_i_Postac.md §2, CLAUDE.md §4).
-- Jeden klucz DataStore na konto: "Player_<UserId>" — dane konta + sloty postaci.
-- Blokadę sesji, autosave, ponowienia i zapis przy zamknięciu serwera robi ProfileStore.
-- Reszta kodu gry NIGDY nie dotyka DataStore — czyta/zmienia tylko tabelę z getAccount().

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ProfileStore = require(script.Parent.Parent.Packages.ProfileStore)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local AccountConfig = require(ReplicatedStorage.Shared.Config.Account)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)

type Account = PlayerDataTypes.Account
type Character = PlayerDataTypes.Character

local STORE_NAME = "PlayerData"
local CURRENT_VERSION = 1

local ACCOUNT_TEMPLATE: Account = {
	version = CURRENT_VERSION,
	slotsUnlocked = AccountConfig.FREE_SLOTS,
	variantSpins = AccountConfig.STARTING_SPINS, -- losowania wariantu (wspólne dla konta; start, zakup, kody, gra)
	variantDrafts = {}, -- { [raceId] = variantId }: wariant wylosowany w kreatorze, zanim postać powstanie
	redeemedCodes = {},
	processedReceipts = {},
	settings = {},
	slots = {},
}

-- Domyślna postać; kreator nadpisze rasę, wygląd, Brzemiona i imię.
local CHARACTER_TEMPLATE: Character = {
	name = "",
	createdAt = 0,
	playTime = 0,
	burdens = {},
	grafts = {},
	appearance = {
		gender = "Male",
		hair = 1,
		hair2 = 0,
		coat = 0,
		hairColor = 1,
		face = 1,
		mark2 = 1,
		eyes = 1,
		eyeColor = 1,
		brows = 1,
		nose = 1,
		mouth = 1,
		skinTone = 1,
		outfit = "Recruit",
	},
	stats = { maxHP = 100, maxEssence = 50, maxStamina = 100 },
	tearDamage = 0,
	hunger = 100,
	thirst = 100,
	whistle = "Ash",
	limbs = {
		leftArm = "flesh",
		rightArm = "flesh",
		leftLeg = "flesh",
		rightLeg = "flesh",
		leftEye = "flesh",
		rightEye = "flesh",
	},
	sacrifices = {},
	marks = {},
	permanentBuffs = {},
	knownCircles = {},
	inventory = {},
	hotbar = {},
	nextUid = 1,
	equipped = { armor = {} },
	currency = 0,
	skills = { gathering = 0, smithing = 0, brewing = 0, cooking = 0, alchemy = 0 },
	level = 1,
	xp = 0,
	skillPoints = 0,
	skillTree = {},
	spellMastery = {},
	runePresets = {},
	deepestLayer = 0,
	spawnCamp = "Brink",
}

-- Migracje schematu: MIGRATIONS[n] przerabia dane z wersji n na n+1. Dopisuj przy każdej zmianie schematu.
local MIGRATIONS: { [number]: (any) -> () } = {}

local PlayerDataService = {}

local profiles: { [Player]: any } = {}

local function deepCopy<T>(value: T): T
	if type(value) ~= "table" then
		return value
	end
	local copy = {}
	for k, v in value :: any do
		copy[k] = deepCopy(v)
	end
	return copy :: any
end

-- Dopisuje brakujące pola z szablonu (tylko klucze tekstowe, jak Reconcile w ProfileStore).
local function reconcile(target: { [any]: any }, template: { [any]: any })
	for k, v in template do
		if type(k) == "string" then
			if target[k] == nil then
				target[k] = deepCopy(v)
			elseif type(target[k]) == "table" and type(v) == "table" then
				reconcile(target[k], v)
			end
		end
	end
end

local function migrate(data: any)
	while data.version < CURRENT_VERSION do
		local step = MIGRATIONS[data.version]
		if step == nil then
			error(`[PlayerData] brak migracji z wersji {data.version}`)
		end
		step(data)
		data.version += 1
	end
end

-- Nowa postać jako świeża kopia szablonu (nigdy wspólna referencja między graczami).
function PlayerDataService.newCharacter(): Character
	local character = deepCopy(CHARACTER_TEMPLATE)
	character.createdAt = os.time()
	return character
end

-- Dane konta, gdy profil jest załadowany; nil w trakcie ładowania i po wyjściu gracza.
function PlayerDataService.getAccount(player: Player): Account?
	local profile = profiles[player]
	return if profile ~= nil then profile.Data else nil
end

-- Czeka na załadowanie konta; zwraca nil, jeśli gracz wyszedł wcześniej.
function PlayerDataService.waitForAccount(player: Player): Account?
	while player.Parent == Players and profiles[player] == nil do
		task.wait()
	end
	return PlayerDataService.getAccount(player)
end

-- Profil ProfileStore (tylko dla zakupów: trzeba poczekać, aż zakup trafi do zapisu). Reszta kodu używa getAccount.
function PlayerDataService.waitForProfile(player: Player): any
	PlayerDataService.waitForAccount(player)
	return profiles[player]
end

-- Wołane przy wyjściu gracza, zanim sesja się skończy — zmiany w danych trafiają do ostatniego zapisu
-- (np. kara za wyjście z gry w walce). Kolejność = kolejność rejestracji.
local beforeRelease: { (Player, Account) -> () } = {}

function PlayerDataService.onBeforeRelease(callback: (Player, Account) -> ())
	table.insert(beforeRelease, callback)
end

local playerStore = ProfileStore.New(STORE_NAME, ACCOUNT_TEMPLATE)

local function onPlayerAdded(player: Player)
	local profile = playerStore:StartSessionAsync(
		`Player_{player.UserId}`,
		{
			Cancel = function()
				return player.Parent ~= Players
			end,
		} :: any
	)

	-- Nieudany odczyt NIE może skończyć się graniem na pustym profilu — następny zapis nadpisałby prawdziwe dane.
	if profile == nil then
		if player.Parent == Players then
			player:Kick(Strings.Kick.DataLoadFailed)
		end
		return
	end

	profile:AddUserId(player.UserId) -- RTBF: Roblox może usunąć dane na żądanie gracza
	profile:Reconcile()
	migrate(profile.Data)
	for _, character in profile.Data.slots do
		reconcile(character, CHARACTER_TEMPLATE)
	end

	profile.OnSessionEnd:Connect(function()
		profiles[player] = nil
		if player.Parent == Players then
			player:Kick(Strings.Kick.SessionTakenOver)
		end
	end)

	if player.Parent == Players then
		profiles[player] = profile
		print(`[PlayerData] loaded {player.Name}: slotsUnlocked={profile.Data.slotsUnlocked}`)
	else
		profile:EndSession()
	end
end

function PlayerDataService.start()
	for _, player in Players:GetPlayers() do
		task.spawn(onPlayerAdded, player)
	end
	Players.PlayerAdded:Connect(onPlayerAdded)
	Players.PlayerRemoving:Connect(function(player)
		local profile = profiles[player]
		if profile ~= nil then
			for _, callback in beforeRelease do
				local ok, err = pcall(callback, player, profile.Data)
				if not ok then
					warn(`[PlayerData] beforeRelease failed for {player.Name}: {err}`)
				end
			end
			profile:EndSession()
		end
	end)
end

return PlayerDataService
