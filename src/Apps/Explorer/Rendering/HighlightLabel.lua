--!strict

local classColors = table.freeze({
	Part = Color3.fromRGB(117, 183, 255),
	MeshPart = Color3.fromRGB(181, 155, 255),
	Model = Color3.fromRGB(255, 191, 112),
	UnionOperation = Color3.fromRGB(112, 221, 179),
})
local neutral = Color3.fromRGB(168, 175, 188)
local white = Color3.fromRGB(255, 255, 255)

local function Line(parent: Frame, name: string, y: number, size: number, color: Color3): TextLabel
	local line = Instance.new("TextLabel")
	line.Name = name
	line.BackgroundTransparency = 1
	line.Position = UDim2.fromOffset(8, y)
	line.Size = UDim2.new(1, -16, 0, size + 2)
	line.TextColor3 = color
	line.Font = if size == 14 then Enum.Font.BuilderSansMedium else Enum.Font.BuilderSans
	line.TextSize = size
	line.TextTruncate = Enum.TextTruncate.AtEnd
	line.Text = ""
	line.Parent = parent
	return line
end

local function VectorText(value: Vector3): string
	return string.format("%.1f, %.1f, %.1f", value.X, value.Y, value.Z)
end

local function CreateModule(apps: { ExplorerPolicy: { FormatName: (string) -> string } })
	local updates: { [() -> ()]: boolean } = {}
	local batch = {}
	local scheduled = false

	local function Refresh(): ()
		for update in updates do
			table.insert(batch, update)
		end
		local deadline = os.clock() + 0.001
		for index, update in batch do
			if updates[update] then
				local ok, problem = pcall(update)
				if not ok then
					updates[update] = nil
					warn("[Dex] Highlight label: " .. tostring(problem))
				end
			end
			if index < #batch and os.clock() >= deadline then
				task.wait()
				deadline = os.clock() + 0.001
			end
		end
		table.clear(batch)
		scheduled = next(updates) ~= nil
		if scheduled then task.delay(0.25, Refresh) end
	end

	local function Attach(object: BasePart | Model, parent: Instance, details: boolean, textService: TextService): () -> ()
		local isModel = object:IsA("Model")
		local gui = Instance.new("BillboardGui")
		gui.Name = "ObjectHighlightLabel"
		gui.Archivable = false
		gui.AlwaysOnTop = true
		gui.LightInfluence = 0
		gui.SizeOffset = Vector2.new(0, 0.5)
		local card = Instance.new("Frame")
		card.Name = "Card"
		card.BackgroundColor3 = Color3.fromRGB(25, 26, 31)
		card.BackgroundTransparency = 0.13
		card.BorderSizePixel = 0
		card.Size = UDim2.new(1, 0, 1, -6)
		card.Parent = gui
		Instance.new("UICorner", card).CornerRadius = UDim.new(0, 5)
		local title = Line(card, "ObjectName", 4, 14, white)
		local class = Line(card, "ClassNameLabel", 21, 12, classColors[object.ClassName] or neutral)
		class.Text = object.ClassName
		local position = if details then Line(card, "PositionLabel", 38, 12, neutral) else nil
		local size = if details then Line(card, "SizeLabel", 53, 12, neutral) else nil
		local material = if details and not isModel then Line(card, "MaterialLabel", 68, 12, neutral) else nil
		local height = if material then 93 elseif details then 78 else 46
		local bounds = Vector2.new(10000, 40)
		local minWidth = if details then 184 else math.max(56, textService:GetTextSize(class.Text, 12, class.Font, bounds).X)
		local function Rename(): ()
			local name = apps.ExplorerPolicy.FormatName(object.Name):gsub("\t", " ")
			title.Text = if name == "" then "(unnamed)" else name
			local width = textService:GetTextSize(title.Text, 14, title.Font, bounds).X
			gui.Size = UDim2.fromOffset(math.clamp(math.ceil(width), minWidth, 224) + 16, height)
		end

		local lastPosition, lastSize, lastMaterial
		local function Update(): ()
			local center, dimensions
			if isModel then
				local anchor = object.PrimaryPart or object:FindFirstChildWhichIsA("BasePart", true)
				if gui.Adornee ~= anchor then gui.Adornee = anchor end
				if gui.Enabled ~= (anchor ~= nil) then gui.Enabled = anchor ~= nil end
				if not anchor then return end
				local box, extent = object:GetBoundingBox()
				local halfHeight = (math.abs(box.RightVector.Y) * extent.X + math.abs(box.UpVector.Y) * extent.Y
					+ math.abs(box.LookVector.Y) * extent.Z) * 0.5
				local offset = box.Position - anchor.Position + Vector3.new(0, halfHeight, 0)
				if gui.StudsOffsetWorldSpace ~= offset then gui.StudsOffsetWorldSpace = offset end
				center, dimensions = box.Position, extent
			else
				center, dimensions = object.Position, object.Size
				if material and lastMaterial ~= object.Material then
					lastMaterial = object.Material
					material.Text = lastMaterial.Name
				end
			end
			if position and center ~= lastPosition then
				lastPosition = center
				position.Text = "Position  " .. VectorText(center)
			end
			if size and dimensions ~= lastSize then
				lastSize = dimensions
				size.Text = "Size  " .. VectorText(dimensions)
			end
		end

		Rename()
		if not isModel then
			gui.Adornee = object
			gui.ExtentsOffset = Vector3.new(0, 1, 0)
		end
		if isModel or details then Update() end
		local renamed = object:GetPropertyChangedSignal("Name"):Connect(Rename)
		gui.Parent = parent
		if isModel or details then
			updates[Update] = true
			if not scheduled then
				scheduled = true
				task.delay(0.25, Refresh)
			end
		end
		return function()
			updates[Update] = nil
			renamed:Disconnect()
			gui:Destroy()
		end
	end
	return table.freeze({ Attach = Attach })
end

return { Main = CreateModule }
