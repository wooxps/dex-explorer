--!strict

local Settings, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Settings = deps.Settings
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Panels = {}

	local function createToolbar(explorer: boolean): Folder
		local items = Create("Folder", {
			Name = if explorer then "ExplorerItems" else "Items",
		})
		local toolBar = Create("Frame", {
			Name = "ToolBar",
			Parent = items,
			BackgroundColor3 = Color3.fromRGB(52, 52, 52),
			BorderSizePixel = 0,
			Size = UDim2.new(1, 0, 0, 22),
		})
		local searchFrame = Create("Frame", {
			Name = "SearchFrame",
			Parent = toolBar,
			BackgroundColor3 = Color3.fromRGB(38, 38, 38),
			BorderColor3 = Color3.fromRGB(30, 30, 30),
			BorderSizePixel = 0,
			Position = UDim2.fromOffset(3, 1),
			Size = UDim2.new(1, -6, 0, 18),
		})
		Create("TextBox", {
			Name = "SearchBox",
			Parent = searchFrame,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			ClearTextOnFocus = false,
			Font = Enum.Font.BuilderSans,
			PlaceholderColor3 = Color3.fromRGB(100, 100, 100),
			PlaceholderText = if explorer then "Search workspace" else "Search properties",
			Position = UDim2.fromOffset(4, 0),
			Size = UDim2.new(1, -24, 0, 18),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		Create("UICorner", {
			Parent = searchFrame,
			CornerRadius = UDim.new(0, 2),
		})
		if explorer then
			Create("UIStroke", {
				Parent = searchFrame,
				Thickness = 1.4,
				Color = Color3.fromRGB(42, 42, 42),
			})
		end
		local reset = Create("TextButton", {
			Name = "Reset",
			Parent = searchFrame,
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(32, 32, 32),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.new(1, -17, 0, 1),
			Size = UDim2.fromOffset(16, 16),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
		})
		Create("ImageLabel", {
			Parent = reset,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5034718129",
			ImageColor3 = Color3.fromRGB(100, 100, 100),
			Size = UDim2.fromOffset(16, 16),
		})
		local refresh = Create("TextButton", {
			Name = "Refresh",
			Parent = toolBar,
			AutoButtonColor = false,
			BackgroundColor3 = Color3.fromRGB(32, 32, 32),
			BackgroundTransparency = 1,
			BorderSizePixel = 0,
			Font = Enum.Font.BuilderSans,
			Position = UDim2.new(1, -20, 0, 1),
			Size = UDim2.fromOffset(18, 18),
			Text = "",
			TextColor3 = Color3.fromRGB(255, 255, 255),
			TextSize = 14,
			Visible = false,
		})
		Create("ImageLabel", {
			Parent = refresh,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			Image = "rbxassetid://5642310344",
			Position = UDim2.fromOffset(3, 3),
			Size = UDim2.fromOffset(12, 12),
		})
		return items
	end

	function Panels.Explorer(): Folder
		local items = createToolbar(true)
		Create("ScrollingFrame", {
			Name = "List",
			Parent = items,
			CanvasPosition = Vector2.new(0, 0),
			CanvasSize = UDim2.fromOffset(0, 0),
			BorderSizePixel = 0,
			ScrollBarThickness = 6,
			VerticalScrollBarInset = Enum.ScrollBarInset.ScrollBar,
			ScrollBarImageColor3 = Settings.Theme.ExplorerScrollBar or Color3.fromRGB(116, 116, 118),
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(0, 23),
			Size = UDim2.new(1, 0, 1, -23),
		})
		return items
	end

	function Panels.Properties(): Folder
		local items = createToolbar(false)
		Create("Frame", {
			Name = "ScrollCorner",
			Parent = items,
			BackgroundColor3 = Color3.fromRGB(40, 40, 40),
			BorderSizePixel = 0,
			Position = UDim2.new(1, -16, 1, -16),
			Size = UDim2.fromOffset(16, 16),
			Visible = false,
		})
		Create("Frame", {
			Name = "List",
			Parent = items,
			BackgroundColor3 = Color3.fromRGB(255, 255, 255),
			BackgroundTransparency = 1,
			ClipsDescendants = true,
			Position = UDim2.fromOffset(0, 23),
			Size = UDim2.new(1, 0, 1, -23),
		})
		return items
	end

	return table.freeze(Panels)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
