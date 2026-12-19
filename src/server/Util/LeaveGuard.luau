--!strict
-- Reguła wyjścia z wyprawy (zmiana postaci, menu główne, zmiana serwera z gry): nie w walce i tylko w bezpiecznym miejscu
-- (warstwa z LeaveSafeLayers albo w promieniu obozowiska). Serwer sprawdza to przy każdej prośbie; UI czyta tylko atrybut LeaveBlock.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Layers = require(ReplicatedStorage.Shared.Config.Layers)
local ServersConfig = require(ReplicatedStorage.Shared.Config.Servers)
local Strings = require(ReplicatedStorage.Shared.Config.Strings)
local CampRegistry = require(script.Parent.CampRegistry)
local CombatTag = require(script.Parent.CombatTag)

local LeaveGuard = {}

-- nil = wolno; "combat" / "wild" = blokada (klucz dla UI).
function LeaveGuard.block(player: Player): string?
	if CombatTag.isTagged(player) then
		return "combat"
	end
	local character = player.Character
	local root = if character ~= nil then character:FindFirstChild("HumanoidRootPart") else nil
	if root == nil or not root:IsA("BasePart") then
		return nil -- nie ma postaci w świecie: nie ma czego chronić
	end
	if ServersConfig.LeaveSafeLayers[Layers.layerAt(root.Position.Y)] then
		return nil
	end
	if CampRegistry.isNear(root.Position, ServersConfig.LeaveCampRadius) then
		return nil
	end
	return "wild"
end

-- Komunikat błędu dla blokady (nil = wolno).
function LeaveGuard.message(player: Player): string?
	local reason = LeaveGuard.block(player)
	if reason == "combat" then
		return Strings.Errors.LeaveInCombat
	elseif reason == "wild" then
		return Strings.Errors.LeaveAwayFromCamp
	end
	return nil
end

return LeaveGuard
