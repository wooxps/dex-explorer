--!strict

local Main, Apps, Settings, service

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Apps = deps.Apps
	Settings = deps.Settings
	service = deps.service
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Input = {}
	Main.FocusIndicators = setmetatable({}, { __mode = "k" })
	Main.GuiFocusOwners = setmetatable({}, { __mode = "k" })
	Main.ActiveFocusOwner = nil

	Input.RegisterGuiFocusOwner = function(gui: Instance, owner: any): ()
		if gui then
			Main.GuiFocusOwners[gui] = owner
		end
	end

	Input.FocusOwnerForObject = function(object: Instance?): any
		local current = object
		while current do
			local owner = Main.GuiFocusOwners[current]
			if owner then
				return owner
			end
			current = current.Parent
		end
	end

	Input.RegisterFocusIndicator = function(owner: any, setVisible: (boolean) -> ()): ()
		if owner and type(setVisible) == "function" then
			Main.FocusIndicators[owner] = setVisible
		end
	end

	Input.UpdateFocusIndicator = function(): ()
		local enabled = Main.Alive and Settings.Interface.FocusIndicator
		for owner, setVisible in Main.FocusIndicators do
			pcall(setVisible, enabled and owner == Main.ActiveFocusOwner)
		end
	end

	Input.SetFocusOwner = function(owner: any): ()
		Main.ActiveFocusOwner = owner
		Main.UpdateFocusIndicator()
	end

	Main.GameInputLocked = false
	Main.InputLockActionNames = {}
	Main.InputLockPriority = 10000000
	Main.InputLockActionPrefix = "__DexExplorerInputLock_"
		.. tostring(math.floor(os.clock() * 1000000))
		.. "_"
		.. tostring(math.random(1, 1000000000))
		.. "_"

	Input.IsDexGuiObject = function(object: Instance?): boolean
		local current = object
		while current do
			if Main.InternalGuis[current] then
				return true
			end
			current = current.Parent
		end
		return false
	end

	local function isMeaningfulDexHit(object: Instance): boolean
		if not object or not Main.IsDexGuiObject(object) then
			return false
		end
		local ancestor = object
		while ancestor do
			if Main.InternalGuis[ancestor] and ancestor.Parent == nil then
				return false
			end
			if ancestor:IsA("GuiObject") and not ancestor.Visible then
				return false
			end
			if ancestor:IsA("ScreenGui") and not ancestor.Enabled then
				return false
			end
			if Main.FocusIgnoredGuis and Main.FocusIgnoredGuis[ancestor] then
				return false
			end
			ancestor = ancestor.Parent
		end
		local ok, result = pcall(function()
			if not object:IsA("GuiObject") or not object.Visible then
				return false
			end
			if object:IsA("Frame") or object:IsA("ScrollingFrame") then
				return object.Active or object.BackgroundTransparency < 0.995 or object.BorderSizePixel > 0
			elseif object:IsA("CanvasGroup") then
				return object.Active or object.GroupTransparency < 0.995 or object.BackgroundTransparency < 0.995
			end
			return true
		end)
		return ok and result or false
	end

	local function pointInGuiObject(object: GuiObject, x: number, y: number): boolean
		local ok, result = pcall(function()
			if not object:IsA("GuiObject") or not object.Visible then
				return false
			end
			local p, size = object.AbsolutePosition, object.AbsoluteSize
			if x < p.X or x >= p.X + size.X or y < p.Y or y >= p.Y + size.Y then
				return false
			end
			local current = object
			while current do
				if current:IsA("GuiObject") and not current.Visible then
					return false
				end
				if current:IsA("ScreenGui") and not current.Enabled then
					return false
				end
				if Main.InternalGuis[current] then
					return current.Parent ~= nil
				end
				current = current.Parent
			end
			return false
		end)
		return ok and result or false
	end

	local guiHitSnapshots = setmetatable({}, { __mode = "k" })
	local function guiHitCandidates(gui: any): any
		local snapshot = guiHitSnapshots[gui]
		if not snapshot then
			snapshot = { Dirty = true }
			guiHitSnapshots[gui] = snapshot
			local function invalidate()
				snapshot.Dirty = true
			end
			local ok = pcall(function()
				Main.TrackSignal(gui.DescendantAdded, invalidate)
				Main.TrackSignal(gui.DescendantRemoving, invalidate)
				Main.TrackSignal(gui.Destroying, function()
					guiHitSnapshots[gui] = nil
					snapshot.Items = nil
					snapshot.Roots = nil
				end)
			end)
			snapshot.Uncached = not ok
		end
		if snapshot.Dirty or snapshot.Uncached then
			local candidates, records, roots = {}, {}, {}
			for _, object in ipairs(gui:GetDescendants()) do
				if object:IsA("GuiObject") then
					candidates[#candidates + 1] = object
					records[object] = { Object = object, Children = {} }
				end
			end
			for _, object in ipairs(candidates) do
				local parent = object.Parent
				while parent and parent ~= gui and not records[parent] do
					parent = parent.Parent
				end
				local siblings = records[parent] and records[parent].Children or roots
				siblings[#siblings + 1] = records[object]
			end
			snapshot.Items = candidates
			snapshot.Roots = roots
			snapshot.Dirty = false
		end
		return snapshot.Items, snapshot.Roots
	end
	Main.AddCleanup(function()
		table.clear(guiHitSnapshots)
	end)
	local function findGuiHit(branches: any, x: number, y: number): any
		for _, branch in ipairs(branches) do
			local object = branch.Object
			if not object.Visible then
				continue
			end
			local p, size = object.AbsolutePosition, object.AbsoluteSize
			local inside = x >= p.X and x < p.X + size.X and y >= p.Y and y < p.Y + size.Y
			if inside and pointInGuiObject(object, x, y) and isMeaningfulDexHit(object) then
				return object
			end
			if not inside and object.ClipsDescendants then
				continue
			end
			local hit = findGuiHit(branch.Children, x, y)
			if hit then
				return hit
			end
		end
	end
	Input.IsPointInDexUI = function(x: number, y: number): boolean
		local roots = {}
		pcall(function()
			local playerGui = service.Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
			if playerGui then
				roots[#roots + 1] = playerGui
			end
		end)
		pcall(function()
			roots[#roots + 1] = service.CoreGui
		end)
		pcall(function()
			if gethui then
				local hidden = gethui()
				local duplicate = false
				for _, root in ipairs(roots) do
					if root == hidden then
						duplicate = true
						break
					end
				end
				if hidden and not duplicate then
					roots[#roots + 1] = hidden
				end
			end
		end)

		for _, root in ipairs(roots) do
			local ok, objects = pcall(function()
				return root:GetGuiObjectsAtPosition(x, y)
			end)
			if ok and type(objects) == "table" then
				for _, object in ipairs(objects) do
					if isMeaningfulDexHit(object) then
						return true, Main.FocusOwnerForObject(object)
					end
				end
			end
		end

		for gui in Main.InternalGuis do
			if gui.Parent == nil then
				continue
			end
			if Main.FocusIgnoredGuis and Main.FocusIgnoredGuis[gui] then
				continue
			end
			local enabled = true
			pcall(function()
				enabled = gui.Enabled
			end)
			if enabled then
				local ok, descendants, branches = pcall(guiHitCandidates, gui)
				if ok then
					local readable, hit = pcall(findGuiHit, branches, x, y)
					if readable and hit then
						return true, Main.FocusOwnerForObject(hit)
					end
					if not readable then
						for _, object in ipairs(descendants) do
							if pointInGuiObject(object, x, y) and isMeaningfulDexHit(object) then
								return true, Main.FocusOwnerForObject(object)
							end
						end
					end
				end
			end
		end
		return false, nil
	end

	local function unbindGameInputLock(): ()
		local cas = service.ContextActionService
		for _, name in ipairs(Main.InputLockActionNames) do
			pcall(function()
				cas:UnbindAction(name)
			end)
		end
		table.clear(Main.InputLockActionNames)
	end

	local function bindGameInputLock(): ()
		unbindGameInputLock()
		local cas = service.ContextActionService
		local sink = function()
			return Enum.ContextActionResult.Sink
		end

		local inputs = {}
		local seen = {}
		local function addInput(input)
			if input and not seen[input] then
				seen[input] = true
				inputs[#inputs + 1] = input
			end
		end
		pcall(function()
			for _, key in ipairs(Enum.KeyCode:GetEnumItems()) do
				addInput(key)
			end
		end)
		pcall(function()
			for _, action in ipairs(Enum.PlayerActions:GetEnumItems()) do
				addInput(action)
			end
		end)

		local chunkSize = 48
		for first = 1, #inputs, chunkSize do
			local chunk = {}
			for i = first, math.min(first + chunkSize - 1, #inputs) do
				chunk[#chunk + 1] = inputs[i]
			end
			local name = Main.InputLockActionPrefix .. tostring(#Main.InputLockActionNames + 1)
			local ok = pcall(function()
				cas:BindActionAtPriority(name, sink, false, Main.InputLockPriority, table.unpack(chunk))
			end)
			if ok then
				Main.InputLockActionNames[#Main.InputLockActionNames + 1] = name
			end
		end

		local pointerName = Main.InputLockActionPrefix .. "Pointer"
		local pointerHandler = function(_, state, input)
			if not Main.GameInputLocked then
				return Enum.ContextActionResult.Pass
			end
			if
				state == Enum.UserInputState.Begin
				and input
				and input.UserInputType == Enum.UserInputType.MouseButton2
			then
				local pos = input.Position
				if pos and not Main.IsPointInDexUI(pos.X, pos.Y) then
					Main.SetFocusOwner(nil)
					Main.SetGameInputLocked(false)
					return Enum.ContextActionResult.Pass
				end
			end
			return Enum.ContextActionResult.Sink
		end
		local ok = pcall(function()
			cas:BindActionAtPriority(
				pointerName,
				pointerHandler,
				false,
				Main.InputLockPriority,
				Enum.UserInputType.MouseButton2,
				Enum.UserInputType.MouseButton3,
				Enum.UserInputType.MouseWheel
			)
		end)
		if ok then
			Main.InputLockActionNames[#Main.InputLockActionNames + 1] = pointerName
		end
	end

	Input.SetGameInputLocked = function(locked: boolean): ()
		local focusEnabled = not Settings.Interface or Settings.Interface.FocusGameInput ~= false
		locked = locked and Main.Alive and focusEnabled
		if Main.GameInputLocked == locked then
			return
		end
		Main.GameInputLocked = locked
		if locked then
			bindGameInputLock()
		else
			unbindGameInputLock()
		end
	end

	Input.InitGameInputFocus = function(): ()
		if Main.GameInputFocusInitialized then
			return
		end
		Main.GameInputFocusInitialized = true
		local inputService = service.UserInputService

		Main.TrackSignal(inputService.InputBegan, function(input)
			local kind = input.UserInputType
			if
				kind ~= Enum.UserInputType.MouseButton1
				and kind ~= Enum.UserInputType.MouseButton2
				and kind ~= Enum.UserInputType.Touch
			then
				return
			end
			local pos = input.Position
			if not pos then
				return
			end
			local inside, owner = Main.IsPointInDexUI(pos.X, pos.Y)
			if Apps.TransformTools and (Apps.TransformTools.Dragging or Apps.TransformTools.GuiDragging) then
				return
			end
			if inside and owner then
				Main.SetFocusOwner(owner)
			elseif not inside and Main.ActiveFocusOwner then
				Main.SetFocusOwner(nil)
			end
			Main.SetGameInputLocked(inside)
		end)

		pcall(function()
			Main.TrackSignal(inputService.TextBoxFocused, function(textBox)
				if Main.IsDexGuiObject(textBox) then
					local owner = Main.FocusOwnerForObject(textBox)
					if owner then
						Main.SetFocusOwner(owner)
					end
					Main.SetGameInputLocked(true)
				end
			end)
		end)

		Main.AddCleanup(function()
			Main.GameInputLocked = false
			unbindGameInputLock()
		end)
	end

	return table.freeze(Input)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
