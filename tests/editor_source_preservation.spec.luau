--!strict

do
	cf.ViewX, cf.ViewY = 0, 0
	cf.SearchVisible = false
	cf.CursorX, cf.CursorY = 0, 0
	cf.AdditionalSelections = {}
	cf.SelectionRange = { { -1, -1 }, { -1, -1 } }
	cf.RichTemplates = { Text = "", Selection = "<font color=\"#FFFFFF\">" }
	cf.ShowIndentGuides = true
	frame.Size = UDim2.fromOffset(260, 130)
	local source = "local answer = 1\n\t\treturn 'a\tb'"
	cf:SetText(source)
	assert(cf:GetText() == source, "rendering preserves the source bytes")
	local row = cf.LineFrames[2]
	assert(row.Label.Text == "        return &apos;a    b&apos;", "source tabs render as four spaces")
	local advance = cf:ColumnWidth()
	assert(cf:GetColumnPixelX(2, 1) == 8 * advance, "geometry expands each tab glyph using its display width")
	assert(cf:GetPixelColumn(4 * advance, 1) == 1, "hit-testing counts a tab as one source byte")
	assert(row.IndentGuides["1"].Visible and row.IndentGuides["2"].Visible, "indent guides count expanded columns")

	local wide = string.rep("\t", 25) .. "p"
	cf:SetText(wide)
	assert(cf.ScrollH.Gui.Visible and cf.MaxTextCols == 101, "tab-heavy lines can scroll to their ends")
	cf:SetText("p")
	assert(not cf.ScrollH.Gui.Visible and cf.MaxTextCols == 1, "replacing the longest line drops the excess scroll range")

	local oldText = "before\n" .. string.rep("line with \ttab\n", 6000) .. "after\nend"
	cf:SetText(oldText)
	cf.SelectionRange = { { 3, 0 }, { 2, 6001 } }
	local expected = "ore\n" .. string.rep("line with \ttab\n", 6000) .. "af"
	assert(cf:GetSelectionText() == expected, "large selections copy both partial endpoints and all middle lines")
	cf.SelectionRange = { cf.SelectionRange[2], cf.SelectionRange[1] }
	assert(cf:GetSelectionText() == expected, "copy normalizes a selection made backwards")
	cf.CursorX, cf.CursorY = 3, 0
	cf:AppendText("1\t2\r3\n\t4")
	assert(cf:GetText() == "bef1\t2\n3\n\t4ter\nend", "replacing many rows preserves the suffix and inserted tabs")
end
print("PASS: source tab geometry, scrolling, exact large selections, and bulk multiline replacement")
