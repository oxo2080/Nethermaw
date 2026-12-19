--!strict
-- Ruch pasywny dekoracji ras i linii (Modele/Living_R6, 20_Zywe_R6.md): uszy, ogony, czułki, skrzydła, grzybnia, liście…
-- Dane ścieżek: Config/PassiveMotion (generuje assets/living/gen_passive_motion.js z Motion.json).
-- Tylko wygląd: nie rusza hitboxów ani standardowej animacji R6 (elementy są Massless, CanCollide = false).
--
-- Element ruchomy dostaje zamiast WeldConstraint stawu Motor6D „PassiveMotor”:
--   Part1 = Part0 * C0 * Transform * C1⁻¹,  C0 = T(pivot),  C1 = spoczynek⁻¹ * T(pivot)
-- czyli bez ruchu element leży dokładnie tam, gdzie leżał z WeldConstraint, a Transform obraca go wokół pivota z Motion.json.
-- Ruch to mnożenie C0 przez deltę (Motor6D.Transform odpada: Animator postaci zeruje je co klatkę, a C0 zostaje — tak działa też
-- WingController). W ViewportFrame (bez symulacji) ustawiamy CFrame ręcznie tym samym wzorem.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Data = require(ReplicatedStorage.Shared.Config.PassiveMotion)
local Living = require(ReplicatedStorage.Shared.Config.Living)

local PassiveMotion = {}

export type Entry = {
	piece: BasePart,
	motor: Motor6D,
	track: Data.Track,
	rot: number,
	pos: number,
	conj: boolean, -- staw skrzydła jest obrócony o 180° wokół Y (MESH_IMPORT_TURN): odbijamy X i Z
	phase: number,
	base: CFrame, -- C0 bez ruchu pasywnego (WingController zmienia C0 skrzydeł przy zwijaniu — bierzemy jego wartość za bazę)
	applied: CFrame?, -- C0 zapisane przez nas w ostatnim kroku; różne od motor.C0 = ktoś inny zmienił bazę
}

local MAX_VECTOR = 0.7 -- część wektorowa kwaternionu po wzmocnieniu (≈ 88°); powyżej ucinamy

local function channel(values: { number }?, i0: number, i1: number, f: number): number
	if values == nil then
		return 0
	end
	local a = values[i0] or 0
	local b = values[i1] or a
	return a + (b - a) * f
end

-- Lokalna delta węzła w chwili t (s): przesunięcie (study) i obrót; wzmocnienie obrotu `rot` skaluje kąt.
local function sample(entry: Entry, t: number): CFrame
	local duration = Data.Duration
	local u = ((t + entry.phase) % duration) / duration * (Data.Samples - 1)
	local i0 = math.floor(u)
	local f = u - i0
	local i1 = i0 + 1
	i0 += 1
	i1 += 1
	local tr = entry.track
	local dx, dy, dz = channel(tr.dx, i0, i1, f), channel(tr.dy, i0, i1, f), channel(tr.dz, i0, i1, f)
	local qx, qy, qz = channel(tr.qx, i0, i1, f), channel(tr.qy, i0, i1, f), channel(tr.qz, i0, i1, f)
	if entry.conj then
		dx, dz, qx, qz = -dx, -dz, -qx, -qz
	end
	local k = entry.rot
	qx, qy, qz = qx * k, qy * k, qz * k
	local mag = math.sqrt(qx * qx + qy * qy + qz * qz)
	if mag > MAX_VECTOR then
		local s = MAX_VECTOR / mag
		qx, qy, qz = qx * s, qy * s, qz * s
		mag = MAX_VECTOR
	end
	local qw = math.sqrt(1 - mag * mag)
	local p = entry.pos
	return CFrame.new(dx * p, dy * p, dz * p, qx, qy, qz, qw)
end

-- Zamienia WeldConstraint akcesorium w ruchomy staw. `rest` = położenie elementu względem części (CFrame części:ToObjectSpace(element)).
-- Zwraca nil, gdy klucz nie ma ścieżki albo ścieżka jest dla innej części (wtedy zostaje zwykły weld).
function PassiveMotion.joint(part: BasePart, piece: BasePart, rest: CFrame, key: string): Motor6D?
	local binding = Data.Bindings[key]
	if binding == nil or binding.pivot == nil or binding.part ~= part.Name then
		return nil
	end
	local pivot = CFrame.new(binding.pivot)
	local motor = Instance.new("Motor6D")
	motor.Name = "PassiveMotor"
	motor.Part0 = part
	motor.Part1 = piece
	motor.C0 = pivot
	motor.C1 = rest:Inverse() * pivot
	motor.Parent = piece
	piece:SetAttribute("PassiveKey", key)
	return motor
end

-- Skrzydło z Assets/WingsV2 ma już własny Motor6D „WingMotor” (zawias, zamykanie robi WingController); ruch idzie w Transform.
function PassiveMotion.markWing(wingPiece: BasePart, setId: string, role: string)
	if Data.Bindings[setId .. ":" .. role] ~= nil then
		wingPiece:SetAttribute("PassiveKey", setId .. ":" .. role)
	end
end

-- Wpis ruchu dla jednego elementu (albo nil, gdy element nie ma ścieżki). `seed` przesuwa fazę, żeby postacie nie machały jednocześnie.
function PassiveMotion.entryFor(piece: Instance, seed: number?): Entry?
	local key = piece:GetAttribute("PassiveKey")
	if not (piece:IsA("BasePart") and typeof(key) == "string") then
		return nil
	end
	local binding = Data.Bindings[key]
	local motor = piece:FindFirstChild(if binding and binding.joint then binding.joint else "PassiveMotor")
	local track = if binding then Data.Tracks[binding.track] else nil
	if binding and motor and motor:IsA("Motor6D") and track then
		return {
			piece = piece,
			motor = motor,
			track = track,
			rot = binding.rot or 1,
			pos = binding.pos or 1,
			conj = binding.joint ~= nil,
			-- lewe i prawe skrzydło dzielą fazę, żeby machały razem
			phase = ((seed or 0) * Living.PhaseStep) % Data.Duration,
			base = motor.C0,
			applied = nil,
		}
	end
	return nil
end

-- Zbiera ruchome elementy z folderu „Look” postaci. includeWings = false pomija skrzydła (ich C0 zapisuje WingController,
-- żeby dwa skrypty nie nadpisywały sobie stawu — Delta poniżej).
function PassiveMotion.collect(model: Model, seed: number?, includeWings: boolean?): { Entry }
	local entries: { Entry } = {}
	local look = model:FindFirstChild("Look")
	if look == nil then
		return entries
	end
	for _, piece in look:GetChildren() do
		local entry = PassiveMotion.entryFor(piece, seed)
		if entry ~= nil and (includeWings ~= false or not entry.conj) then
			table.insert(entries, entry)
		end
	end
	return entries
end

-- Delta ruchu skrzydła w chwili t; scale 0..1 tłumi ruch (skrzydła zwinięte przy biegu i walce).
function PassiveMotion.delta(entry: Entry, t: number, scale: number): CFrame
	local identity = CFrame.new()
	return identity:Lerp(sample(entry, t), math.clamp(scale, 0, 1))
end

-- Jeden krok animacji. viewport = true: ręczne CFrame (ViewportFrame nie symuluje Motor6D); false: zapis motor.C0 = baza * ruch.
function PassiveMotion.step(entries: { Entry }, t: number, viewport: boolean)
	for _, entry in entries do
		local motor = entry.motor
		if entry.applied == nil or motor.C0 ~= entry.applied then
			entry.base = motor.C0 -- ktoś inny (WingController) ustawił C0: to nowa baza
		end
		local moved = entry.base * sample(entry, t)
		if viewport then
			local part0 = motor.Part0
			if part0 ~= nil then
				entry.piece.CFrame = part0.CFrame * moved * motor.C1:Inverse()
			end
		else
			motor.C0 = moved
			entry.applied = moved
		end
	end
end

-- Wraca do pozy bez ruchu (martwa postać, daleko od kamery).
function PassiveMotion.rest(entries: { Entry })
	for _, entry in entries do
		if entry.applied ~= nil and entry.motor.C0 == entry.applied then
			entry.motor.C0 = entry.base
		end
		entry.applied = nil
	end
end

-- Samotest: spoczynek (Transform = identity) nie przesuwa elementu, a ruch obraca go wokół pivota (pivot stoi w miejscu).
function PassiveMotion.selfTest(): number
	local fails = 0
	local function check(ok: boolean, label: string)
		if not ok then
			fails += 1
			warn(`[PassiveMotion.selfTest] {label}`)
		end
	end
	local part = Instance.new("Part")
	part.CFrame = CFrame.new(5, 3, -2) * CFrame.Angles(0, 1, 0)
	local piece = Instance.new("Part")
	local rest = CFrame.new(0.3, 1.1, 0.7) * CFrame.Angles(0.2, math.pi, 0)
	piece.CFrame = part.CFrame * rest
	local pivot = CFrame.new(0.2, 0.9, 0.6)
	local C0 = pivot
	local C1 = rest:Inverse() * pivot
	local rotated = part.CFrame * C0 * CFrame.Angles(0, 0.5, 0) * C1:Inverse()
	local still = part.CFrame * C0 * CFrame.identity * C1:Inverse()
	check((still.Position - piece.Position).Magnitude < 1e-4, "spoczynek przesuwa element")
	check((rotated.Position - piece.Position).Magnitude > 1e-3, "ruch nie rusza elementu")
	-- punkt pivota w układzie elementu zostaje w miejscu
	local pivotInPiece = piece.CFrame:PointToObjectSpace((part.CFrame * pivot).Position)
	local before = piece.CFrame:PointToWorldSpace(pivotInPiece)
	local after = rotated:PointToWorldSpace(pivotInPiece)
	check((before - after).Magnitude < 1e-4, "pivot się przesunął")
	for key, binding in Data.Bindings do
		check(Data.Tracks[binding.track] ~= nil, `brak ścieżki dla {key}`)
	end
	part:Destroy()
	piece:Destroy()
	return fails
end

return PassiveMotion
