--!strict
-- Odświeża atrybut LeaveBlock ("combat" / "wild" / brak) u graczy z postacią w świecie — z niego UI menu wyprawy bierze blokadę.
-- Sama decyzja zapada na serwerze przy prośbie (Util/LeaveGuard); atrybut służy tylko do pokazania powodu.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServersConfig = require(ReplicatedStorage.Shared.Config.Servers)
local LeaveGuard = require(script.Parent.Parent.Util.LeaveGuard)

local LeaveGuardService = {}

function LeaveGuardService.start()
	task.spawn(function()
		while true do
			for _, player in Players:GetPlayers() do
				local block = if player.Character ~= nil then LeaveGuard.block(player) else nil
				if player:GetAttribute("LeaveBlock") ~= block then
					player:SetAttribute("LeaveBlock", block)
				end
			end
			task.wait(ServersConfig.LeaveCheckSeconds)
		end
	end)
end

return LeaveGuardService
