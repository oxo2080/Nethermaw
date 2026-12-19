--!strict
-- Ruch pasywny dekoracji ras w normalnej grze (Dokumentacja/20_Zywe_R6.md): uszy, ogony, czułki, skrzydła, grzybnia, liście…
-- Tylko wygląd po stronie klienta: bez zmian hitboxów, kolizji i standardowej animacji R6. Postacie dalej niż
-- Config/Living.ActiveDistance od kamery oraz martwe stoją w spoczynku. Ruch idzie przez C0 stawów Motor6D (Util/PassiveMotion).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Living = require(ReplicatedStorage.Shared.Config.Living)
local PassiveMotion = require(ReplicatedStorage.Shared.Util.PassiveMotion)

local PassiveMotionController = {}

type State = { look: Instance?, entries: { PassiveMotion.Entry }, scanned: number, resting: boolean }

local states: { [Model]: State } = setmetatable({}, { __mode = "k" }) :: any

local function rest(state: State)
	if not state.resting then
		state.resting = true
		PassiveMotion.rest(state.entries)
	end
end

local function update(player: Player, now: number, cameraPosition: Vector3)
	local model = player.Character
	if model == nil then
		return
	end
	local state = states[model]
	if state == nil then
		state = { look = nil, entries = {}, scanned = -1e9, resting = false }
		states[model] = state
	end
	local look = model:FindFirstChild("Look")
	if look ~= state.look or (#state.entries == 0 and now - state.scanned > Living.ScanInterval) then
		state.look = look
		state.scanned = now
		state.entries = PassiveMotion.collect(model, player.UserId, false)
		state.resting = false
	end
	if #state.entries == 0 then
		return
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid")
	local root = model:FindFirstChild("HumanoidRootPart")
	if humanoid == nil or humanoid.Health <= 0 or root == nil or not root:IsA("BasePart") then
		rest(state)
		return
	end
	if (root.Position - cameraPosition).Magnitude > Living.ActiveDistance then
		rest(state)
		return
	end
	state.resting = false
	PassiveMotion.step(state.entries, now, false)
end

function PassiveMotionController.start()
	RunService.RenderStepped:Connect(function()
		local camera = Workspace.CurrentCamera
		if camera == nil then
			return
		end
		local now = os.clock()
		local position = camera.CFrame.Position
		for _, player in Players:GetPlayers() do
			update(player, now, position)
		end
	end)
end

return PassiveMotionController
