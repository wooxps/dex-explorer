--!strict

------------------------------ Module ------------------------------

local function CreateModule(): any
	local Lib = {}
	function Lib.NumberEnd(text: string, start: number): number
		local prefix = text:sub(start, start + 1):lower()
		if prefix == "0x" or prefix == "0b" then
			local digits = if prefix == "0x" then "^%x[%x_]*" else "^[01][01_]*"
			local _, last = text:find(digits, start + 2)
			return last or start
		end
		local _, last = text:find("^%d[%d_]*", start)
		last = last or start - 1
		if text:sub(last + 1, last + 1) == "." and text:sub(last + 2, last + 2) ~= "." then
			last += 1
			local _, fraction = text:find("^%d[%d_]*", last + 1)
			last = fraction or last
		end
		local _, exponent = text:find("^[eE][+-]?%d[%d_]*", last + 1)
		return exponent or last
	end

	function Lib.LexLine(text: string, hasNext: boolean, _stack: string?, _closer: string?): (any, string?, string?)
		local stack, closer = _stack or "", _closer
		local spans
		local function mark(start: number, kind: number, last: number): ()
			if last < start then return end
			spans = spans or {}
			spans[start] = {kind, last}
		end
		local i = 1
		while i <= #text do
			local mode = stack:sub(-1)
			if mode == "L" or mode == "C" then
				local _, last = text:find(closer, i, true)
				mark(i, if mode == "L" then 3 else 4, last or #text)
				if not last then break end
				stack, closer, i = stack:sub(1,-2), nil, last + 1
			elseif mode == "T" or mode == "'" or mode == '"' then
				local start = i
				local delimiter = if mode == "T" then "`" else mode
				local escapedNewline = false
				while i <= #text do
					local c = text:sub(i,i)
					if c == "\\" then
						escapedNewline = i == #text
						i += 2
					elseif c == delimiter then
						stack = stack:sub(1,-2)
						i += 1
						break
					elseif mode == "T" and c == "{" then
						break
					else
						i += 1
					end
				end
				mark(start, if mode == "T" then 18 elseif mode == "'" then 2 else 1, math.min(i-1,#text))
				if mode == "T" and stack:sub(-1) == "T" and text:sub(i,i) == "{" then
					mark(i,5,i)
					stack ..= "{"
					i += 1
				elseif mode ~= "T" and stack:sub(-1) == mode and not escapedNewline then
					stack = stack:sub(1,-2)
				end
			else
				local pos = text:find(if stack == "" then "[\"'`%[%-]" else "[\"'`%[%-%{%}]", i)
				if not pos then break end
				i = pos
				local ch = text:sub(i,i)
				local comment = text:sub(i,i+1) == "--"
				local opening = if comment then i+2 else i
				local _, last, equals = text:find("^%[(=*)%[", opening)
				if last then
					stack ..= if comment then "C" else "L"
					closer = "]"..equals.."]"
					mark(i, if comment then 4 else 3, last)
					i = last + 1
				elseif comment then
					mark(i,4,#text)
					break
				elseif ch == "'" or ch == '"' or ch == "`" then
					stack ..= if ch == "`" then "T" else ch
					mark(i, if ch == "`" then 18 elseif ch == "'" then 2 else 1, i)
					i += 1
					if i > #text and ch ~= "`" then stack = stack:sub(1,-2) end
				else
					if ch == "{" then stack ..= "{"
					elseif ch == "}" then stack = stack:sub(1,-2) mark(i,5,i) end
					i += 1
				end
			end
		end
		return spans, if hasNext and stack ~= "" then stack else nil, if hasNext then closer else nil
	end

	return table.freeze(Lib)
end

return table.freeze({ Main = CreateModule })
