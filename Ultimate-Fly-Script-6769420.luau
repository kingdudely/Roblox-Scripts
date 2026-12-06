
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local Controls = require(Player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()

local Settings = {
	Flying = false,
	Fast = false,
	Smooth = false,

	SlowSpeed = 100,
	FastSpeed = 275,

	Responsiveness = 15,
	MaxAngularVelocity = 30,

	KeybindsEnabled = true,
	FlyKey = Enum.KeyCode.E,
	SpeedKey = Enum.KeyCode.LeftControl,
}

local Connection
local Attachment
local Velocity
local Orientation
local Humanoid
local Root
local Character

local OriginalAutoRotate
local OriginalPlatformStand
local OriginalEvaluateStateMachine
local OriginalHumanoidState

local WaitingFor

-- UI helpers

local function Create(Class, Properties, Parent)
	local Object = Instance.new(Class)

	for Property, Value in Properties do
		Object[Property] = Value
	end

	Object.Parent = Parent
	return Object
end

local function Round(Object, Radius)
	Create("UICorner", {
		CornerRadius = UDim.new(0, Radius or 8),
	}, Object)
end

local function Style(Object)
	Object.BackgroundColor3 = Color3.fromRGB(35, 35, 43)
	Object.TextColor3 = Color3.fromRGB(240, 240, 245)
	Object.Font = Enum.Font.Gotham
	Object.TextSize = 13
	Round(Object)
end

local function MakeButton(Parent, Text)
	local Button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		Text = Text,
		AutoButtonColor = true,
	}, Parent)

	Style(Button)
	return Button
end

local function MakeLabel(Parent, Text)
	return Create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Text = Text,
		TextColor3 = Color3.fromRGB(170, 170, 185),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, Parent)
end

local function MakeInputRow(Parent, LabelText, InitialValue, Callback)
	local Row = Create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 32),
	}, Parent)

	Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
	}, Row)

	Create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -88, 1, 0),
		Text = LabelText,
		TextColor3 = Color3.fromRGB(220, 220, 230),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, Row)

	local Input = Create("TextBox", {
		Size = UDim2.fromOffset(80, 30),
		Text = tostring(InitialValue),
		PlaceholderText = "Speed",
		ClearTextOnFocus = false,
	}, Row)

	Style(Input)

	Input.FocusLost:Connect(function()
		local Value = tonumber(Input.Text)

		if Value then
			Value = math.clamp(math.floor(Value), 1, 1000)
			Callback(Value)
		end

		Input.Text = tostring(Callback())
	end)

	return Input
end

-- GUI

local GUI = Create("ScreenGui", {
	Name = "FlightController",
	ResetOnSpawn = false,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
}, Player:WaitForChild("PlayerGui"))

local Window = Create("Frame", {
	Name = "Window",
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromOffset(280, 0),
	AutomaticSize = Enum.AutomaticSize.Y,
	BackgroundColor3 = Color3.fromRGB(23, 23, 29),
	BorderSizePixel = 0,
}, GUI)

Round(Window, 12)

Create("UIStroke", {
	Color = Color3.fromRGB(65, 65, 78),
	Thickness = 1,
}, Window)

Create("UIPadding", {
	PaddingTop = UDim.new(0, 12),
	PaddingBottom = UDim.new(0, 12),
	PaddingLeft = UDim.new(0, 12),
	PaddingRight = UDim.new(0, 12),
}, Window)

Create("UIListLayout", {
	SortOrder = Enum.SortOrder.LayoutOrder,
	Padding = UDim.new(0, 8),
}, Window)

Create("UIDragDetector", {}, Window)

Create("TextLabel", {
	LayoutOrder = 0,
	Size = UDim2.new(1, 0, 0, 26),
	BackgroundTransparency = 1,
	Text = "Flight Controller",
	TextColor3 = Color3.new(1, 1, 1),
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
}, Window)

local FlyButton = MakeButton(Window, "Fly: OFF")
FlyButton.LayoutOrder = 1

local SpeedButton = MakeButton(Window, "Mode: SLOW")
SpeedButton.LayoutOrder = 2

local SmoothButton = MakeButton(Window, "Smooth: OFF")
SmoothButton.LayoutOrder = 3

local SettingsLabel = MakeLabel(Window, "SPEED SETTINGS")
SettingsLabel.LayoutOrder = 4

MakeInputRow(Window, "Slow speed", Settings.SlowSpeed, function(Value)
	if Value then
		Settings.SlowSpeed = Value
		return Value
	end
	return Settings.SlowSpeed
end).LayoutOrder = 5

MakeInputRow(Window, "Fast speed", Settings.FastSpeed, function(Value)
	if Value then
		Settings.FastSpeed = Value
		return Value
	end
	return Settings.FastSpeed
end).LayoutOrder = 6

local KeybindLabel = MakeLabel(Window, "KEYBINDS")
KeybindLabel.LayoutOrder = 7

local KeybindToggle = MakeButton(Window, "Keybinds: ON")
KeybindToggle.LayoutOrder = 8

local FlyKeyButton = MakeButton(Window, "Fly key: E")
FlyKeyButton.LayoutOrder = 9

local SpeedKeyButton = MakeButton(Window, "Speed key: LeftControl")
SpeedKeyButton.LayoutOrder = 10

-- UI updates

local function UpdateUI()
	FlyButton.Text = Settings.Flying and "Fly: ON" or "Fly: OFF"
	SpeedButton.Text = Settings.Fast and "Mode: FAST" or "Mode: SLOW"
	SmoothButton.Text = Settings.Smooth and "Smooth: ON" or "Smooth: OFF"

	KeybindToggle.Text = Settings.KeybindsEnabled and "Keybinds: ON" or "Keybinds: OFF"
	FlyKeyButton.Text = "Fly key: " .. Settings.FlyKey.Name
	SpeedKeyButton.Text = "Speed key: " .. Settings.SpeedKey.Name

	FlyKeyButton.Visible = Settings.KeybindsEnabled
	SpeedKeyButton.Visible = Settings.KeybindsEnabled
end

-- Flight cleanup

local function StopFlying()
	Settings.Flying = false

	if Connection then
		Connection:Disconnect()
		Connection = nil
	end

	for _, Object in {Velocity, Orientation, Attachment} do
		if Object then
			Object:Destroy()
		end
	end

	Velocity = nil
	Orientation = nil
	Attachment = nil

	if Humanoid then
		local CurrentHumanoid = Humanoid
		local CurrentRoot = Root

		-- Restore original Humanoid settings.

		CurrentHumanoid.EvaluateStateMachine = OriginalEvaluateStateMachine
		CurrentHumanoid.AutoRotate = OriginalAutoRotate
		CurrentHumanoid.PlatformStand = OriginalPlatformStand

		-- Clear residual flight momentum.

		if CurrentRoot and CurrentRoot.Parent then
			CurrentRoot.AssemblyLinearVelocity = Vector3.zero
			CurrentRoot.AssemblyAngularVelocity = Vector3.zero
		end

		-- Restore normal character movement.

		if CurrentHumanoid.Health > 0
			and CurrentHumanoid:GetState() == Enum.HumanoidStateType.Physics then

			CurrentHumanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		end
	end

	Humanoid = nil
	Root = nil
	Character = nil

	OriginalEvaluateStateMachine = nil
	OriginalAutoRotate = nil
	OriginalPlatformStand = nil
	OriginalHumanoidState = nil
end

-- Flight initialization

local function StartFlying()
	if Settings.Flying then
		return
	end

	local NewCharacter = Player.Character
	if not NewCharacter then
		return
	end

	local NewRoot = NewCharacter:FindFirstChild("HumanoidRootPart")
	local NewHumanoid = NewCharacter:FindFirstChildOfClass("Humanoid")

	if not NewRoot or not NewHumanoid or NewHumanoid.Health <= 0 then
		return
	end

	Character = NewCharacter
	Root = NewRoot
	Humanoid = NewHumanoid

	-- Save original state.

	OriginalAutoRotate = Humanoid.AutoRotate
	OriginalPlatformStand = Humanoid.PlatformStand
	OriginalEvaluateStateMachine = Humanoid.EvaluateStateMachine
	OriginalHumanoidState = Humanoid:GetState()

	-- Disable normal Humanoid physics control.

	Humanoid.EvaluateStateMachine = false
	Humanoid.AutoRotate = false
	Humanoid.PlatformStand = false

	Humanoid:ChangeState(Enum.HumanoidStateType.Physics)

	-- Create flight attachment.

	Attachment = Instance.new("Attachment")
	Attachment.Name = "FlightAttachment"
	Attachment.Parent = Root

	-- Linear velocity.

	Velocity = Instance.new("LinearVelocity")
	Velocity.Name = "FlightVelocity"
	Velocity.Attachment0 = Attachment
	Velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	Velocity.VelocityConstraintMode = Enum.VelocityConstraintMode.Vector
	Velocity.ForceLimitsEnabled = false
	Velocity.VectorVelocity = Vector3.zero
	Velocity.Parent = Root

	-- Orientation.

	Orientation = Instance.new("AlignOrientation")
	Orientation.Name = "FlightOrientation"
	Orientation.Attachment0 = Attachment
	Orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Orientation.RigidityEnabled = not Settings.Smooth
	Orientation.MaxTorque = math.huge
	Orientation.Responsiveness = Settings.Responsiveness
	Orientation.MaxAngularVelocity = Settings.MaxAngularVelocity
	Orientation.Parent = Root

	Settings.Flying = true

	local ActiveCharacter = Character
	local ActiveRoot = Root
	local ActiveHumanoid = Humanoid

	Connection = RunService.PreSimulation:Connect(function()
		if not Settings.Flying then
			return
		end

		if Player.Character ~= ActiveCharacter
			or not ActiveCharacter.Parent
			or not ActiveRoot.Parent
			or not ActiveHumanoid.Parent
			or ActiveHumanoid.Health <= 0 then

			StopFlying()
			UpdateUI()
			return
		end

		local Camera = workspace.CurrentCamera
		if not Camera then
			return
		end

		Orientation.CFrame = Camera.CFrame

		local Direction = Controls:GetMoveVector()
		local Speed = Settings.Fast and Settings.FastSpeed or Settings.SlowSpeed

		Velocity.VectorVelocity = Camera.CFrame:VectorToWorldSpace(Direction) * Speed
	end)
end

-- Toggles

local function ToggleFly()
	if Settings.Flying then
		StopFlying()
	else
		StartFlying()
	end

	UpdateUI()
end

local function ToggleSpeed()
	Settings.Fast = not Settings.Fast
	UpdateUI()
end

local function ToggleSmooth()
	Settings.Smooth = not Settings.Smooth

	if Orientation then
		Orientation.RigidityEnabled = not Settings.Smooth
	end

	UpdateUI()
end

-- Button events

FlyButton.Activated:Connect(ToggleFly)
SpeedButton.Activated:Connect(ToggleSpeed)
SmoothButton.Activated:Connect(ToggleSmooth)

KeybindToggle.Activated:Connect(function()
	Settings.KeybindsEnabled = not Settings.KeybindsEnabled
	WaitingFor = nil
	UpdateUI()
end)

FlyKeyButton.Activated:Connect(function()
	if Settings.KeybindsEnabled then
		WaitingFor = "Fly"
		FlyKeyButton.Text = "Press a key..."
	end
end)

SpeedKeyButton.Activated:Connect(function()
	if Settings.KeybindsEnabled then
		WaitingFor = "Speed"
		SpeedKeyButton.Text = "Press a key..."
	end
end)

-- Input handling

UIS.InputBegan:Connect(function(Input, Processed)
	if Processed or UIS:GetFocusedTextBox() then
		return
	end

	if WaitingFor then
		if Input.UserInputType ~= Enum.UserInputType.Keyboard then
			return
		end

		if WaitingFor == "Fly" then
			Settings.FlyKey = Input.KeyCode
		elseif WaitingFor == "Speed" then
			Settings.SpeedKey = Input.KeyCode
		end

		WaitingFor = nil
		UpdateUI()
		return
	end

	if not Settings.KeybindsEnabled then
		return
	end

	if Input.KeyCode == Settings.FlyKey then
		ToggleFly()
	elseif Input.KeyCode == Settings.SpeedKey then
		ToggleSpeed()
	end
end)

-- Character handling

Player.CharacterAdded:Connect(function()
	StopFlying()
	UpdateUI()
end)

Player.CharacterRemoving:Connect(StopFlying)

GUI.Destroying:Connect(StopFlying)

UpdateUI()

