--!strict
-- Znacznik walki (04_Rzemioslo_i_Postac.md §0). Trzymany jako atrybut gracza z czasem wygaśnięcia
-- (czas serwera), więc klient może go pokazać w HUD, a stan jest jeden niezależnie od tego, kto go czyta.
-- Ustawia go tylko serwer: CombatService wywoła tag() przy każdym trafieniu (zadanym i otrzymanym).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Combat = require(ReplicatedStorage.Shared.Config.Combat)

local ATTRIBUTE = "CombatTagUntil"

local CombatTag = {}

function CombatTag.tag(player: Player)
	player:SetAttribute(ATTRIBUTE, Workspace:GetServerTimeNow() + Combat.TAG_SECONDS)
end

function CombatTag.clear(player: Player)
	player:SetAttribute(ATTRIBUTE, nil)
end

function CombatTag.isTagged(player: Player): boolean
	local untilTime = player:GetAttribute(ATTRIBUTE)
	return typeof(untilTime) == "number" and untilTime > Workspace:GetServerTimeNow()
end

return CombatTag
