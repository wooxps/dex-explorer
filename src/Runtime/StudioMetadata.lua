--!strict

local Main, Lib, service, Game, RootScript

------------------------------ Initialization ------------------------------

local function InitDeps(deps: any): ()
	Main = deps.Main
	Lib = deps.Lib
	service = deps.service
	Game = deps.Game
	RootScript = deps.RootScript
end

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Metadata = {}
	Metadata.FetchAPI = function(
		_onSlow: (() -> ())?,
		_onVerySlow: (() -> ())?,
		_onTimeout: (() -> ())?,
		_onProgress: ((string) -> ())?
	): any
		local onProgress = _onProgress
		local downloaded = false
		local api, rawAPI
		local function decode(candidate)
			if type(candidate) ~= "string" or candidate == "" then
				return nil
			end
			local ok, value = pcall(service.HttpService.JSONDecode, service.HttpService, candidate)
			if
				not ok
				or type(value) ~= "table"
				or type(value.Classes) ~= "table"
				or type(value.Enums) ~= "table"
				or #value.Classes == 0
			then
				return nil
			end
			return value
		end
		if Main.Elevated then
			if Main.LocalDepsUpToDate() then
				if onProgress then
					onProgress("Reading dex-explorer/rbx_api.dat")
				end
				local localAPI = Lib.ReadFile("dex-explorer/rbx_api.dat")
				api = decode(localAPI)
				if api then
					rawAPI = localAPI
				else
					Main.DepsVersionData[1] = ""
				end
			end
			if _onSlow or _onVerySlow or _onTimeout then
				task.spawn(function()
					task.wait(10)
					if not downloaded and _onSlow then
						_onSlow()
					end

					task.wait(20)
					if not downloaded and _onVerySlow then
						_onVerySlow()
					end

					task.wait(30)
					if not downloaded and _onTimeout then
						_onTimeout()
					end
				end)
			end
			if not api then
				local endpoints = {
					"https://setup.rbxcdn.com/" .. Main.RobloxVersion .. "-API-Dump.json",
					"https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json",
				}
				for _, endpoint in ipairs(endpoints) do
					if onProgress then
						onProgress("Downloading " .. endpoint:match("([^/]+)$"))
					end
					local ok, response = pcall(Game.HttpGet, Game, endpoint, true)
					api = ok and decode(response) or nil
					if api then
						rawAPI = response
						break
					end
				end
			end
		else
			if RootScript:FindFirstChild("API") then
				rawAPI = require(RootScript.API)
			else
				error("NO API EXISTS")
			end
		end
		downloaded = true

		api = api or decode(rawAPI)
		if not api then
			error("Roblox API metadata was unavailable or invalid; please try loading Dex again")
		end
		Main.RawAPI = rawAPI
		if onProgress then
			onProgress("Reading API-Dump.json")
		end

		local classes, enums = {}, {}
		local categoryOrderMap = {
			Appearance = 1,
			Data = 2,
			Transform = 3,
			Pivot = 4,
			Behavior = 5,
			Collision = 6,
			Part = 7,
			Default = 8,
			Tags = 9,
			Attributes = 10,
		}

		for _, class in api.Classes do
			local newClass = {}
			newClass.Name = class.Name
			newClass.Superclass = class.Superclass
			newClass.Properties = {}
			newClass.Functions = {}
			newClass.Events = {}
			newClass.Callbacks = {}
			newClass.Tags = {}

			if class.Tags then
				for c, tag in class.Tags do
					newClass.Tags[tag] = true
				end
			end
			for __, member in class.Members do
				local newMember = {}
				newMember.Name = member.Name
				newMember.Class = class.Name
				newMember.Security = member.Security
				newMember.Tags = {}
				if member.Tags then
					for c, tag in member.Tags do
						newMember.Tags[tag] = true
					end
				end

				local mType = member.MemberType
				if mType == "Property" then
					local propCategory = member.Category or "Other"
					propCategory = propCategory:match("^%s*(.-)%s*$")
					categoryOrderMap[propCategory] = categoryOrderMap[propCategory] or categoryOrderMap.Default
					newMember.ValueType = member.ValueType
					newMember.Category = propCategory
					newMember.Serialization = member.Serialization
					table.insert(newClass.Properties, newMember)
				elseif mType == "Function" then
					newMember.Parameters = {}
					newMember.ReturnType = member.ReturnType.Name
					for c, param in member.Parameters do
						table.insert(newMember.Parameters, { Name = param.Name, Type = param.Type.Name })
					end
					table.insert(newClass.Functions, newMember)
				elseif mType == "Event" then
					newMember.Parameters = {}
					for c, param in member.Parameters do
						table.insert(newMember.Parameters, { Name = param.Name, Type = param.Type.Name })
					end
					table.insert(newClass.Events, newMember)
				end
			end

			classes[class.Name] = newClass
		end

		for _, class in classes do
			class.Superclass = classes[class.Superclass]
		end

		for _, enum in api.Enums do
			local newEnum = {}
			newEnum.Name = enum.Name
			newEnum.Items = {}
			newEnum.Tags = {}

			if enum.Tags then
				for c, tag in enum.Tags do
					newEnum.Tags[tag] = true
				end
			end
			for __, item in enum.Items do
				local newItem = {}
				newItem.Name = item.Name
				newItem.Value = item.Value
				table.insert(newEnum.Items, newItem)
			end

			enums[enum.Name] = newEnum
		end

		local function getMember(class, member)
			if not classes[class] or not classes[class][member] then
				return
			end
			local result = {}

			local currentClass = classes[class]
			while currentClass do
				for _, entry in pairs(currentClass[member]) do
					result[#result + 1] = entry
				end
				currentClass = currentClass.Superclass
			end

			table.sort(result, function(a, b)
				return a.Name < b.Name
			end)
			return result
		end

		return {
			Classes = classes,
			Enums = enums,
			CategoryOrder = categoryOrderMap,
			GetMember = getMember,
		}
	end

	local function DecodeRMD(rawXML: string): any
		assert(type(rawXML) == "string" and #rawXML > 0, "Empty reflection metadata")
		local shared = type(getgenv) == "function" and getgenv() or nil
		local function copy(value)
			if type(value) ~= "table" then
				return value
			end
			local result = {}
			for key, item in value do
				result[key] = copy(item)
			end
			return result
		end
		local cached = shared and shared.DexReflectionMetadataCache
		if
			type(cached) == "table"
			and cached.Schema == 1
			and cached.Raw == rawXML
			and cached.Version == Main.RobloxVersion
			and type(cached.Data) == "table"
		then
			return copy(cached.Data)
		end
		local parsed = Lib.ParseXML(rawXML)
		local classList = parsed.children[1].children[1].children
		local enumList = parsed.children[1].children[2].children
		local propertyOrders = {}

		local classes, enums = {}, {}
		for _, class in classList do
			local className = ""
			for _, child in class.children do
				if child.tag == "Properties" then
					local data = { Properties = {}, Functions = {} }
					local props = child.children
					for _, prop in props do
						local name = prop.attrs.name
						name = name:sub(1, 1):upper() .. name:sub(2)
						data[name] = prop.children[1].text
					end
					className = data.Name
					classes[className] = data
				elseif child.attrs.class == "ReflectionMetadataProperties" then
					local members = child.children
					for _, member in members do
						if member.attrs.class == "ReflectionMetadataMember" then
							local data = {}
							if member.children[1].tag == "Properties" then
								local props = member.children[1].children
								for _, prop in props do
									if prop.attrs then
										local name = prop.attrs.name
										name = name:sub(1, 1):upper() .. name:sub(2)
										data[name] = prop.children[1].text
									end
								end
								if data.PropertyOrder then
									local orders = propertyOrders[className]
									if not orders then
										orders = {}
										propertyOrders[className] = orders
									end
									orders[data.Name] = tonumber(data.PropertyOrder)
								end
								classes[className].Properties[data.Name] = data
							end
						end
					end
				elseif child.attrs.class == "ReflectionMetadataFunctions" then
					local members = child.children
					for _, member in members do
						if member.attrs.class == "ReflectionMetadataMember" then
							local data = {}
							if member.children[1].tag == "Properties" then
								local props = member.children[1].children
								for _, prop in props do
									if prop.attrs then
										local name = prop.attrs.name
										name = name:sub(1, 1):upper() .. name:sub(2)
										data[name] = prop.children[1].text
									end
								end
								classes[className].Functions[data.Name] = data
							end
						end
					end
				end
			end
		end

		for _, enum in enumList do
			local enumName = ""
			for _, child in enum.children do
				if child.tag == "Properties" then
					local data = { Items = {} }
					local props = child.children
					for _, prop in props do
						local name = prop.attrs.name
						name = name:sub(1, 1):upper() .. name:sub(2)
						data[name] = prop.children[1].text
					end
					enumName = data.Name
					enums[enumName] = data
				elseif child.attrs.class == "ReflectionMetadataEnumItem" then
					local data = {}
					if child.children[1].tag == "Properties" then
						local props = child.children[1].children
						for _, prop in props do
							local name = prop.attrs.name
							name = name:sub(1, 1):upper() .. name:sub(2)
							data[name] = prop.children[1].text
						end
						enums[enumName].Items[data.Name] = data
					end
				end
			end
		end

		assert(next(classes), "Missing reflection classes")
		local result = { Classes = classes, Enums = enums, PropertyOrders = propertyOrders }
		if shared then
			shared.DexReflectionMetadataCache =
				{ Schema = 1, Version = Main.RobloxVersion, Raw = rawXML, Data = copy(result) }
		end
		return result
	end

	Metadata.FetchRMD = function(onProgress: ((string) -> ())?): any
		local function read(rawXML: string): any
			if onProgress then onProgress("Reading ReflectionMetadata.xml") end
			local ok, result = pcall(DecodeRMD, rawXML)
			if ok then
				Main.RawRMD = rawXML
				return result
			end
			return nil
		end
		local rawXML
		if Main.Elevated then
			if Main.LocalDepsUpToDate() then
				if onProgress then onProgress("Reading dex-explorer/rbx_rmd.dat") end
				local cached = Lib.ReadFile("dex-explorer/rbx_rmd.dat")
				local result = cached and read(cached)
				if result then return result end
				Main.DepsVersionData[1] = ""
			end
			if onProgress then onProgress("Downloading ReflectionMetadata.xml") end
			rawXML = Game:HttpGet(
				"https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/ReflectionMetadata.xml"
			)
		else
			assert(RootScript:FindFirstChild("RMD"), "Missing embedded ReflectionMetadata.xml")
			rawXML = require(RootScript.RMD)
		end
		return assert(read(rawXML), "ReflectionMetadata.xml was unavailable or invalid")
	end

	return table.freeze(Metadata)
end

return table.freeze({ InitDeps = InitDeps, Main = CreateModule })
