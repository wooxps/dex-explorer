--!strict

local Main, Lib, Apps, Settings, createSimple

local function InitDeps(data: any): ()
	Main, Lib, Apps, Settings, createSimple = data.Main, data.Lib, data.Apps, data.Settings, data.createSimple
end

local LiteralTypes = table.freeze({
	ExprConstantString = "string",
	ExprConstantNumber = "number",
	ExprConstantBool = "boolean",
})

type Finding = { Kind: string, Message: string, Line: number, Column: number, Offset: number }
type Checkpoint = () -> boolean

local function Check(source: string, checkpoint: Checkpoint?): { Finding }?
	local parser = Apps.EditorParser
	local record = parser.Parse(source, checkpoint)
	if not record then return nil end
	local results = {}
	local function Add(kind: string, message: string, line: number, column: number): ()
		table.insert(results, {
			Kind = kind, Message = message, Line = line, Column = column,
			Offset = (record.Starts[line] or 1) + column - 1,
		})
	end
	for _, problem in record.Diagnostics.Errors do
		Add("Syntax", problem.Message, problem.Line, problem.Column)
	end
	if not record.Diagnostics.Available then Add("Syntax", record.Diagnostics.Message, 1, 1) end
	if not record.Diagnostics.Passed then return results end

	local types, lint = true, true
	for line in source:gmatch("[^\n]+") do
		if line:match("^%s*%-%-!nocheck%s*$") then types = false end
		if line:match("^%s*%-%-!nolint%s*$") or line:match("^%s*%-%-!nolint%s+LocalUnused%s*$") then lint = false end
		if line:find("%S") and not line:match("^%s*%-%-") then break end
	end
	if not types and not lint then return results end
	local declarations, used = {}, {}
	for index, node in parser.Nodes(record, checkpoint) do
		if index % 256 == 0 and checkpoint and not checkpoint() then return nil end
		if node.kind == "StatLocal" and not node.isExported then
			for i, variable in node.vars do
				if lint and variable.name:sub(1, 1) ~= "_" then table.insert(declarations, variable) end
				local annotation, value = variable.annotation, node.values[i]
				if not types or not annotation or not value or annotation.kind ~= "TypeReference"
					or annotation.prefix or annotation.hasParameterList then continue end
				local expected = annotation.name
				local actual = LiteralTypes[value.kind]
				if actual and expected ~= actual and (expected == "number" or expected == "string" or expected == "boolean") then
					local start = value.location.begin
					Add("Type", "Expected " .. expected .. ", got " .. actual, start.x + 1, start.y + 1)
				end
			end
		elseif node.kind == "ExprLocal" then
			used[node["local"]] = true
		elseif node.prefixLocal then
			used[node.prefixLocal] = true
		end
	end
	if checkpoint and not checkpoint() then return nil end
	for _, variable in declarations do
		if not used[variable] then
			local start = variable.location.begin
			Add("Lint", "Variable '" .. variable.name .. "' is never used", start.x + 1, start.y + 1)
		end
	end
	table.sort(results, function(a: Finding, b: Finding): boolean return a.Offset < b.Offset end)
	return results
end

local function Attach(viewer: any, frame: any, editor: any): any
	local window = Lib.Window.new()
	window:SetTitle("Script Analysis")
	window.MinX, window.MinY = 320, 140
	window:Resize(540, 260)
	if window.SetResizeHandleStyle then window:SetResizeHandleStyle("Dock") end
	local content = window.GuiElems.Content
	local theme = Settings.Theme
	local function Button(parent: GuiObject, caption: string, y: number): TextButton
		local item = createSimple("TextButton", {
			Parent = parent, BorderSizePixel = 0, Text = caption, BackgroundColor3 = theme.Main2,
			TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, 0, 0, 24),
			Position = UDim2.fromOffset(0, y), TextXAlignment = Enum.TextXAlignment.Left,
		})
		Lib.StudioText(item)
		return item
	end
	local refresh = Button(content, "Refresh", 0)
	refresh.Size = UDim2.fromOffset(72, 26)
	refresh.TextXAlignment = Enum.TextXAlignment.Center
	local scope = Button(content, "    Display only current script", 0)
	scope.Position = UDim2.fromOffset(76, 0)
	scope.Size = UDim2.new(1, -76, 0, 26)
	local list = createSimple("ScrollingFrame", {
		Name = "Diagnostics", Parent = content, Position = UDim2.fromOffset(0, 27),
		Size = UDim2.new(1, 0, 1, -51), BorderSizePixel = 0, ScrollBarThickness = 8,
		BackgroundColor3 = theme.Main1, CanvasSize = UDim2.fromOffset(0, 0),
	})
	local status = createSimple("TextLabel", {
		Parent = content, BackgroundTransparency = 1, Size = UDim2.new(1, -12, 0, 24),
		Position = UDim2.new(0, 6, 1, -24), TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
	})
	Lib.StudioText(status)
	status.TextColor3 = theme.PlaceholderText
	local ticket, currentOnly = 0, false
	local results, rows = {}, {}
	local function Source(doc: any): string
		return if doc == viewer.ActiveDocument then frame:GetText() else doc.text
	end
	local function Clear(): ()
		ticket += 1
		table.clear(results)
		for _, row in rows do row.Visible = false end
		list.CanvasSize = UDim2.fromOffset(0, 0)
		list.CanvasPosition = Vector2.new(0, 0)
	end
	local Refresh
	local function Paint(): ()
		local first = math.floor(list.CanvasPosition.Y / 24)
		local count = math.min(#results, math.ceil(list.AbsoluteSize.Y / 24) + 1)
		for i = 1, math.max(count, #rows) do
			local entry = results[first + i]
			local row = rows[i]
			if not entry or i > count then
				if row then row.Visible = false end
				continue
			end
			if not row then
				row = Button(list, "", 0)
				rows[i] = row
				row.Size = UDim2.new(1, -9, 0, 24)
				row.Activated:Connect(function()
					local hit = results[math.floor(row.Position.Y.Offset / 24) + 1]
					if not hit then return end
					if not table.find(viewer.Documents, hit.Document) or Source(hit.Document) ~= hit.Text then
						Refresh()
						return
					end
					editor:Show()
					viewer.SelectDocument(hit.Document)
					local offset = hit.Finding.Offset
					viewer.ApplyEditorEdit({ Changed = false, Anchor = offset, Caret = offset }, true)
					frame.GuiElems.EditBox:CaptureFocus()
				end)
			end
			local finding = entry.Finding
			row.Position = UDim2.fromOffset(0, (first + i - 1) * 24)
			row.Text = string.format("  %s   %s (%d,%d)   %s", finding.Kind, entry.Document.title,
				finding.Line, finding.Column, finding.Message)
			row.TextColor3 = if finding.Kind == "Lint" then Color3.fromRGB(239, 181, 66) else Color3.fromRGB(237, 97, 97)
			row.Visible = true
		end
	end
	Refresh = function(): ()
		Clear()
		local version = ticket
		local documents = if currentOnly then { viewer.ActiveDocument } else table.clone(viewer.Documents)
		status.Text = "Checking scripts…"
		task.defer(function()
			local deadline = os.clock() + 0.004
			local function Current(): boolean
				if os.clock() >= deadline then
					task.wait()
					deadline = os.clock() + 0.004
				end
				return ticket == version and Main.Alive and window:IsVisible()
			end
			for _, doc in documents do
				if not Current() then return end
				local text = Source(doc)
				local findings = Check(text, Current)
				if not findings or not Current() then return end
				for _, finding in findings do
					table.insert(results, { Document = doc, Text = text, Finding = finding })
				end
			end
			if not Current() then return end
			list.CanvasSize = UDim2.fromOffset(0, #results * 24)
			status.Text = string.format("%d in %d open scripts  ·  Syntax, literal types, unused locals", #results, #documents)
			Paint()
		end)
	end
	list:GetPropertyChangedSignal("CanvasPosition"):Connect(Paint)
	list:GetPropertyChangedSignal("AbsoluteSize"):Connect(Paint)
	refresh.Activated:Connect(Refresh)
	scope.Activated:Connect(function()
		currentOnly = not currentOnly
		scope.Text = (if currentOnly then " ✓ " else "    ") .. "Display only current script"
		Refresh()
	end)
	window.OnActivate:Connect(Refresh)
	window.OnRestore:Connect(Refresh)
	window.OnDeactivate:Connect(Clear)
	return { Window = window, Refresh = Refresh }
end

local function CreateModule()
	return table.freeze({ Check = Check, Attach = Attach })
end

return { InitDeps = InitDeps, Main = CreateModule }
