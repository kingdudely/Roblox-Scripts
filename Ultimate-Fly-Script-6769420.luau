
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UIS = game:GetService("UserInputService")

local Player = Players.LocalPlayer
local Controls = require(Player.PlayerScripts:WaitForChild("PlayerModule")):GetControls()

local Settings = {
	Flying = false,
	Fast = false,

	SlowSpeed = 40,
	FastSpeed = 120,

	KeybindsEnabled = true,
	FlyKey = Enum.KeyCode.F,
	SpeedKey = Enum.KeyCode.LeftControl,
}

local Connection
local Attachment
local Velocity
local Orientation
local Humanoid

local WaitingFor
local Updating = false

-- UI helpers

local function Create(class, properties, parent)
	local object = Instance.new(class)

	for property, value in properties do
		object[property] = value
	end

	object.Parent = parent
	return object
end

local function Round(object, radius)
	Create("UICorner", {
		CornerRadius = UDim.new(0, radius or 8),
	}, object)
end

local function Style(object)
	object.BackgroundColor3 = Color3.fromRGB(35, 35, 43)
	object.TextColor3 = Color3.fromRGB(240, 240, 245)
	object.Font = Enum.Font.Gotham
	object.TextSize = 13
	Round(object)
end

local function MakeButton(parent, text)
	local button = Create("TextButton", {
		Size = UDim2.new(1, 0, 0, 34),
		Text = text,
		AutoButtonColor = true,
	}, parent)

	Style(button)
	return button
end

local function MakeLabel(parent, text)
	return Create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 22),
		Text = text,
		TextColor3 = Color3.fromRGB(170, 170, 185),
		Font = Enum.Font.GothamMedium,
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, parent)
end

local function MakeInputRow(parent, labelText, initialValue, callback)
	local row = Create("Frame", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, 0, 0, 32),
	}, parent)

	Create("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		Padding = UDim.new(0, 8),
	}, row)

	Create("TextLabel", {
		BackgroundTransparency = 1,
		Size = UDim2.new(1, -88, 1, 0),
		Text = labelText,
		TextColor3 = Color3.fromRGB(220, 220, 230),
		Font = Enum.Font.Gotham,
		TextSize = 13,
		TextXAlignment = Enum.TextXAlignment.Left,
	}, row)

	local input = Create("TextBox", {
		Size = UDim2.fromOffset(80, 30),
		Text = tostring(initialValue),
		PlaceholderText = "Speed",
		ClearTextOnFocus = false,
	}, row)

	Style(input)

	input.FocusLost:Connect(function()
		local value = tonumber(input.Text)

		if value then
			value = math.clamp(math.floor(value), 1, 1000)
			callback(value)
		end

		input.Text = tostring(callback())
	end)

	return input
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

local SettingsLabel = MakeLabel(Window, "SPEED SETTINGS")
SettingsLabel.LayoutOrder = 3

MakeInputRow(Window, "Slow speed", Settings.SlowSpeed, function(value)
	if value then
		Settings.SlowSpeed = value
		return value
	end
	return Settings.SlowSpeed
end).LayoutOrder = 4

MakeInputRow(Window, "Fast speed", Settings.FastSpeed, function(value)
	if value then
		Settings.FastSpeed = value
		return value
	end
	return Settings.FastSpeed
end).LayoutOrder = 5

local KeybindLabel = MakeLabel(Window, "KEYBINDS")
KeybindLabel.LayoutOrder = 6

local KeybindToggle = MakeButton(Window, "Keybinds: ON")
KeybindToggle.LayoutOrder = 7

local FlyKeyButton = MakeButton(Window, "Fly key: F")
FlyKeyButton.LayoutOrder = 8

local SpeedKeyButton = MakeButton(Window, "Speed key: LeftControl")
SpeedKeyButton.LayoutOrder = 9

-- Flight logic

local function StopFlying()
	Settings.Flying = false

	if Connection then
		Connection:Disconnect()
		Connection = nil
	end

	if Velocity then
		Velocity:Destroy()
		Velocity = nil
	end

	if Orientation then
		Orientation:Destroy()
		Orientation = nil
	end

	if Attachment then
		Attachment:Destroy()
		Attachment = nil
	end

	if Humanoid then
		Humanoid.PlatformStand = false
		Humanoid = nil
	end
end

local function StartFlying()
	local Character = Player.Character
	if not Character then
		return
	end

	local Root = Character:FindFirstChild("HumanoidRootPart")
	if not Root then
		return
	end

	local CurrentHumanoid = Character:FindFirstChildOfClass("Humanoid")

	Humanoid = CurrentHumanoid

	-- Don't require a living Humanoid.
	if Humanoid then
		Humanoid.PlatformStand = true
	end

	Attachment = Instance.new("Attachment")
	Attachment.Parent = Root

	Velocity = Instance.new("LinearVelocity")
	Velocity.Attachment0 = Attachment
	Velocity.RelativeTo = Enum.ActuatorRelativeTo.World
	Velocity.MaxForce = math.huge
	Velocity.VectorVelocity = Vector3.zero
	Velocity.Parent = Root

	Orientation = Instance.new("AlignOrientation")
	Orientation.Attachment0 = Attachment
	Orientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	Orientation.MaxTorque = math.huge
	Orientation.Responsiveness = 15
	Orientation.Parent = Root

	Settings.Flying = true

	Connection = RunService.Heartbeat:Connect(function()
		if not Root.Parent or not Character.Parent then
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

function UpdateUI()
	FlyButton.Text = Settings.Flying and "Fly: ON" or "Fly: OFF"
	SpeedButton.Text = Settings.Fast and "Mode: FAST" or "Mode: SLOW"

	KeybindToggle.Text = Settings.KeybindsEnabled and "Keybinds: ON" or "Keybinds: OFF"
	FlyKeyButton.Text = "Fly key: " .. Settings.FlyKey.Name
	SpeedKeyButton.Text = "Speed key: " .. Settings.SpeedKey.Name

	FlyKeyButton.Visible = Settings.KeybindsEnabled
	SpeedKeyButton.Visible = Settings.KeybindsEnabled
end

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

-- Button events

FlyButton.Activated:Connect(ToggleFly)
SpeedButton.Activated:Connect(ToggleSpeed)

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

Player.CharacterAdded:Connect(function()
	StopFlying()
	UpdateUI()
end)

GUI.Destroying:Connect(StopFlying)

UpdateUI()

