--!strict

type Predicate = (any) -> boolean
type Conditions = { [string]: boolean | string | Predicate }
type Rule = { Conditions: Conditions, Service: string?, WithoutChild: string? }
local Rules: { [string]: { [string]: Rule } } = {}

local Categories: { [string]: { [string]: Rule } } = {}
local Fallbacks: { [string]: { [string]: Rule } } = {}

local function WhenCategory(class: string, category: string, fields: string, conditions: Conditions): ()
	local rule: Rule = { Conditions = conditions }
	local categories = Categories[class] or {}
	categories[category] = rule
	Categories[class] = categories
	local fallback = Fallbacks[class] or {}
	for field in string.gmatch(fields, "%S+") do
		fallback[field] = rule
	end
	Fallbacks[class] = fallback
end

local function OneOf(...: string): Predicate
	local values = { ... }
	return function(value: any): boolean
		return value == nil or table.find(values, value) ~= nil
	end
end

local function Except(...: string | number): Predicate
	local values = { ... }
	return function(value: any): boolean
		return value == nil or table.find(values, value) == nil
	end
end

local function When(class: string, fields: string, conditions: Conditions, service: string?, withoutChild: string?): ()
	local group = Rules[class] or {}
	Rules[class] = group
	local rule: Rule = { Conditions = conditions, Service = service, WithoutChild = withoutChild }
	for field in string.gmatch(fields, "%S+") do
		group[field] = rule
	end
end

When("Sound", "LoopRegion PlaybackRegion", { PlaybackRegionsEnabled = true })
for _, class in { "Sound", "AudioEmitter", "AudioListener" } do
	When(class, "AcousticSimulationEnabled", { AcousticSimulationEnabled = true }, "SoundService")
end
for _, class in { "AudioEmitter", "AudioListener" } do
	When(class, "PositionInstance", { PositionType = "Instance" })
end
When("AudioEmitter", "DistanceAttenuationBounds", { DistanceAttenuationMode = Except("Custom") })
When("AudioEmitter", "DistanceAttenuation", { DistanceAttenuationMode = "Custom" })
When("AudioFilter", "Q", { FilterType = Except("LowShelf", "HighShelf", "Lowpass6dB") })
When("AudioFilter", "Gain", { FilterType = OneOf("Peak", "LowShelf", "HighShelf") })

When("Humanoid", "JumpPower", { UseJumpPower = true })
When("Humanoid", "JumpHeight", { UseJumpPower = false })
When("StarterPlayer", "CharacterJumpPower", { CharacterUseJumpPower = true })
When("StarterPlayer", "CharacterJumpHeight", { CharacterUseJumpPower = false })
When("StarterPlayer", "CreateDefaultPlayerModule", { PlayerScriptsUseInputActionSystem = "Enabled" }, "Workspace")

for _, class in { "ImageLabel", "ImageButton" } do
	When(class, "SliceCenter SliceScale", { ScaleType = "Slice" })
	When(class, "TileSize", { ScaleType = "Tile" })
end
When("GuiBase2d", "SelectionBehaviorDown SelectionBehaviorLeft SelectionBehaviorRight SelectionBehaviorUp", {
	SelectionGroup = true,
})
When("UIFlexItem", "GrowRatio ShrinkRatio", { FlexMode = "Custom" })
When("UIShadow", "Inset Spread", { Mode = "Shape" })
When("UIShadow", "ShowBehindParent", { Mode = "Shape", Inset = false })
When("SurfaceGui", "CanvasSize", { SizingMode = "FixedSize" })
When("SurfaceGui", "PixelsPerStud", { SizingMode = "PixelsPerStud" })
for _, class in { "SurfaceGui", "BillboardGui" } do
	When(class, "Brightness", { AlwaysOnTop = false, LightInfluence = Except(1) })
end
When("UIDragDetector", "DragAxis", { DragStyle = "TranslateLine" })
WhenCategory("DragDetector", "Physics Response", "ApplyAtCenterOfMass MaxForce MaxTorque Responsiveness", {
	ResponseStyle = "Physical",
})
When("DragDetector", "TrackballRadialPullFactor TrackballRollFactor", { DragStyle = "RotateTrackball" })

When("Model", "WorldPivot", { PrimaryPart = function(value: any): boolean return value == nil end })
When("Lighting", "FogColor FogStart FogEnd", {}, nil, "Atmosphere")
When("Camera", "FieldOfView DiagonalFieldOfView MaxAxisFieldOfView FieldOfViewMode", {
	ProjectionType = Except("Orthographic"),
})
When("Camera", "OrthographicSize OrthographicMode", { ProjectionType = "Orthographic" })
When("Workspace", "StreamingMinRadius StreamingIntegrityMode ModelStreamingBehavior StreamingAdaptiveRadius EnableSLIMAvatars", {
	StreamingEnabled = true,
})
When("Workspace", "StreamingTargetRadius StreamOutBehavior", { StreamingEnabled = true, StreamingAdaptiveRadius = false })

for _, class in { "Trail", "Beam", "ParticleEmitter" } do
	When(class, "Brightness", { LightInfluence = Except(1) })
end
for _, class in { "ParticleEmitter", "ParticleEmitter2D" } do
	When(class, "DetailContent DetailSize DetailSquash DetailScrollSpeedX DetailScrollSpeedY DetailRotation DetailRotSpeed", {
		DetailEnabled = true,
	})
	When(class, "WarpContent WarpSize WarpSquash WarpScrollSpeedX WarpScrollSpeedY WarpRotation WarpRotSpeed BaseWarpStrength", {
		WarpEnabled = true,
	})
	When(class, "DetailWarpStrength", { DetailEnabled = true, WarpEnabled = true })
end
When("ParticleEmitter", "ShapePartial", { Shape = Except("Box") })
When("ParticleEmitter", "FlipbookMode FlipbookStartRandom FlipbookBlendFrames", { FlipbookLayout = Except("None") })
When("ParticleEmitter", "FlipbookFramerate", { FlipbookLayout = Except("None"), FlipbookMode = Except("OneShot") })
When("ParticleEmitter", "FlipbookSizeX FlipbookSizeY", { FlipbookLayout = "Custom" })

WhenCategory("HingeConstraint", "Limits", "LowerAngle UpperAngle Restitution", { LimitsEnabled = true })
WhenCategory("HingeConstraint", "Motor", "MotorMaxAcceleration MotorMaxTorque AngularVelocity", { ActuatorType = "Motor" })
WhenCategory("HingeConstraint", "Servo", "AngularResponsiveness AngularSpeed ServoMaxTorque TargetAngle", { ActuatorType = "Servo" })
WhenCategory("SlidingBallConstraint", "Limits", "LowerLimit UpperLimit Restitution", { LimitsEnabled = true })
WhenCategory("SlidingBallConstraint", "Motor", "MotorMaxAcceleration MotorMaxForce Velocity", { ActuatorType = "Motor" })
WhenCategory("SlidingBallConstraint", "Servo", "LinearResponsiveness ServoMaxForce Speed TargetPosition", { ActuatorType = "Servo" })
WhenCategory("CylindricalConstraint", "AngularLimits", "LowerAngle UpperAngle AngularRestitution", { AngularLimitsEnabled = true })
WhenCategory("CylindricalConstraint", "AngularMotor", "MotorMaxAngularAcceleration MotorMaxTorque AngularVelocity", { AngularActuatorType = "Motor" })
WhenCategory("CylindricalConstraint", "AngularServo", "AngularResponsiveness AngularSpeed ServoMaxTorque TargetAngle", { AngularActuatorType = "Servo" })
WhenCategory("BallSocketConstraint", "Limits", "Restitution UpperAngle TwistLimitsEnabled", { LimitsEnabled = true })
WhenCategory("BallSocketConstraint", "TwistLimits", "TwistLowerAngle TwistUpperAngle", { LimitsEnabled = true, TwistLimitsEnabled = true })
WhenCategory("SpringConstraint", "Limits", "MinLength MaxLength", { LimitsEnabled = true })
WhenCategory("TorsionSpringConstraint", "Limits", "MaxAngle Restitution", { LimitsEnabled = true })
WhenCategory("UniversalConstraint", "Limits", "MaxAngle Restitution", { LimitsEnabled = true })
WhenCategory("RodConstraint", "Limits", "LimitAngle0 LimitAngle1", { LimitsEnabled = true })
WhenCategory("RopeConstraint", "Winch", "WinchForce WinchResponsiveness WinchSpeed WinchTarget", { WinchEnabled = true })

for _, class in { "AirController", "GroundController", "ClimbController" } do
	When(class, "BalanceMaxTorque BalanceSpeed", { BalanceRigidityEnabled = false })
end
When("ControllerPartSensor", "LadderSearchHeight LadderSearchOffset", { SensorMode = OneOf("Ladder", "ClassicLadder") })
When("LineForce", "MaxForce", { InverseSquareLaw = true })
When("AngularVelocity", "ReactionTorqueEnabled", { RelativeTo = "Attachment1" })
WhenCategory("AlignOrientation", "Compliance", "MaxAngularVelocity MaxTorque Responsiveness", { RigidityEnabled = false })
When("AlignOrientation", "CFrame PrimaryAxis SecondaryAxis", { Mode = "OneAttachment" })
When("AlignOrientation", "LookAtPosition", { Mode = "OneAttachment", AlignType = "PrimaryAxisLookAt" })
When("AlignPosition", "Position", { Mode = "OneAttachment" })
WhenCategory("AlignPosition", "Compliance", "ForceLimitMode MaxVelocity Responsiveness", { RigidityEnabled = false })
When("AlignPosition", "MaxAxesForce ForceRelativeTo", { RigidityEnabled = false, ForceLimitMode = "PerAxis" })
When("AlignPosition", "MaxForce", { RigidityEnabled = false, ForceLimitMode = "Magnitude" })
WhenCategory("LinearVelocity", "Line", "LineDirection LineVelocity", { VelocityConstraintMode = "Line" })
WhenCategory("LinearVelocity", "Plane", "PlaneVelocity PrimaryTangentAxis SecondaryTangentAxis", { VelocityConstraintMode = "Plane" })
WhenCategory("LinearVelocity", "Vector", "VectorVelocity", { VelocityConstraintMode = "Vector" })
WhenCategory("LinearVelocity", "Limits", "ForceLimitMode", { ForceLimitsEnabled = true })
When("LinearVelocity", "MaxForce", { ForceLimitsEnabled = true, ForceLimitMode = "Magnitude" })
When("LinearVelocity", "MaxAxesForce", {
	ForceLimitsEnabled = true, ForceLimitMode = "PerAxis", VelocityConstraintMode = "Vector",
})
When("LinearVelocity", "MaxPlanarAxesForce", {
	ForceLimitsEnabled = true, ForceLimitMode = "PerAxis", VelocityConstraintMode = "Plane",
})

local function Read(object: any, key: string): any
	return object[key]
end

local function FindChild(object: any, class: string): Instance?
	return object:FindFirstChildOfClass(class)
end

local function Matches(object: any, rule: Rule): boolean
	if rule.WithoutChild then
		local ok, child = pcall(FindChild, object, rule.WithoutChild)
		if ok and child then return false end
	end
	for key, expected in rule.Conditions do
		local ok, value = pcall(Read, object, key)
		if not ok then continue end
		if typeof(value) == "EnumItem" then value = value.Name end
		if type(expected) == "function" then
			if not expected(value) then return false end
		elseif value ~= nil and value ~= expected then
			return false
		end
	end
	return true
end

local function Connect(object: any, key: string, changed: () -> ()): RBXScriptConnection
	return object:GetPropertyChangedSignal(key):Connect(changed)
end

local function Create(services: any, refresh: () -> ()): any
	local hidden, connections = {}, {}
	local generation = 0

	local function Clear(): ()
		generation += 1
		for _, connection in connections do connection:Disconnect() end
		table.clear(connections)
		table.clear(hidden)
	end

	local function Bind(props: { any }, classLists: any): ()
		local groups, dependencies = {}, {}
		for _, prop in props do
			local rules = Rules[prop.Class]
			local rule = rules and rules[prop.Name]
			if not rule then
				local categories = Categories[prop.Class]
				if categories then
					local category = prop.Category
					rule = categories[category]
					if not rule and (not category or category == "" or category == "Other") then
						rule = Fallbacks[prop.Class][prop.Name]
					end
				end
			end
			if not rule or prop.IsAttribute or prop.SpecialRow then continue end
			local group = groups[rule]
			if not group then
				local objects = classLists[prop.Class]
				if rule.Service then
					local ok, service = pcall(Read, services, rule.Service)
					if not ok or not service then continue end
					objects = { service }
				end
				if not objects or #objects == 0 then continue end
				group = { Objects = objects, Fields = {} }
				groups[rule] = group
				local owner = rule.Service or prop.Class
				local dependency = dependencies[owner] or { Objects = objects, Keys = {} }
				dependencies[owner] = dependency
				for key in rule.Conditions do dependency.Keys[key] = true end
			end
			table.insert(group.Fields, prop)
		end
		if not next(groups) then return end

		local function Evaluate(): boolean
			local changed = false
			for rule, group in groups do
				local hide = true
				for _, object in group.Objects do
					if Matches(object, rule) then
						hide = false
						break
					end
				end
				for _, prop in group.Fields do
					if hidden[prop] ~= hide then
						hidden[prop] = hide
						changed = true
					end
				end
			end
			return changed
		end

		local current, queued = generation, false
		local function Changed(): ()
			if queued or current ~= generation then return end
			queued = true
			task.defer(function()
				queued = false
				if current == generation and Evaluate() then refresh() end
			end)
		end

		for rule, group in groups do
			local class = rule.WithoutChild
			if not class then continue end
			local function ChildChanged(child: Instance): ()
				if child.ClassName == class then Changed() end
			end
			for _, object in group.Objects do
				table.insert(connections, object.ChildAdded:Connect(ChildChanged))
				table.insert(connections, object.ChildRemoved:Connect(ChildChanged))
			end
		end

		for _, dependency in dependencies do
			for _, object in dependency.Objects do
				for key in dependency.Keys do
					local ok, connection = pcall(Connect, object, key, Changed)
					if ok and connection then table.insert(connections, connection) end
				end
			end
		end
		Evaluate()
	end

	return table.freeze({ Hidden = hidden, Bind = Bind, Clear = Clear })
end

local function Main()
	return table.freeze({ Create = Create })
end

return table.freeze({ Main = Main })
