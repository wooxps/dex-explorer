--!strict

type Conditions = { [string]: boolean | string }
type Rule = { Conditions: Conditions, Service: string? }
local Rules: { [string]: { [string]: Rule } } = {}

local function When(class: string, fields: string, conditions: Conditions, service: string?): ()
	local group = Rules[class] or {}
	Rules[class] = group
	local rule = { Conditions = conditions, Service = service }
	for field in string.gmatch(fields, "%S+") do
		group[field] = rule
	end
end

When("Sound", "LoopRegion PlaybackRegion", { PlaybackRegionsEnabled = true })
for _, class in { "Sound", "AudioEmitter", "AudioListener" } do
	When(class, "AcousticSimulationEnabled", { AcousticSimulationEnabled = true }, "SoundService")
end
When("Humanoid", "JumpPower", { UseJumpPower = true })
When("Humanoid", "JumpHeight", { UseJumpPower = false })
When("StarterPlayer", "CharacterJumpPower", { CharacterUseJumpPower = true })
When("StarterPlayer", "CharacterJumpHeight", { CharacterUseJumpPower = false })
When("StarterPlayer", "CreateDefaultPlayerModule", { PlayerScriptsUseInputActionSystem = "Enabled" }, "Workspace")

for _, class in { "ImageLabel", "ImageButton" } do
	When(class, "SliceCenter SliceScale", { ScaleType = "Slice" })
	When(class, "TileSize", { ScaleType = "Tile" })
end
When("ParticleEmitter", "FlipbookMode FlipbookFramerate FlipbookStartRandom FlipbookBlendFrames", { FlipbookLayout = "!None" })
When("ParticleEmitter", "FlipbookSizeX FlipbookSizeY", { FlipbookLayout = "Custom" })

When("HingeConstraint", "LowerAngle UpperAngle Restitution", { LimitsEnabled = true })
When("HingeConstraint", "MotorMaxAcceleration MotorMaxTorque AngularVelocity", { ActuatorType = "Motor" })
When("HingeConstraint", "AngularResponsiveness AngularSpeed ServoMaxTorque TargetAngle", { ActuatorType = "Servo" })
When("SlidingBallConstraint", "LowerLimit UpperLimit Restitution", { LimitsEnabled = true })
When("SlidingBallConstraint", "MotorMaxAcceleration MotorMaxForce Velocity", { ActuatorType = "Motor" })
When("SlidingBallConstraint", "LinearResponsiveness ServoMaxForce Speed TargetPosition", { ActuatorType = "Servo" })
When("CylindricalConstraint", "LowerAngle UpperAngle AngularRestitution", { AngularLimitsEnabled = true })
When("CylindricalConstraint", "MotorMaxAngularAcceleration MotorMaxTorque AngularVelocity", { AngularActuatorType = "Motor" })
When("CylindricalConstraint", "AngularResponsiveness AngularSpeed ServoMaxTorque TargetAngle", { AngularActuatorType = "Servo" })
When("BallSocketConstraint", "Restitution UpperAngle TwistLimitsEnabled", { LimitsEnabled = true })
When("BallSocketConstraint", "TwistLowerAngle TwistUpperAngle", { LimitsEnabled = true, TwistLimitsEnabled = true })
When("SpringConstraint", "MinLength MaxLength", { LimitsEnabled = true })
When("TorsionSpringConstraint", "MaxAngle Restitution", { LimitsEnabled = true })
When("UniversalConstraint", "MaxAngle Restitution", { LimitsEnabled = true })
When("RodConstraint", "LimitAngle0 LimitAngle1", { LimitsEnabled = true })
When("RopeConstraint", "WinchForce WinchResponsiveness WinchSpeed WinchTarget", { WinchEnabled = true })

When("AngularVelocity", "ReactionTorqueEnabled", { RelativeTo = "Attachment1" })
When("AlignOrientation", "MaxAngularVelocity MaxTorque Responsiveness", { RigidityEnabled = false })
When("AlignOrientation", "CFrame PrimaryAxis SecondaryAxis", { Mode = "OneAttachment" })
When("AlignOrientation", "LookAtPosition", { Mode = "OneAttachment", AlignType = "PrimaryAxisLookAt" })
When("AlignPosition", "Position", { Mode = "OneAttachment" })
When("AlignPosition", "ForceLimitMode MaxVelocity Responsiveness", { RigidityEnabled = false })
When("AlignPosition", "MaxAxesForce ForceRelativeTo", { RigidityEnabled = false, ForceLimitMode = "PerAxis" })
When("AlignPosition", "MaxForce", { RigidityEnabled = false, ForceLimitMode = "Magnitude" })
When("LinearVelocity", "LineDirection LineVelocity", { VelocityConstraintMode = "Line" })
When("LinearVelocity", "PlaneVelocity PrimaryTangentAxis SecondaryTangentAxis", { VelocityConstraintMode = "Plane" })
When("LinearVelocity", "VectorVelocity", { VelocityConstraintMode = "Vector" })
When("LinearVelocity", "ForceLimitMode", { ForceLimitsEnabled = true })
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

local function Matches(object: any, conditions: Conditions): boolean
	for key, expected in conditions do
		local ok, value = pcall(Read, object, key)
		if not ok or value == nil then continue end
		if typeof(value) == "EnumItem" then value = value.Name end
		if expected == "!None" then
			if value == "None" then return false end
		elseif value ~= expected then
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
					if Matches(object, rule.Conditions) then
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
