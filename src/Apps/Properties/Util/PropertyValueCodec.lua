--!strict

local Lib

------------------------------ Initialization ------------------------------

local function InitDeps(dependencies)
	Lib = dependencies.Lib
end

local numberTypes = { int = true, int64 = true, float = true, double = true }

local function Number(value: number): string
	if value ~= value then return "(0/0)" end
	if value == math.huge then return "math.huge" end
	if value == -math.huge then return "-math.huge" end
	return tostring(value)
end

local function Construct(name: string, ...: number): string
	local args = table.create(select("#", ...))
	for i = 1, select("#", ...) do
		args[i] = Number(select(i, ...))
	end
	return name .. ".new(" .. table.concat(args, ", ") .. ")"
end

local function Quote(text: string): string
	return '"' .. Lib.FormatLuaString(text) .. '"'
end

local function Color(value: Color3): string
	local r, g, b = math.round(value.R * 255), math.round(value.G * 255), math.round(value.B * 255)
	local rgb = Color3.fromRGB(r, g, b)
	if rgb.R == value.R and rgb.G == value.G and rgb.B == value.B then
		return `Color3.fromRGB({r}, {g}, {b})`
	end
	return Construct("Color3", value.R, value.G, value.B)
end

local function Vector(value: Vector3): string
	return Construct("Vector3", value.X, value.Y, value.Z)
end

local function InstanceExpression(value: Instance, path: (Instance, boolean) -> string): string?
	if value ~= game and not value:IsDescendantOf(game) then return nil end
	return path(value, true)
end

local function parseNumbers(text: string, minimum: number, maximum: number)
	local parts = string.split((text:gsub("[{}]", "")), ",")
	if #parts < minimum or #parts > maximum then
		return nil
	end
	local values = table.create(#parts)
	for index, part in ipairs(parts) do
		local value = tonumber(part)
		if value == nil or value ~= value or math.abs(value) == math.huge then
			return nil
		end
		values[index] = value
	end
	return values
end

------------------------------ Module ------------------------------

local function Main()
	local ValueCodec = {}
	local constructors = {
		Vector2 = { Vector2.new, 2, 2 },
		Vector3 = { Vector3.new, 3, 3 },
		UDim = { UDim.new, 2, 2 },
		UDim2 = { UDim2.new, 4, 4 },
		CFrame = {
			function(...)
				return CFrame.new(...)
			end,
			12,
			12,
		},
		Rect = { Rect.new, 4, 4 },
		NumberRange = {
			function(...)
				return NumberRange.new(...)
			end,
			1,
			2,
		},
		Color3 = { Color3.fromRGB, 3, 3 },
	}

	function ValueCodec.Parse(typeName: string, text: string)
		if typeName == "Content" and Content then
			if text == "" then return Content.none end
			local ok, value = pcall(Content.fromUri, text)
			return if ok then value else nil
		end
		if typeName == "string" or typeName == "ContentId" or typeName == "Content" then
			return text
		end
		if typeName == "Font" then
			local ok, font = pcall(function()
				local fields = string.split(text, ",")
				assert(#fields <= 3)
				local function field(i, fallback)
					return if fields[i] then string.match(fields[i], "^%s*(.-)%s*$") else fallback
				end
				local family = field(1, "")
				if #fields == 1 and not string.find(family, "://", 1, true) then
					return Font.fromEnum(Enum.Font[family])
				end
				assert(family ~= "")
				return Font.new(family, Enum.FontWeight[field(2, "Regular")], Enum.FontStyle[field(3, "Normal")])
			end)
			return if ok then font else nil
		end
		if numberTypes[typeName] then
			local value = tonumber(text)
			return if value and value == value and math.abs(value) ~= math.huge then value else nil
		end
		if typeName == "Ray" then
			local values = parseNumbers(text, 6, 6)
			if not values then
				return nil
			end
			return Ray.new(Vector3.new(values[1], values[2], values[3]), Vector3.new(values[4], values[5], values[6]))
		end
		if typeName == "Color3" then
			local hex = string.match(text, "^%s*#?(%x+)%s*$")
			if hex and (#hex == 3 or #hex == 6) then
				if #hex == 3 then hex = string.gsub(hex, "%x", "%0%0") end
				return Color3.fromRGB(tonumber(string.sub(hex, 1, 2), 16), tonumber(string.sub(hex, 3, 4), 16), tonumber(string.sub(hex, 5), 16))
			end
		end
		local constructor = constructors[typeName]
		if not constructor then
			return nil
		end
		local shorthand = typeName == "Vector3" or typeName == "Vector2" or typeName == "Color3" or typeName == "UDim2"
		local values = parseNumbers(text, if shorthand then 1 else constructor[2], constructor[3])
		if not values then
			return nil
		end
		if #values < constructor[2] then
			if typeName == "UDim2" and #values <= 2 then
				local x, y = values[1], values[2] or values[1]
				return UDim2.new(
					if math.abs(x) <= 1 then x else 0, if math.abs(x) > 1 then x else 0,
					if math.abs(y) <= 1 then y else 0, if math.abs(y) > 1 then y else 0
				)
			end
			if #values ~= 1 then return nil end
			local scalar = values[1]
			if typeName == "Color3" and scalar >= 0 and scalar <= 1 then scalar = (scalar * 255) // 1 end
			values = table.create(constructor[2], scalar)
		end
		local success, value = pcall(constructor[1], table.unpack(values))
		return if success then value else nil
	end

	function ValueCodec.Format(typeName: string, value): string
		if typeName == "Content" and typeof(value) == "Content" then
			if value == Content.none then return "" end
			return value.Uri or tostring(value)
		end
		if typeName == "Font" then
			return table.concat({ value.Family, value.Weight.Name, value.Style.Name }, ", ")
		elseif typeName == "Color3" then
			return Lib.ColorToBytes(value)
		elseif typeName == "NumberRange" then
			return value.Min .. ", " .. value.Max
		end
		return tostring(value)
	end

	function ValueCodec.ToLuau(value: any, path: (Instance, boolean) -> string): string?
		local kind = typeof(value)
		if value == nil or kind == "boolean" or kind == "EnumItem" then return tostring(value) end
		if kind == "string" then return Quote(value) end
		if kind == "number" then return Number(value) end
		if kind == "Instance" then return InstanceExpression(value, path) end
		if kind == "Color3" then return Color(value) end
		if kind == "BrickColor" then return Construct(kind, value.Number) end
		if kind == "Vector2" or kind == "Vector2int16" then return Construct(kind, value.X, value.Y) end
		if kind == "Vector3" or kind == "Vector3int16" then return Construct(kind, value.X, value.Y, value.Z) end
		if kind == "CFrame" then return Construct(kind, value:GetComponents()) end
		if kind == "UDim" then return Construct(kind, value.Scale, value.Offset) end
		if kind == "UDim2" then return Construct(kind, value.X.Scale, value.X.Offset, value.Y.Scale, value.Y.Offset) end
		if kind == "NumberRange" then return Construct(kind, value.Min, value.Max) end
		if kind == "Rect" then return Construct(kind, value.Min.X, value.Min.Y, value.Max.X, value.Max.Y) end
		if kind == "Ray" then return `Ray.new({Vector(value.Origin)}, {Vector(value.Direction)})` end
		if kind == "Font" then return `Font.new({Quote(value.Family)}, {value.Weight}, {value.Style})` end
		if kind == "DateTime" then return `DateTime.fromUnixTimestampMillis({value.UnixTimestampMillis})` end
		if kind == "PhysicalProperties" then
			local args = { value.Density, value.Friction, value.Elasticity, value.FrictionWeight, value.ElasticityWeight }
			local ok, absorption = pcall(function(): number return value.AcousticAbsorption end)
			if ok then args[6] = absorption end
			return Construct(kind, table.unpack(args))
		end
		if kind == "ColorSequence" or kind == "NumberSequence" then
			local points = {}
			for i, point in value.Keypoints do
				points[i] = if kind == "ColorSequence"
					then `ColorSequenceKeypoint.new({Number(point.Time)}, {Color(point.Value)})`
					else Construct("NumberSequenceKeypoint", point.Time, point.Value, point.Envelope)
			end
			return kind .. ".new({" .. table.concat(points, ", ") .. "})"
		end
		if kind == "Axes" or kind == "Faces" then
			local items = {}
			local enum = if kind == "Axes" then Enum.Axis else Enum.NormalId
			for _, item in enum:GetEnumItems() do
				if value[item.Name] then table.insert(items, tostring(item)) end
			end
			return kind .. ".new(" .. table.concat(items, ", ") .. ")"
		end
		if kind == "Content" then
			if value == Content.none then return "Content.none" end
			if value.Uri then return `Content.fromUri({Quote(value.Uri)})` end
			local object = value.Object and InstanceExpression(value.Object, path)
			if object then return `Content.fromObject({object})` end
		end
		return nil
	end

	return ValueCodec
end

return { InitDeps = InitDeps, Main = Main }
