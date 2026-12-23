--!strict

local function Read(value: (...any) -> ...any): any
	return getfenv(value)
end

local function CreateModule(): any
	return table.freeze({ Read = Read })
end

return table.freeze({ Main = CreateModule })
