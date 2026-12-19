--!strict
-- Jedno miejsce z nazwami RemoteFunction i RemoteEvent. Tworzy je tylko serwer (CLAUDE.md §4), klient na nie czeka.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local FOLDER_NAME = "Remotes"

local Remotes = {}

Remotes.Names = table.freeze({
	GetAccount = "GetAccount",
	PlaySlot = "PlaySlot",
	CreateCharacter = "CreateCharacter",
	DeleteCharacter = "DeleteCharacter",
	RedeemCode = "RedeemCode",
	UpdateAppearance = "UpdateAppearance",
	RerollVariant = "RerollVariant",
	DraftVariant = "DraftVariant",
	BuySpins = "BuySpins",
	UnlockSkill = "UnlockSkill",
	GetSkillTree = "GetSkillTree",
	GetServers = "GetServers", -- lista serwerów z rejestru (ServerListService)
	ChangeServer = "ChangeServer", -- prośba o przejście na serwer po ID; serwer sprawdza cel, walkę i wynik teleportu
	LeaveToMenu = "LeaveToMenu", -- gracz opuszcza świat do menu bez ponownego dołączania (SlotService; serwer sprawdza walkę)
	InventoryAction = "InventoryAction", -- klient prosi o akcję na przedmiocie; serwer waliduje (InventoryService)
})

-- Zdarzenia walki: klient wysyła intencje (CombatAction), serwer odsyła wynik i polecenia ruchu (CombatFeedback).
Remotes.Events = table.freeze({
	CombatAction = "CombatAction",
	CombatFeedback = "CombatFeedback",
	InventorySync = "InventorySync", -- serwer → klient: pełny stan plecaka i paska po każdej zmianie
	Notice = "Notice", -- serwer → klient: krótka wiadomość na ekranie (tekst z Config/Strings)
})

local function serverFolder(): Instance
	local folder = ReplicatedStorage:FindFirstChild(FOLDER_NAME)
	if folder == nil then
		local created = Instance.new("Folder")
		created.Name = FOLDER_NAME
		created.Parent = ReplicatedStorage
		return created
	end
	return folder
end

function Remotes.getFunction(name: string): RemoteFunction
	if RunService:IsServer() then
		local folder = serverFolder()
		local remote = folder:FindFirstChild(name)
		if remote == nil then
			local created = Instance.new("RemoteFunction")
			created.Name = name
			created.Parent = folder
			return created
		end
		return remote :: RemoteFunction
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name) :: RemoteFunction
end

function Remotes.getEvent(name: string): RemoteEvent
	if RunService:IsServer() then
		local folder = serverFolder()
		local remote = folder:FindFirstChild(name)
		if remote == nil then
			local created = Instance.new("RemoteEvent")
			created.Name = name
			created.Parent = folder
			return created
		end
		return remote :: RemoteEvent
	end
	return ReplicatedStorage:WaitForChild(FOLDER_NAME):WaitForChild(name) :: RemoteEvent
end

return Remotes
