--!strict
-- XP i poziomy aktywnej postaci (05_Drzewko_Umiejetnosci.md §1, liczby w Config/Progression).
-- Inne serwisy (walka, zadania, odkrycia) tylko wołają XpService.award — tu jest jedyne miejsce, które zmienia xp/level.
-- Stan dla HUD idzie atrybutami gracza (Level, Xp, XpToNext, SkillPoints): replikują się same, jak CombatTagUntil.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Levels = require(ReplicatedStorage.Shared.Util.Levels)
local Progression = require(ReplicatedStorage.Shared.Config.Progression)
local SlotService = require(script.Parent.SlotService)

local XpService = {}

-- Przepisuje poziom, XP i punkty aktywnej postaci do atrybutów gracza.
function XpService.sync(player: Player)
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return
	end
	player:SetAttribute("Level", character.level)
	player:SetAttribute("Xp", character.xp)
	player:SetAttribute("XpToNext", Levels.xpToNext(character.level) or 0)
	player:SetAttribute("SkillPoints", character.skillPoints)
end

-- Nagradza aktywną postać XP; `layer` (warstwa, w której padł łup) mnoży nagrodę wg Config/Progression.
-- Zwraca liczbę zdobytych poziomów (0 = brak awansu albo nagroda odrzucona).
function XpService.award(player: Player, amount: number, layer: number?): number
	if typeof(amount) ~= "number" or amount ~= amount or amount <= 0 or amount > Progression.MAX_AWARD then
		warn(`[XpService] odrzucona nagroda XP: {amount}`)
		return 0
	end
	local character = SlotService.getActiveCharacter(player)
	if character == nil then
		return 0
	end
	local multiplier = if layer ~= nil then Progression.LayerXpMultiplier[layer] or 1 else 1
	local gained = Levels.addXp(character, math.floor(amount * multiplier))
	XpService.sync(player)
	return gained
end

function XpService.init()
	SlotService.onSlotStarted(function(player)
		XpService.sync(player)
	end)
end

return XpService
