--!strict

local Main, Settings, Create

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Settings = deps.Settings
	Create = deps.createSimple
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Appearance = {}
	Appearance.ChangedProperties = { IconTint = true, RunContext = true, AutoUpdate = true, ShowDevelopmentGui = true }
	function Appearance.Resolve(object: any, className: string)
		if not object then
			return className
		end
		if className == "Script" or className == "LocalScript" then
			local ok, context = pcall(function()
				return object.RunContext
			end)
			if ok and context == Enum.RunContext.Client then
				return "LocalScript"
			end
		end
		local ok, isFolder = pcall(function()
			return object:IsA("Folder")
		end)
		if ok and isFolder then
			local readable, hue, saturation = pcall(function()
				return object.IconTint:ToHSV()
			end)
			if readable and type(saturation) == "number" and saturation > 0 then
				local light = Settings.Theme.IconTheme == "Light"
				local theme = light and "Light" or "Dark"
				local color = Color3.fromHSV(hue, light and 0.636364 or 0.492, light and 0.905882 or 0.980392)
				return className, "native/folder/tint/" .. theme, color
			end
		elseif className == "PackageLink" then
			local readable, auto = pcall(function()
				return object.AutoUpdate
			end)
			if readable and auto == true then
				return className, "native/package/autoupdate"
			end
		end
		return className
	end

	function Appearance.CreateRenderer(explorer: any): any
		local function displayClassIcon(container: GuiObject, className: string, assetKey: string?): ()
			explorer.MiscIcons:DisplayExplorerIcons(container, className)
			local fallback = container:FindFirstChild("IconMap")
			if fallback then
				fallback.ZIndex = container.ZIndex
			end

			local native = container:FindFirstChild("StudioClassIcon")
			if not native then
				native = Create("ImageLabel", {
					Name = "StudioClassIcon",
					Parent = container,
					BackgroundTransparency = 1,
					Position = UDim2.fromScale(0, 0),
					Size = UDim2.fromOffset(16, 16),
					ZIndex = container.ZIndex + 1,
					ScaleType = Enum.ScaleType.Fit,
				})
			end

			local cacheKey = (Settings.Theme.IconTheme or "Dark") .. "/" .. (assetKey or className)
			local data = explorer.NativeClassIconCache[cacheKey]
			if data == nil then
				local asset = if not assetKey and Settings.Theme.IconTheme == "Light" and Main.GetStudioIcon
					then Main.GetStudioIcon("class/Light/" .. className) else nil
				asset = asset or (Main.GetStudioIcon and Main.GetStudioIcon(assetKey or "class/" .. className))
				if not asset and assetKey then
					asset = Main.GetStudioIcon and Main.GetStudioIcon("class/" .. className)
				end
				if not asset and className:match("Service$") then
					asset = Main.GetStudioIcon and Main.GetStudioIcon("class/Service")
				end
				if not asset then
					asset = Main.GetStudioIcon and Main.GetStudioIcon("class/Placeholder")
				end
				if asset then
					data = if type(asset) == "table" then asset
						else { Image = asset, ImageRectOffset = Vector2.new(0, 0), ImageRectSize = Vector2.new(0, 0) }
				else
					local ok, result = pcall(function()
						return game:GetService("StudioService"):GetClassIcon(className)
					end)
					if ok and type(result) == "table" and type(result.Image) == "string" and result.Image ~= "" then
						data = result
					else
						data = false
					end
				end
				explorer.NativeClassIconCache[cacheKey] = data
			end

			if data and data.Image then
				native.Image = data.Image
				native.ImageRectOffset = data.ImageRectOffset or Vector2.new(0, 0)
				native.ImageRectSize = data.ImageRectSize or Vector2.new(0, 0)
				native.Visible = true
				if fallback then
					fallback.Visible = false
				end
			else
				native.Visible = false
				if fallback then
					fallback.Visible = true
				end
			end
		end

		local rowIcons = setmetatable({}, { __mode = "k" })
		local function updateRowIcon(entry: any, className: string, transparency: number, enabled: boolean, object: Instance?): boolean
			local iconClass, assetKey, folderTint = Appearance.Resolve(object, className)
			local tint = not enabled
					and Settings.Theme.TintDisabledIcons
					and (Settings.Theme.DisabledText or Color3.fromRGB(105, 106, 109))
				or folderTint
			local previous = rowIcons[entry]
			if
				previous
				and previous.className == iconClass
				and previous.assetKey == assetKey
				and previous.theme == Settings.Theme.IconTheme
				and previous.transparency == transparency
				and previous.tint == tint
			then
				return false
			end
			if not previous or previous.className ~= iconClass or previous.assetKey ~= assetKey or previous.theme ~= Settings.Theme.IconTheme then
				explorer.DisplayClassIcon(entry.Indent.Icon, iconClass, assetKey)
			end
			local originals = previous and previous.originals or setmetatable({}, { __mode = "k" })
			for _, icon in entry.Indent.Icon:GetDescendants() do
				if icon:IsA("ImageLabel") then
					if originals[icon] == nil then
						originals[icon] = icon.ImageColor3 or Color3.new(1, 1, 1)
					end
					icon.ImageTransparency = transparency
					icon.ImageColor3 = tint or originals[icon]
				end
			end
			rowIcons[entry] = {
				theme = Settings.Theme.IconTheme,
				className = iconClass,
				assetKey = assetKey,
				transparency = transparency,
				tint = tint,
				originals = originals,
			}
			return true
		end

		return table.freeze({
			DisplayClassIcon = displayClassIcon,
			UpdateRowIcon = updateRowIcon,
		})
	end

	return table.freeze(Appearance)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
