--!strict

local Main, Lib, Create, Theme, Input

------------------------------ Types ------------------------------

type Choice = { Text: string, Detail: string, Insert: string }
type Controls = {
	Window: any,
	Command: TextBox,
	History: TextButton,
	Run: TextButton,
	Clear: () -> (),
	Write: (string, boolean, boolean) -> (),
	RunLuau: (string) -> (),
}

------------------------------ Constants ------------------------------

local HistoryLimit = 50
local RowHeight = 22
local MaxRows = 6

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main, Lib, Create = deps.Main, deps.Lib, deps.createSimple
	Theme, Input = deps.Settings.Theme, deps.service.UserInputService
end

------------------------------ Module ------------------------------

local function CreateModule(apps: any): any
	local function Bind(controls: Controls): ()
		local window, command = controls.Window, controls.Command
		local content = window.GuiElems.Content
		local history: { string } = {}
		local cursor, draft = 0, ""
		local choices: { Choice } = {}
		local rows = {}
		local selected, pageSize = 0, 0
		local showingHistory = false
		local inserted: string?
		local commands

		local popup = Create("Frame", {
			Name = "CommandSuggestions", Parent = content, Visible = false, Active = true,
			AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 25, 1, -33),
			BackgroundColor3 = Lib.Palette.Surface, BorderSizePixel = 0, ZIndex = 5,
		})
		Create("UIStroke", { Parent = popup, Color = Lib.Palette.Hover })
		local list = Create("ScrollingFrame", {
			Name = "Choices", Parent = popup, Active = true, BorderSizePixel = 0,
			BackgroundTransparency = 1, ScrollingDirection = Enum.ScrollingDirection.Y,
			ScrollBarThickness = 4, ScrollBarImageColor3 = Lib.Palette.Pressed, ZIndex = 6,
		})
		local footer = Create("TextLabel", {
			Name = "Hints", Parent = popup, BackgroundColor3 = Lib.Palette.Header,
			BorderSizePixel = 0, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
			Size = UDim2.new(1, 0, 0, RowHeight), Position = UDim2.new(0, 0, 1, -RowHeight),
			Font = Lib.StudioFont, TextSize = 12, TextColor3 = Lib.Palette.Text, ZIndex = 6,
		})

		local function Close(): ()
			popup.Visible = false
			showingHistory = false
			selected = 0
			choices = {}
		end

		local function ClearHistory(): ()
			table.clear(history)
			cursor, draft = 0, ""
			for _, row in rows do row.Button.Text = "" end
		end

		local function Commands(): any
			if not commands then commands = apps.TerminalCommands.new(controls.Clear, ClearHistory) end
			return commands
		end

		local function Fill(text: string): ()
			Close()
			inserted = text
			command.Text = text
			if not command:IsFocused() then command:CaptureFocus() end
			command.SelectionStart = -1
			command.CursorPosition = #text + 1
		end

		local Show: ({ Choice }, boolean) -> ()
		local function Choose(index: number): ()
			local choice = choices[index]
			if not choice then return end
			cursor = 0
			Fill(choice.Insert)
			if string.sub(choice.Insert, -1) == " " and string.sub(choice.Insert, 1, 1) == "/" then
				Show(Commands().Suggest(choice.Insert), false)
			end
		end

		local function Highlight(index: number, scroll: boolean): ()
			if #choices == 0 then return end
			if rows[selected] then rows[selected].Button.BackgroundTransparency = 1 end
			selected = (index - 1) % #choices + 1
			rows[selected].Button.BackgroundTransparency = 0
			if scroll then
				local top = (selected - 1) * RowHeight
				local y = math.clamp(list.CanvasPosition.Y, top - (pageSize - 1) * RowHeight, top)
				list.CanvasPosition = Vector2.new(0, y)
			end
		end

		local function MakeRow(index: number): any
			local button = Create("TextButton", {
				Name = "CommandChoice", Parent = list, AutoButtonColor = false, BorderSizePixel = 0,
				BackgroundColor3 = Theme.ListSelection, BackgroundTransparency = 1,
				Position = UDim2.fromOffset(0, (index - 1) * RowHeight), Size = UDim2.new(1, 0, 0, RowHeight),
				Font = Enum.Font.Code, TextSize = 14, TextColor3 = Theme.SelectedText,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 7,
			})
			local detail = Create("TextLabel", {
				Name = "Description", Parent = button, BackgroundTransparency = 1, BorderSizePixel = 0,
				Font = Lib.StudioFont, TextSize = 12, TextColor3 = Theme.Text,
				TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 8,
			})
			button.MouseEnter:Connect(function() Highlight(index, false) end)
			button.Activated:Connect(function() Choose(index) end)
			return { Button = button, Detail = detail }
		end

		local function Resize(): ()
			if not popup.Visible then return end
			local available = math.max(1, (content.AbsoluteSize.Y - 66) // RowHeight)
			local width = content.AbsoluteSize.X - 76
			local hints = available >= 3 and Input.KeyboardEnabled and width >= 263 and #choices > 0
			local extra = if hints then 1 else 0
			pageSize = math.min(MaxRows, math.max(#choices, 1), available - extra)
			popup.Size = UDim2.new(1, -76, 0, (pageSize + extra) * RowHeight)
			list.Size = UDim2.new(1, 0, 0, pageSize * RowHeight)
			list.CanvasSize = UDim2.fromOffset(0, #choices * RowHeight)
			footer.Visible = hints or #choices == 0
			local column = math.max(152, width * 0.38)
			for i = 1, #choices do
				local detail = rows[i].Detail
				detail.Visible = width >= 245 and choices[i].Detail ~= ""
				detail.Position = UDim2.fromOffset(column, 0)
				detail.Size = UDim2.new(1, -column - 8, 1, 0)
			end
			if selected > 0 then Highlight(selected, true) end
		end

		Show = function(items: { Choice }, isHistory: boolean): ()
			Close()
			if #items == 0 and not isHistory then return end
			choices, showingHistory = items, isHistory
			for i, choice in items do
				local row = rows[i] or MakeRow(i)
				rows[i] = row
				row.Button.Visible = true
				row.Button.BackgroundTransparency = 1
				row.Button.Text = " " .. choice.Text
				row.Detail.Text = choice.Detail
			end
			for i = #items + 1, #rows do rows[i].Button.Visible = false end
			footer.Text = if #items == 0 then "  No command history"
				elseif isHistory then "  ↑ ↓  Navigate     Enter  Recall     Esc  Dismiss"
				else "  ↑ ↓  Navigate     Tab  Complete     Esc  Dismiss"
			popup.Visible = true
			list.CanvasPosition = Vector2.new(0, 0)
			Resize()
			Highlight(1, true)
		end

		local function Suggest(): ()
			local text = command.Text
			if text == inserted then return end
			inserted = nil
			cursor, draft = 0, ""
			if not command:IsFocused() or not string.find(text, "^%s*/") then
				if popup.Visible then Close() end
				return
			end
			Show(Commands().Suggest(text), false)
		end

		local function Submit(): ()
			local text = command.Text
			Close()
			if not string.find(text, "%S") then return end
			local index = table.find(history, text)
			if index then table.remove(history, index) end
			table.insert(history, 1, text)
			if #history > HistoryLimit then table.remove(history) end
			cursor, draft, inserted = 0, "", nil
			command.Text = ""
			if not string.find(text, "^%s*/") then
				controls.RunLuau(text)
				return
			end
			controls.Write(text, true, false)
			local ok, result = pcall(Commands().Run, text)
			if result and Main.Alive then controls.Write(tostring(result), false, not ok) end
		end

		content:GetPropertyChangedSignal("AbsoluteSize"):Connect(Resize)
		controls.History.Activated:Connect(function()
			if showingHistory then Close() return end
			local items = table.create(#history)
			for _, text in history do
				table.insert(items, { Text = text, Detail = "", Insert = text })
			end
			if not command:IsFocused() then command:CaptureFocus() end
			Show(items, true)
		end)
		controls.Run.Activated:Connect(Submit)
		command:GetPropertyChangedSignal("Text"):Connect(Suggest)
		command.Focused:Connect(function()
			if not showingHistory then Suggest() end
		end)
		command.FocusLost:Connect(function(enterPressed: boolean, cause: InputObject?)
			if enterPressed then
				if showingHistory then
					if selected == 0 then Close() else Choose(selected) end
				else
					Submit()
				end
			elseif popup.Visible and not (cause and (Lib.CheckMouseInGui(popup, cause.Position)
				or Lib.CheckMouseInGui(controls.History, cause.Position))) then
				Close()
			end
		end)
		Main.TrackSignal(Input.InputBegan, function(input: InputObject)
			if not popup.Visible and not command:IsFocused() then return end
			local kind, key = input.UserInputType, input.KeyCode
			if kind == Enum.UserInputType.MouseButton1 or kind == Enum.UserInputType.MouseButton2
				or kind == Enum.UserInputType.Touch then
				if popup.Visible and not Lib.CheckMouseInGui(popup, input.Position)
					and not Lib.CheckMouseInGui(controls.History, input.Position)
					and not Lib.CheckMouseInGui(command, input.Position) then Close() end
				return
			end
			if key == Enum.KeyCode.Escape then Close() return end
			if not command:IsFocused() or not window:IsContentVisible() then return end
			if key == Enum.KeyCode.Tab and popup.Visible then
				Choose(selected)
			elseif key == Enum.KeyCode.Up or key == Enum.KeyCode.Down then
				if Lib.IsCtrlDown() or Lib.IsShiftDown() then return end
				local step = if key == Enum.KeyCode.Up then -1 else 1
				if popup.Visible then
					Highlight(selected + step, true)
				elseif #history > 0 then
					if cursor == 0 then draft = command.Text end
					cursor = math.clamp(cursor - step, 0, #history)
					Fill(history[cursor] or draft)
				end
			end
		end)
		Main.TrackSignal(window.OnMinimize, Close)
		Main.TrackSignal(window.OnDeactivate, Close)
		Main.AddCleanup(ClearHistory)
	end

	return table.freeze({ Bind = Bind })
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
