local Players = game:GetService("Players")
local StarterGui = game:GetService("StarterGui")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

local Animations = {
	[9391468976] = {
		TimePosition = 6.7,
		AnimationId = "rbxassetid://108081843941348",
	},

	[10449761463] = {
		TimePosition = 6.7,
		AnimationId = "rbxassetid://18462892217",
	},
}

local AnimationConfiguration = Animations[game.PlaceId]

if not AnimationConfiguration then
	StarterGui:SetCore("SendNotification", {
		Title = "Invisibility",
		Text = "Invisibility not configured for this game.",
		Duration = math.huge,
		Callback = Instance.new("BindableFunction"),
		Button1 = "Close",
	})

	return
end

local Animation = Instance.new("Animation")
Animation.AnimationId = AnimationConfiguration.AnimationId

--------------------------------------------------
-- Character / animation / physics
--------------------------------------------------

RunService.PreSimulation:Connect(function()
	local Character = LocalPlayer.Character

	if not Character then
		return
	end

	local Humanoid = Character:FindFirstChildOfClass("Humanoid")
	local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")

	if not Humanoid or not HumanoidRootPart then
		return
	end

	local Animator = Humanoid:FindFirstChildOfClass("Animator")

	if not Animator then
		return
	end

	--------------------------------------------------
	-- HRP
	--------------------------------------------------

	HumanoidRootPart.Transparency = 0.5
	HumanoidRootPart.LocalTransparencyModifier = 0
	HumanoidRootPart.CanCollide = false
	HumanoidRootPart.Massless = false
	HumanoidRootPart.RootPriority = 127

	--------------------------------------------------
	-- All other character parts
	--------------------------------------------------

	for _, Part in Character:GetDescendants() do
		if Part:IsA("BasePart") then
			Part.CanCollide = false

			if Part ~= HumanoidRootPart then
				Part.Massless = true
			end
		end
	end

	--------------------------------------------------
	-- Stop every other animation and find ours
	--------------------------------------------------

	local AnimationTrack

	for _, Track in Animator:GetPlayingAnimationTracks() do
		if Track.Animation == Animation then
			AnimationTrack = Track
		else
			Track:Stop(0)
		end
	end

	--------------------------------------------------
	-- Start our animation if necessary
	--------------------------------------------------

	if not AnimationTrack then
		AnimationTrack = Animator:LoadAnimation(Animation)
		AnimationTrack.Priority = Enum.AnimationPriority.Action4
		AnimationTrack.Looped = true
		AnimationTrack:Play(0)
	end

	--------------------------------------------------
	-- Keep it permanently frozen at the chosen frame
	--------------------------------------------------

	AnimationTrack.Priority = Enum.AnimationPriority.Action4
	AnimationTrack.TimePosition = AnimationConfiguration.TimePosition
	AnimationTrack:AdjustSpeed(0)
end)

--------------------------------------------------
-- Camera
--
-- This is intentionally NOT in PreSimulation.
--
-- Some games change Humanoid.CameraOffset during
-- PreSimulation to make the camera follow the head.
-- We overwrite that after simulation but before
-- Roblox's normal camera update.
--------------------------------------------------

RunService:BindToRenderStep(
	"ForceHRPCamera",
	Enum.RenderPriority.Camera.Value - 1,
	function()
		local Character = LocalPlayer.Character

		if not Character then
			return
		end

		local Humanoid = Character:FindFirstChildOfClass("Humanoid")
		local HumanoidRootPart = Character:FindFirstChild("HumanoidRootPart")

		if not Humanoid or not HumanoidRootPart then
			return
		end

		--------------------------------------------------
		-- Keep normal Roblox camera controls.
		--------------------------------------------------

		Camera.CameraType = Enum.CameraType.Custom
		Camera.CameraSubject = Humanoid

		--------------------------------------------------
		-- Humanoid camera uses the HRP as its base.
		-- Zero offset cancels the game's head/torso
		-- camera displacement.
		--------------------------------------------------

		Humanoid.CameraOffset = Vector3.zero
	end
)
