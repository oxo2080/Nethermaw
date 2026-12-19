--!strict
-- Krótka wiadomość na ekranie gracza (HudController pokazuje ją i gasi). Tekst zawsze z Config/Strings.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)

local Notice = {}

function Notice.send(player: Player, text: string)
	if player.Parent ~= nil then
		Remotes.getEvent(Remotes.Events.Notice):FireClient(player, text)
	end
end

return Notice
