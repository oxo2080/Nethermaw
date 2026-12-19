--!strict
-- Podarcie ubrań od obrażeń (Dokumentacja/08, §2). JEDNO miejsce liczące faktycznie utracone HP:
-- każdy spadek Humanoid.Health (cios, głód, cokolwiek) po redukcjach — klient nigdy nie wybiera stopnia.
-- Stan jest przypisany do postaci (slot), nie do konta. Leczenie go nie cofa.
-- Reset: tylko po dokończonym odpoczynku przy ognisku (TearService.reset — ognisko jeszcze nie istnieje) i po śmierci.
-- Nie resetuje się przy zmianie ubrania, Customize ani menu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local CharacterLook = require(ReplicatedStorage.Shared.Util.CharacterLook)
local TearRules = require(ReplicatedStorage.Shared.Util.TearRules)
local SlotService = require(script.Parent.SlotService)

local TearService = {}

local ATTRIBUTE = "TearState"

local function apply(character: Model, outfit: string?, state: number)
	character:SetAttribute(ATTRIBUTE, state)
	CharacterLook.setTear(character, outfit, state)
end

-- Ustawia stan z danych postaci i podpina licznik strat HP.
local function onCharacter(player: Player, character: Model)
	local data = SlotService.getActiveCharacter(player)
	local humanoid = character:WaitForChild("Humanoid", 10) :: Humanoid?
	if data == nil or humanoid == nil or player.Character ~= character then
		return
	end
	local outfit = data.appearance.outfit
	local state = TearRules.stateFor(data.tearDamage or 0)
	apply(character, outfit, state)

	local previous = humanoid.Health
	local previousMax = humanoid.MaxHealth
	humanoid.HealthChanged:Connect(function(health)
		if humanoid.MaxHealth ~= previousMax then
			previousMax = humanoid.MaxHealth -- zmiana maks. HP (ładowanie, Brzemię, głód) to nie obrażenia
			previous = health
			return
		end
		local lost = previous - health
		previous = health
		if lost <= 0 or health <= 0 then
			return -- leczenie albo śmierć (po śmierci stan zeruje się dla nowego ciała)
		end
		local fraction = TearRules.add(data.tearDamage or 0, lost, humanoid.MaxHealth)
		data.tearDamage = fraction
		local newState = TearRules.stateFor(fraction)
		if newState ~= character:GetAttribute(ATTRIBUTE) then
			apply(character, outfit, newState)
		end
	end)
	humanoid.Died:Connect(function()
		data.tearDamage = 0 -- odrodzenie = nowe, całe ubranie
	end)
end

-- Odpoczynek przy ognisku zakończony (ognisko do zrobienia) albo inny reset: ubranie znów całe.
function TearService.reset(player: Player)
	local data = SlotService.getActiveCharacter(player)
	local character = player.Character
	if data == nil then
		return
	end
	data.tearDamage = 0
	if character ~= nil then
		apply(character, data.appearance.outfit, 0)
	end
end

function TearService.start()
	local function track(player: Player)
		player.CharacterAdded:Connect(function(character)
			onCharacter(player, character)
		end)
	end
	for _, player in Players:GetPlayers() do
		track(player)
	end
	Players.PlayerAdded:Connect(track)
end

return TearService
