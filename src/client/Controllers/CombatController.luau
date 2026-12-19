--!strict
-- Wejście walki po stronie klienta (02_Walka_i_Implanty.md §2): klawisze → intencje dla serwera, a polecenia ruchu z serwera
-- (zryw uniku, odrzut) → krótka prędkość na własnej postaci. Cała logika walki jest na serwerze (CombatService);
-- klient niczego nie rozstrzyga. Klawisze: LPM atak, F blok (przytrzymanie), Q unik, PPM feint, G odrzut.

local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Remotes = require(ReplicatedStorage.Shared.Util.Remotes)

local CombatController = {}

local player = Players.LocalPlayer

-- Walka jest aktywna, gdy serwer ustawił postaci staminę (po wejściu do gry slotem, nie w menu).
local function inGame(): boolean
	return player:GetAttribute("MaxStamina") ~= nil and player.Character ~= nil
end

-- Zryw / odrzut: prędkość trzymana przez `duration` sekund (sama zmiana AssemblyLinearVelocity zgasłaby od razu o tarcie postaci).
local function launch(velocity: Vector3, duration: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if root == nil or not root:IsA("BasePart") or humanoid == nil then
		return
	end
	if velocity.Y > 0 then
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
	end
	local attachment = Instance.new("Attachment")
	attachment.Parent = root
	local mover = Instance.new("LinearVelocity")
	mover.Attachment0 = attachment
	mover.RelativeTo = Enum.ActuatorRelativeTo.World
	mover.MaxForce = 1e7
	mover.VectorVelocity = velocity
	mover.Parent = root
	Debris:AddItem(mover, duration)
	Debris:AddItem(attachment, duration)
end

function CombatController.start()
	local actionEvent = Remotes.getEvent(Remotes.Events.CombatAction)

	local function send(action: string, payload: Vector3?)
		if inGame() then
			actionEvent:FireServer(action, payload)
		end
	end

	local context = Instance.new("InputContext")
	context.Name = "Combat"
	context.Parent = ReplicatedStorage

	local function bind(name: string, keyCode: Enum.KeyCode, onPressed: () -> (), onReleased: (() -> ())?)
		local action = Instance.new("InputAction")
		action.Name = name
		action.Type = Enum.InputActionType.Bool
		action.Parent = context
		local binding = Instance.new("InputBinding")
		binding.KeyCode = keyCode
		binding.Parent = action
		action.Pressed:Connect(onPressed)
		if onReleased ~= nil then
			action.Released:Connect(onReleased)
		end
	end

	bind("Attack", Enum.KeyCode.MouseLeftButton, function()
		send("M1")
	end)
	bind("Block", Enum.KeyCode.F, function()
		send("BlockStart")
	end, function()
		send("BlockEnd")
	end)
	bind("Dodge", Enum.KeyCode.Q, function()
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local direction = if humanoid ~= nil and humanoid.MoveDirection.Magnitude > 0.1
			then humanoid.MoveDirection
			else nil
		send("Dodge", direction)
	end)
	bind("Feint", Enum.KeyCode.MouseRightButton, function()
		send("Feint")
	end)
	bind("Knockback", Enum.KeyCode.G, function()
		send("Knockback")
	end)
	context.Enabled = true

	Remotes.getEvent(Remotes.Events.CombatFeedback).OnClientEvent:Connect(function(kind: unknown, data: unknown)
		if kind == "Launch" and typeof(data) == "table" then
			local velocity = (data :: any).velocity
			local duration = (data :: any).duration
			if typeof(velocity) == "Vector3" and typeof(duration) == "number" then
				launch(velocity, math.clamp(duration, 0.05, 1))
			end
		end
	end)
end

return CombatController
