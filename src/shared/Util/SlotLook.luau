--!strict
-- Jedno źródło wyglądu postaci z zapisu slotu (race / raceLine / raceVariant + appearance): kreator, ekran wyboru slotów
-- i postać w świecie budują się z tego samego Look, więc wylosowany wariant wygląda wszędzie identycznie.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CharacterLook = require(ReplicatedStorage.Shared.Util.CharacterLook)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)

local SlotLook = {}

function SlotLook.build(
	race: string?,
	raceLine: string?,
	raceVariant: string?,
	look: PlayerDataTypes.Appearance,
	tearState: number?
): CharacterLook.Look
	return {
		tearState = tearState,
		race = race,
		lineage = raceLine,
		variant = raceVariant,
		skinTone = look.skinTone,
		hair = look.hair,
		hair2 = look.hair2,
		coat = look.coat,
		headParts = look.headParts,
		traitParts = look.traitParts,
		hairColor = look.hairColor,
		hairCustom = look.hairCustom,
		face = look.face,
		mark2 = look.mark2,
		eyes = look.eyes,
		eyeColor = look.eyeColor,
		eyeCustom = look.eyeCustom,
		brows = look.brows,
		nose = look.nose,
		mouth = look.mouth,
		outfit = look.outfit,
		gender = look.gender,
	}
end

return SlotLook
