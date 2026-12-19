--!strict
-- Portret postaci na ekranie wyboru slotu: ten sam Look co w kreatorze i w świecie (Util/SlotLook), z ruchem pasywnym
-- dekoracji ras (Util/PassiveMotion). Animowany jest tylko portret z atrybutem Active = true (wybrany slot); pozostałe to migawki.
-- Atrybuty sterujące: Yaw (docelowy obrót w radianach, wygładzany), Zoom (0 = cała postać, 1 = twarz).
-- Pętla działa tylko, gdy viewport istnieje (rozłączana przy Destroying).
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local CharacterLook = require(ReplicatedStorage.Shared.Util.CharacterLook)
local PassiveMotion = require(ReplicatedStorage.Shared.Util.PassiveMotion)
local SlotLook = require(ReplicatedStorage.Shared.Util.SlotLook)
local PlayerDataTypes = require(ReplicatedStorage.Shared.Types.PlayerData)

type SlotSummary = PlayerDataTypes.SlotSummary

local SlotPortrait = {}

local YAW = math.rad(32) -- lekko od frontu, żeby było widać dekoracje z boku
local DISTANCE_FACTOR = 1.75 -- odległość kamery w wysokościach postaci
local FACE_DISTANCE = 6.5 -- odległość kamery od głowy przy Zoom = 1 (FOV 30)
local SMOOTH = 10 -- szybkość doganiania obrotu i przybliżenia (1/s)

-- distance: odległość kamery w wysokościach postaci (większy kadr dla szerokiego podglądu niż dla małej karty).
function SlotPortrait.new(slot: SlotSummary, size: UDim2, distance: number?): ViewportFrame
	local viewport = Instance.new("ViewportFrame")
	viewport.Name = "Portrait"
	viewport.BackgroundTransparency = 1
	viewport.Size = size
	viewport.Ambient = Color3.fromRGB(150, 150, 160)
	viewport.LightColor = Color3.fromRGB(255, 240, 225)
	local camera = Instance.new("Camera")
	camera.FieldOfView = 30
	camera.Parent = viewport
	viewport.CurrentCamera = camera

	local appearance = slot.appearance
	if appearance == nil then
		return viewport
	end
	task.defer(function() -- po przypięciu portretu do karty (viewport.Parent ustawia wywołujący)
		local template = ReplicatedStorage:WaitForChild(`PreviewRig{appearance.gender}`, 15)
		if template == nil or viewport.Parent == nil then
			return
		end
		local rig = template:Clone() :: Model
		rig:PivotTo(CFrame.identity)
		rig.Parent = viewport
		CharacterLook.apply(rig, SlotLook.build(slot.race, slot.raceLine, slot.raceVariant, appearance))
		rig:PivotTo(CFrame.Angles(0, YAW, 0))
		local center, extent = rig:GetBoundingBox()
		local focus = center.Position
		local head = rig:FindFirstChild("Head") :: BasePart?
		local fullCFrame =
			CFrame.lookAt(focus + Vector3.new(0, extent.Y * 0.05, -extent.Y * (distance or DISTANCE_FACTOR)), focus)
		camera.CFrame = fullCFrame
		local entries = PassiveMotion.collect(rig, slot.index)
		local started = os.clock()
		local yaw, zoom = 0, 0
		local connection = RunService.RenderStepped:Connect(function(dt)
			if viewport.Parent == nil or not viewport:IsDescendantOf(game) then
				return
			end
			local targetYaw = (viewport:GetAttribute("Yaw") :: number?) or 0
			local targetZoom = if viewport:GetAttribute("Zoom") == true then 1 else 0
			local k = math.min(1, dt * SMOOTH)
			local newYaw = yaw + (targetYaw - yaw) * k
			local newZoom = zoom + (targetZoom - zoom) * k
			if math.abs(newYaw - yaw) > 1e-4 then
				rig:PivotTo(CFrame.new(rig:GetPivot().Position) * CFrame.Angles(0, YAW + newYaw, 0))
			end
			if math.abs(newZoom - zoom) > 1e-4 and head ~= nil then
				local faceFocus = head.Position
				local faceCFrame = CFrame.lookAt(faceFocus + Vector3.new(0, 0.15, -FACE_DISTANCE), faceFocus)
				camera.CFrame = fullCFrame:Lerp(faceCFrame, newZoom)
			end
			yaw, zoom = newYaw, newZoom
			if viewport:GetAttribute("Active") == true and #entries > 0 then
				PassiveMotion.step(entries, os.clock() - started, true)
			end
		end)
		viewport.Destroying:Connect(function()
			connection:Disconnect()
		end)
	end)
	return viewport
end

return SlotPortrait
