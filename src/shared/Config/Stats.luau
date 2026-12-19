--!strict
-- Statystyki, które mogą zmieniać rasy (a później implanty, mikstury, warianty). 04_Rzemioslo_i_Postac.md §1a.
-- Wartości są w procentach. higherIsBetter mówi, czy dodatnia wartość pomaga graczowi (zielony) czy szkodzi (czerwony).
-- Tekst dla gracza: Strings.Stats[stat] (np. "%s fire damage taken").
-- shortcut: na razie to tylko dane i opis w kreatorze — żaden system jeszcze ich nie stosuje; podłączyć przy walce i przetrwaniu.

export type StatDef = { higherIsBetter: boolean }

return table.freeze({
	MaxHealth = { higherIsBetter = true },
	MaxStamina = { higherIsBetter = true },
	MaxEssence = { higherIsBetter = true },
	EssenceRegen = { higherIsBetter = true },
	WalkSpeed = { higherIsBetter = true },
	SwimSpeed = { higherIsBetter = true },
	ClimbSpeed = { higherIsBetter = true },
	BreathTime = { higherIsBetter = true },
	DarkVision = { higherIsBetter = true },
	HealingReceived = { higherIsBetter = true },
	XPGain = { higherIsBetter = true },
	HungerDrain = { higherIsBetter = false },
	ThirstDrain = { higherIsBetter = false },
	ImplantRecovery = { higherIsBetter = false },
	PostureDamageTaken = { higherIsBetter = false },
	SlashDamageTaken = { higherIsBetter = false },
	BluntDamageTaken = { higherIsBetter = false },
	FireDamageTaken = { higherIsBetter = false },
	PoisonDamageTaken = { higherIsBetter = false },
} :: { [string]: StatDef })
