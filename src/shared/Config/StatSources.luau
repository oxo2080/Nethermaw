--!strict
-- Modyfikatory statystyk z wariantów ras i Brzemion (04_Rzemioslo_i_Postac.md §1a–1b). Wartości w %, nazwy z Config/Stats.
-- Rasy mają swoje w Config/Races. Tu są tylko efekty, które da się wyrazić istniejącą statystyką;
-- pozostałe (obrażenia M1, Obciążenie Klątwy, szczęście, światło własne…) dojdą razem z systemami, których dotyczą.

export type StatMod = { stat: string, value: number }

local function mods(list: { { any } }): { StatMod }
	local out = {}
	for _, pair in list do
		table.insert(out, { stat = pair[1], value = pair[2] })
	end
	return out
end

return table.freeze({
	Variants = table.freeze({
		Wayfarer = mods({ { "HungerDrain", -10 }, { "ThirstDrain", -10 } }),
		AlchemistBlood = mods({ { "MaxEssence", 5 } }),
		Striped = mods({ { "WalkSpeed", 3 } }),
		Paleface = mods({ { "MaxStamina", 5 } }),
		WetEye = mods({ { "DarkVision", 10 } }),
		SaltVeined = mods({ { "PoisonDamageTaken", -10 } }),
		Reefling = mods({ { "SwimSpeed", 5 } }),
		Silt = mods({ { "BreathTime", 10 } }),
		Autumnal = mods({ { "FireDamageTaken", -5 } }),
		Quartz = mods({ { "MaxEssence", 5 } }),
		Greystone = mods({ { "MaxHealth", 5 } }),
	}) :: { [string]: { StatMod } },

	Burdens = table.freeze({
		BrittleBones = mods({ { "WalkSpeed", 8 }, { "BluntDamageTaken", 30 } }), -- obrażeń od upadku jeszcze nie ma
		ShortBreath = mods({ { "MaxStamina", -20 } }),
		Ravenous = mods({ { "HungerDrain", 50 }, { "MaxHealth", 10 } }),
		Misfortune = mods({ { "XPGain", 15 } }),
		HotBlood = mods({ { "FireDamageTaken", 50 } }),
		GlassJaw = mods({ { "MaxHealth", -15 }, { "WalkSpeed", 10 } }),
		Branded = mods({ { "MaxEssence", 10 } }),
	}) :: { [string]: { StatMod } },
})
