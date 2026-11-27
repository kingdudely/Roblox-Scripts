
const Players = game:GetService("Players")
const StarterGui = game:GetService("StarterGui")
const RunService = game:GetService("RunService")

const LocalPlayer = Players.LocalPlayer
const CurrentCamera = workspace.CurrentCamera

const R6Animations = {
	[9391468976] = {
		TimePosition = 6.7,
		AnimationId = "rbxassetid://108081843941348",
	},

	[10449761463] = {
		TimePosition = 6.7,
		AnimationId = "rbxassetid://18462892217",
	},
}

const R15Animation = {
	TimePosition = 0,
	AnimationId = "rbxassetid://72675993856360",
}

const Animation = Instance.new("Animation")

local AnimationConfiguration

local function UpdateAnimationConfiguration(Character)
	const Humanoid = Character:WaitForChild("Humanoid")

	AnimationConfiguration = if Humanoid.RigType == Enum.HumanoidRigType.R15
		then R15Animation
		else R6Animations[game.PlaceId]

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

	Animation.AnimationId = AnimationConfiguration.AnimationId
end

LocalPlayer.CharacterAdded:Connect(UpdateAnimationConfiguration)

if LocalPlayer.Character then
	UpdateAnimationConfiguration(LocalPlayer.Character)
end

RunService.PreSimulation:Connect(function()
	const Character = LocalPlayer.Character

	if not Character or not AnimationConfiguration then
		return
	end

	const Humanoid = Character:FindFirstChildOfClass("Humanoid")

	if not Humanoid then
		return
	end

	const HumanoidRootPart = Humanoid.RootPart

	if not HumanoidRootPart then
		return
	end

	HumanoidRootPart.CanCollide = true
	HumanoidRootPart.Transparency = 0.5
	HumanoidRootPart.LocalTransparencyModifier = 0

	for _, Part in Character:QueryDescendants("BasePart") do
		if Part ~= HumanoidRootPart then
			Part.CanCollide = false
			Part.Massless = true
		end
	end

	const Animator = Humanoid:FindFirstChildOfClass("Animator")

	if not Animator then
		return
	end

	local AnimationTrack

	for _, Track in Animator:GetPlayingAnimationTracks() do
		if Track.Animation == Animation then
			AnimationTrack = Track
		else
			Track:Stop(0)
		end
	end

	if not AnimationTrack then
		AnimationTrack = Animator:LoadAnimation(Animation)
	end

	AnimationTrack.Priority = Enum.AnimationPriority.Action4
	AnimationTrack.TimePosition = AnimationConfiguration.TimePosition
	AnimationTrack.Looped = true
	AnimationTrack:AdjustSpeed(0)

	if not AnimationTrack.IsPlaying then
		AnimationTrack:Play()
	end
end)

RunService:BindToRenderStep(
	"ForceHRPCamera",
	Enum.RenderPriority.Camera.Value - 1,
	function()
		const Character = LocalPlayer.Character

		if not Character then
			return
		end

		const Humanoid = Character:FindFirstChildOfClass("Humanoid")

		if not Humanoid then
			return
		end

		CurrentCamera.CameraType = Enum.CameraType.Custom
		CurrentCamera.CameraSubject = Humanoid

		Humanoid.CameraOffset = Vector3.zero
	end
)

