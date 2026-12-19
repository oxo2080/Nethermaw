--!strict
-- Ruch skrzydeł (Dokumentacja/08, §3): wyłącznie wizualny, po stronie klienta, na podstawie stanu postaci.
-- Bieg lub walka = zawinięte, skok = chwilowo rozpostarte, stanie = rozpostarte (jak statyczny model).
-- Bez latania, bez zmian kolizji i zasięgu (części są Massless i CanCollide = false). Animacja kopiuje klip Fold_Open
-- z paczki (krzywe w Config/WingMotionV2). Obraca się C0 Motor6D (tag "WingMotor") — zawias jest przy wewnętrznej krawędzi skrzydła.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local WingMotionV2 = require(ReplicatedStorage.Shared.Config.WingMotionV2)
local Living = require(ReplicatedStorage.Shared.Config.Living)
local PassiveMotion = require(ReplicatedStorage.Shared.Util.PassiveMotion)

local WingController = {}

local RUN_SPEED = 3 -- studów/s poziomo, od których postać „biegnie"
local JUMP_OPEN_SECONDS = 0.25 -- po lądowaniu skrzydła zostają rozpostarte jeszcze tyle sekund (w powietrzu są rozpostarte cały czas)

type Rig = {
	motors: { Motor6D },
	base: { [Motor6D]: CFrame },
	passive: { [Motor6D]: PassiveMotion.Entry }, -- drżenie skrzydeł (Config/PassiveMotion); C0 skrzydeł zapisuje tylko ten kontroler
	fraction: number, -- 0 = rozpostarte, 1 = zawinięte
	target: string, -- "Open" | "Fold"
	animKind: string?,
	animStart: number,
	animFrom: number,
	jumpUntil: number,
}

local rigs: { [Model]: Rig } = {}

local function curveAt(curve: { number }, u: number): number
	-- krzywa próbkowana co klatkę; u w [0,1] po całym czasie trwania
	local n = #curve
	local x = math.clamp(u, 0, 1) * (n - 1)
	local i = math.floor(x)
	local a = curve[i + 1]
	local b = curve[math.min(i + 2, n)]
	return a + (b - a) * (x - i)
end

local function isFighting(model: Model): boolean
	local player = Players:GetPlayerFromCharacter(model)
	if player == nil then
		return false
	end
	local untilTime = player:GetAttribute("CombatTagUntil")
	if typeof(untilTime) == "number" and untilTime > Workspace:GetServerTimeNow() then
		return true
	end
	local state = player:GetAttribute("CombatState")
	return typeof(state) == "string" and state ~= "Idle"
end

local function track(motor: Motor6D)
	local model = motor:FindFirstAncestorOfClass("Model")
	if model == nil then
		return
	end
	local rig = rigs[model]
	if rig == nil then
		rig = {
			motors = {},
			base = {},
			passive = {},
			fraction = 0,
			target = "Open",
			animKind = nil,
			animStart = 0,
			animFrom = 0,
			jumpUntil = 0,
		}
		rigs[model] = rig
	end
	local r = rig :: Rig
	table.insert(r.motors, motor)
	r.base[motor] = motor.C0
	local player = Players:GetPlayerFromCharacter(model)
	local entry = PassiveMotion.entryFor(motor.Parent :: Instance, if player then player.UserId else 0)
	if entry ~= nil then
		r.passive[motor] = entry
	end
end

-- Czy dekoracje tej postaci się ruszają: żyje i jest blisko kamery (Config/Living).
local function passiveActive(model: Model): boolean
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	local camera = Workspace.CurrentCamera
	return humanoid ~= nil
		and humanoid.Health > 0
		and root ~= nil
		and root:IsA("BasePart")
		and camera ~= nil
		and (root.Position - camera.CFrame.Position).Magnitude <= Living.ActiveDistance
end

local function desired(model: Model, rig: Rig, now: number): string
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart") :: BasePart?
	if humanoid == nil or root == nil then
		return "Open"
	end
	local state = humanoid:GetState()
	if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Freefall then
		rig.jumpUntil = now + JUMP_OPEN_SECONDS
	end
	if now < rig.jumpUntil then
		return "Open"
	end
	local v = root.AssemblyLinearVelocity
	if Vector3.new(v.X, 0, v.Z).Magnitude > RUN_SPEED or isFighting(model) then
		return "Fold"
	end
	return "Open"
end

local function step(model: Model, rig: Rig, now: number)
	local target = desired(model, rig, now)
	if target ~= rig.target then
		rig.target = target
		rig.animKind = if target == "Fold" then "fold" else "open"
		rig.animStart = now
		rig.animFrom = rig.fraction
	end
	local kind = rig.animKind
	if kind ~= nil then
		local fps = WingMotionV2.FPS
		if kind == "fold" then
			local duration = (#WingMotionV2.FoldCurve - 1) / fps
			local u = (now - rig.animStart) / duration
			rig.fraction = rig.animFrom + (1 - rig.animFrom) * curveAt(WingMotionV2.FoldCurve, u)
			if u >= 1 then
				rig.fraction = 1
				rig.animKind = nil
			end
		else
			local duration = (#WingMotionV2.OpenCurve - 1) / fps
			local u = (now - rig.animStart) / duration
			rig.fraction = rig.animFrom * curveAt(WingMotionV2.OpenCurve, u)
			if u >= 1 then
				rig.fraction = 0
				rig.animKind = nil
			end
		end
	end
	local angle = math.rad(WingMotionV2.FoldAngle * rig.fraction)
	local flutter = passiveActive(model)
	for _, motor in rig.motors do
		local base = rig.base[motor]
		local role = motor:GetAttribute("Role")
		if base ~= nil and role ~= "Root" and motor.Parent ~= nil then
			local c0 = base * CFrame.Angles(0, if role == "Left" then angle else -angle, 0)
			local entry = rig.passive[motor]
			if entry ~= nil and flutter then
				c0 *= PassiveMotion.delta(entry, now, 1 - rig.fraction) -- zwinięte skrzydła nie drżą
			end
			motor.C0 = c0
		end
	end
end

function WingController.start()
	for _, motor in CollectionService:GetTagged("WingMotor") do
		track(motor :: Motor6D)
	end
	CollectionService:GetInstanceAddedSignal("WingMotor"):Connect(function(motor)
		track(motor :: Motor6D)
	end)
	RunService.Heartbeat:Connect(function()
		local now = os.clock()
		for model, rig in rigs do
			if model.Parent == nil then
				rigs[model] = nil
				continue
			end
			-- przebudowany wygląd (nowe Motor6D): usuwamy martwe silniki
			for i = #rig.motors, 1, -1 do
				if rig.motors[i].Parent == nil then
					table.remove(rig.motors, i)
				end
			end
			step(model, rig, now)
		end
	end)
end

return WingController
