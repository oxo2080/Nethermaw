--!strict
-- Drzewko umiejętności (05_Drzewko_Umiejetnosci.md): odblokowanie węzłów za punkty i reset. Serwer waliduje wszystko,
-- klient tylko prosi (UnlockSkill) i pyta o stan (GetSkillTree). Reguły: Shared/Util/SkillRules.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local SkillRules = require(ReplicatedStorage.Shared.Util.SkillRules)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)
local RateLimit = require(script.Parent.Parent.Util.RateLimit)
local SlotService = require(script.Parent.SlotService)
local XpService = require(script.Parent.XpService)

type SkillResult = PlayerDataTypes.SkillResult

local Errors = Strings.Errors

local REASON_MESSAGES: { [string]: string } = {
	unknown = Errors.SkillUnknown,
	owned = Errors.SkillOwned,
	locked = Errors.SkillLocked,
	points = Errors.SkillPoints,
}

local SkillTreeService = {}

local function unlockedList(skillTree: { [string]: boolean }): { string }
	local list = {}
	for nodeId in skillTree do
		table.insert(list, nodeId)
	end
	table.sort(list)
	return list
end

local function state(player: Player): SkillResult
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return { ok = false, message = Errors.NotPlaying }
	end
	return { ok = true, skillPoints = character.skillPoints, unlocked = unlockedList(character.skillTree) }
end

local function onGetSkillTree(player: Player): SkillResult
	if not RateLimit.allow(player, "SkillTree", 4, 8) then
		return { ok = false, message = Errors.TooFast }
	end
	return state(player)
end

local function onUnlockSkill(player: Player, nodeId: unknown): SkillResult
	if not RateLimit.allow(player, "SkillTree", 4, 8) then
		return { ok = false, message = Errors.TooFast }
	end
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return { ok = false, message = Errors.NotPlaying }
	end
	if typeof(nodeId) ~= "string" then
		return { ok = false, message = Errors.SkillUnknown }
	end
	local ok, reason = SkillRules.unlock(character, nodeId)
	if not ok then
		return { ok = false, message = REASON_MESSAGES[reason or "unknown"] }
	end
	XpService.sync(player)
	return state(player)
end

-- Dodaje punkty umiejętności aktywnej postaci (awans Gwizdka: Config/Progression.WHISTLE_PROMOTION_POINTS).
function SkillTreeService.grantPoints(player: Player, points: number)
	local character = SlotService.getActiveCharacter(player)
	if character == nil or typeof(points) ~= "number" or points ~= points or points <= 0 or points > 100 then
		warn(`[SkillTreeService] odrzucone punkty: {points}`)
		return
	end
	character.skillPoints += math.floor(points)
	XpService.sync(player)
end

-- Reset drzewka: zwraca wydane punkty, nie dotyka Ścieżki przemiany ani Brzemion.
-- shortcut: bez remote'a — wywoła go zakup za Robuxy albo przedmiot Łza Paszczy (płatny i darmowy reset, 04 §7), których jeszcze nie ma.
function SkillTreeService.reset(player: Player): number
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return 0
	end
	local refunded = SkillRules.reset(character)
	XpService.sync(player)
	return refunded
end

function SkillTreeService.init()
	Remotes.getFunction(Remotes.Names.UnlockSkill).OnServerInvoke = onUnlockSkill :: any
	Remotes.getFunction(Remotes.Names.GetSkillTree).OnServerInvoke = onGetSkillTree :: any
end

return SkillTreeService
