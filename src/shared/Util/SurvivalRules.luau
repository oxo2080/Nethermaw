--!strict
-- Czyste reguły przetrwania (01_Swiat_i_Otchlan.md §7, liczby w Config/Survival): spadek pasków i skutki niskich wartości.
-- SurvivalService podaje dane postaci i stosuje wynik; tu nie ma Instancji ani czasu, więc da się to sprawdzić samotestem.

local Survival = require(script.Parent.Parent.Config.Survival)

export type State = { hunger: number, thirst: number }

export type Effects = {
	hungry: boolean,
	thirsty: boolean,
	starving: boolean,
	dehydrated: boolean,
	naturalRegen: boolean, -- Głodny = brak naturalnej regeneracji
	hpLossPerSecond: number,
	maxHealthMult: number,
	staminaRegenMult: number,
	maxStaminaMult: number,
	moveMult: number,
}

local SurvivalRules = {}

-- Ile punktów paska ubywa na sekundę przy mnożniku 1 (cały pasek = `minutes` minut).
function SurvivalRules.baseRate(minutes: number): number
	return 100 / (minutes * 60)
end

-- Przesuwa paski o `dt` sekund; `hungerMult` / `thirstMult` to wszystkie mnożniki tempa (warstwa, walka, rasa…).
function SurvivalRules.step(state: State, dt: number, hungerMult: number, thirstMult: number)
	state.hunger = math.clamp(state.hunger - SurvivalRules.baseRate(Survival.HungerMinutes) * hungerMult * dt, 0, 100)
	state.thirst = math.clamp(state.thirst - SurvivalRules.baseRate(Survival.ThirstMinutes) * thirstMult * dt, 0, 100)
end

function SurvivalRules.effects(state: State): Effects
	local low = Survival.LowThreshold
	local hungry = state.hunger < low
	local thirsty = state.thirst < low
	local starving = state.hunger <= 0
	local dehydrated = state.thirst <= 0
	local hpLoss = 0
	if starving then
		hpLoss = if dehydrated then Survival.BothEmptyHpLossPerSecond else Survival.StarvingHpLossPerSecond
	end
	return {
		hungry = hungry,
		thirsty = thirsty,
		starving = starving,
		dehydrated = dehydrated,
		naturalRegen = not hungry,
		hpLossPerSecond = hpLoss,
		maxHealthMult = if starving then Survival.StarvingMaxHealthMult else 1,
		staminaRegenMult = if thirsty then Survival.ThirstyStaminaRegenMult else 1,
		maxStaminaMult = if dehydrated then Survival.DehydratedMaxStaminaMult else 1,
		moveMult = if dehydrated then Survival.DehydratedMoveMult else 1,
	}
end

-- Jedzenie i picie: dodaje do paska (nie ponad 100, nie poniżej 0).
function SurvivalRules.consume(state: State, hunger: number, thirst: number)
	state.hunger = math.clamp(state.hunger + hunger, 0, 100)
	state.thirst = math.clamp(state.thirst + thirst, 0, 100)
end

-- Wymioty: obie wartości spadają o VomitFraction (01 §7: −50% obu pasków).
function SurvivalRules.vomit(state: State)
	state.hunger *= 1 - Survival.VomitFraction
	state.thirst *= 1 - Survival.VomitFraction
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function SurvivalRules.selfTest(): number
	local failures = 0
	local function check(name: string, got: any, expected: any)
		local same = if type(got) == "number" and type(expected) == "number"
			then math.abs(got - expected) < 1e-6
			else got == expected
		if not same then
			failures += 1
			warn(`[SurvivalRules] {name}: {got}, expected {expected}`)
		end
	end
	local s: State = { hunger = 100, thirst = 100 }
	SurvivalRules.step(s, Survival.HungerMinutes * 60, 1, 1)
	check("głód po pełnym czasie", s.hunger, 0)
	check("pragnienie po czasie głodu", s.thirst, 0) -- pragnienie szybsze, więc też zero
	s = { hunger = 100, thirst = 100 }
	SurvivalRules.step(s, Survival.ThirstMinutes * 60, 1, 1)
	check("pragnienie po swoim czasie", s.thirst, 0)
	check("głód w tym czasie", s.hunger, 100 - 100 * Survival.ThirstMinutes / Survival.HungerMinutes)
	s = { hunger = 100, thirst = 100 }
	SurvivalRules.step(s, 60, 2, 0.5)
	check("mnożnik 2 głód", s.hunger, 100 - 2 * 100 / Survival.HungerMinutes)
	check("mnożnik 0,5 pragnienie", s.thirst, 100 - 0.5 * 100 / Survival.ThirstMinutes)
	SurvivalRules.step(s, 1e9, 1, 1)
	check("nie poniżej 0", s.hunger, 0)

	local e = SurvivalRules.effects({ hunger = 100, thirst = 100 })
	check("syty: bez statusów", e.hungry or e.thirsty, false)
	check("syty: regeneracja", e.naturalRegen, true)
	e = SurvivalRules.effects({ hunger = 24.9, thirst = 50 })
	check("Głodny poniżej 25", e.hungry, true)
	check("Głodny: brak regeneracji", e.naturalRegen, false)
	check("Głodny: jeszcze bez utraty HP", e.hpLossPerSecond, 0)
	e = SurvivalRules.effects({ hunger = 25, thirst = 25 })
	check("dokładnie 25 to nie status", e.hungry or e.thirsty, false)
	e = SurvivalRules.effects({ hunger = 0, thirst = 40 })
	check("Głód 0: utrata HP", e.hpLossPerSecond, Survival.StarvingHpLossPerSecond)
	check("Głód 0: −max HP", e.maxHealthMult, Survival.StarvingMaxHealthMult)
	e = SurvivalRules.effects({ hunger = 80, thirst = 10 })
	check("Spragniony: wolniejsza stamina", e.staminaRegenMult, Survival.ThirstyStaminaRegenMult)
	check("Spragniony: pełna stamina max", e.maxStaminaMult, 1)
	e = SurvivalRules.effects({ hunger = 80, thirst = 0 })
	check("Pragnienie 0: −max staminy", e.maxStaminaMult, Survival.DehydratedMaxStaminaMult)
	check("Pragnienie 0: spowolnienie", e.moveMult, Survival.DehydratedMoveMult)
	check("Pragnienie 0 samo nie rani", e.hpLossPerSecond, 0)
	e = SurvivalRules.effects({ hunger = 0, thirst = 0 })
	check("oba 0: szybsza utrata HP", e.hpLossPerSecond, Survival.BothEmptyHpLossPerSecond)

	s = { hunger = 90, thirst = 5 }
	SurvivalRules.consume(s, 30, 50)
	check("jedzenie nie ponad 100", s.hunger, 100)
	check("picie", s.thirst, 55)
	SurvivalRules.vomit(s)
	check("wymioty głód", s.hunger, 50)
	check("wymioty pragnienie", s.thirst, 27.5)
	return failures
end

return SurvivalRules
