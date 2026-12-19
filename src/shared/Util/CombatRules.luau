--!strict
-- Czyste reguły walki (02_Walka_i_Implanty.md): geometria trafień i rozstrzygnięcie ciosu. Bez Instancji i czasu —
-- CombatService podaje dane, więc całość da się sprawdzić samotestem.

local Combat = require(script.Parent.Parent.Config.Combat)

export type Outcome = "dodged" | "blocked" | "guardBroken" | "hit" | "critical"

-- Część stanu obrońcy, którą reguły czytają i zmieniają.
export type Defender = {
	blocking: boolean,
	invulnerable: boolean, -- klatki nietykalności uniku
	stamina: number,
	critNext: boolean, -- po Złamaniu Gardy następny cios to Krytyk
}

export type Result = { outcome: Outcome, damage: number, staminaLost: number }

local CombatRules = {}

local function planar(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

-- Czy `target` jest w stożku przed `origin` (zasięg i połowa kąta w stopniach); liczy się płaszczyzna pozioma.
function CombatRules.inCone(origin: CFrame, target: Vector3, range: number, halfAngleDeg: number): boolean
	local offset = planar(target - origin.Position)
	local distance = offset.Magnitude
	if distance > range then
		return false
	end
	if distance < 1e-3 then
		return true
	end
	local look = planar(origin.LookVector)
	if look.Magnitude < 1e-3 then
		return false
	end
	return look.Unit:Dot(offset.Unit) >= math.cos(math.rad(halfAngleDeg))
end

-- Blok chroni tylko z przodu: atakujący musi stać przed obrońcą (półpłaszczyzna).
function CombatRules.isFrontal(defender: CFrame, attackerPosition: Vector3): boolean
	local offset = planar(attackerPosition - defender.Position)
	local look = planar(defender.LookVector)
	if offset.Magnitude < 1e-3 or look.Magnitude < 1e-3 then
		return true
	end
	return look.Unit:Dot(offset.Unit) > 0
end

-- Rozstrzyga cios w obrońcę i zmienia jego stamina / critNext. Bez zmiany HP — to robi serwis.
function CombatRules.resolve(defender: Defender, damage: number, frontal: boolean): Result
	if defender.invulnerable then
		return { outcome = "dodged", damage = 0, staminaLost = 0 }
	end
	if defender.blocking and frontal then
		local cost = damage * Combat.Block.staminaPerDamage
		if defender.stamina - cost <= 0 then
			local lost = defender.stamina
			defender.stamina = 0
			defender.critNext = true
			return { outcome = "guardBroken", damage = 0, staminaLost = lost }
		end
		defender.stamina -= cost
		return { outcome = "blocked", damage = 0, staminaLost = cost }
	end
	if defender.critNext then
		defender.critNext = false
		return { outcome = "critical", damage = damage * Combat.CriticalMultiplier, staminaLost = 0 }
	end
	return { outcome = "hit", damage = damage, staminaLost = 0 }
end

-- Samosprawdzenie (Studio przez execute_luau): zwraca liczbę błędów.
function CombatRules.selfTest(): number
	local failures = 0
	local function check(name: string, got: any, expected: any)
		if got ~= expected then
			failures += 1
			warn(`[CombatRules] {name}: {got}, expected {expected}`)
		end
	end
	local function defender(): Defender
		return { blocking = false, invulnerable = false, stamina = 100, critNext = false }
	end

	-- stożek: patrzymy w −Z (domyślny LookVector)
	local origin = CFrame.new(0, 0, 0)
	check("przed nami", CombatRules.inCone(origin, Vector3.new(0, 0, -5), 6, 55), true)
	check("za daleko", CombatRules.inCone(origin, Vector3.new(0, 0, -7), 6, 55), false)
	check("za plecami", CombatRules.inCone(origin, Vector3.new(0, 0, 3), 6, 55), false)
	check("poza kątem", CombatRules.inCone(origin, Vector3.new(5, 0, -1), 6, 55), false)
	check("w kącie", CombatRules.inCone(origin, Vector3.new(2, 0, -4), 6, 55), true)
	check("różnica wysokości ignorowana", CombatRules.inCone(origin, Vector3.new(0, 4, -5), 6, 55), true)
	check("frontalny", CombatRules.isFrontal(origin, Vector3.new(0, 0, -3)), true)
	check("od tyłu", CombatRules.isFrontal(origin, Vector3.new(0, 0, 3)), false)

	local d = defender()
	check("zwykły cios", CombatRules.resolve(d, 10, true).outcome, "hit")
	d = defender()
	d.invulnerable = true
	check("unik", CombatRules.resolve(d, 10, true).outcome, "dodged")
	d = defender()
	d.blocking = true
	local r = CombatRules.resolve(d, 10, true)
	check("blok", r.outcome, "blocked")
	check("blok: stamina", d.stamina, 100 - 10 * Combat.Block.staminaPerDamage)
	check("blok: brak obrażeń", r.damage, 0)
	d = defender()
	d.blocking = true
	check("blok od tyłu nie chroni", CombatRules.resolve(d, 10, false).outcome, "hit")
	d = defender()
	d.blocking = true
	d.stamina = 15
	r = CombatRules.resolve(d, 10, true) -- koszt 20 > 15
	check("złamanie gardy", r.outcome, "guardBroken")
	check("złamanie: stamina 0", d.stamina, 0)
	check("złamanie: krytyk w drodze", d.critNext, true)
	d.blocking = false
	r = CombatRules.resolve(d, 10, true)
	check("krytyk", r.outcome, "critical")
	check("krytyk: obrażenia", r.damage, 10 * Combat.CriticalMultiplier)
	check("krytyk zużyty", d.critNext, false)
	check("kolejny cios zwykły", CombatRules.resolve(d, 10, true).outcome, "hit")
	d = defender()
	d.invulnerable = true
	d.blocking = true
	check("unik przed blokiem", CombatRules.resolve(d, 10, true).outcome, "dodged")
	return failures
end

return CombatRules
