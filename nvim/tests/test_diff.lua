local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

local function repository()
	local child = H.child
	child:git("init", "-q")
	child:write("f.txt", { "one", "two", "three" })
	child:write("gone.txt", { "gone" })
	child:git("add", "-A")
	child:git("commit", "-qm", "initial")
	child:write("f.txt", { "one", "2", "three" })
	child:write("new.txt", { "new" })
	vim.fn.delete(child:path("gone.txt"))
	child:edit("f.txt")
	return child
end

local function diff_windows(child)
	return child:lua([[
		return vim.iter(vim.api.nvim_tabpage_list_wins(0))
			:filter(function(w) return vim.wo[w].diff end)
			:map(function(w) return vim.wo[w].winhighlight end)
			:totable()
	]])
end

T["lists modified, deleted and untracked files"] = function()
	local child = repository()
	child:input(" do")
	child:wait("two diff windows", function()
		return #diff_windows(child) == 2
	end)
	local entries = child:lua([[
		return vim.tbl_map(function(i) return i.text .. " " .. i.user_data.rel end, vim.fn.getqflist())
	]])
	eq(entries, { "M f.txt", "D gone.txt", "A new.txt" })
	-- The new side is the real file, so edits can be saved.
	eq(child:request("nvim_buf_get_name", 0), child:path("f.txt"))
end

T["colours the old side red and the new side green"] = function()
	local child = repository()
	child:input(" do")
	local windows = child:wait("highlights", function()
		local found = diff_windows(child)
		return #found == 2 and found[2] ~= "" and found
	end)
	eq(windows[1]:find("DiffAdd:GitDiffRemoved", 1, true) ~= nil, true)
	eq(windows[2]:find("DiffAdd:GitDiffAdded", 1, true) ~= nil, true)
end

T["<leader>dc closes the diff tab"] = function()
	local child = repository()
	child:input(" do")
	child:wait("diff tab", function()
		return #diff_windows(child) == 2
	end)
	child:input(" dc")
	eq(child:lua("return #vim.api.nvim_list_tabpages()"), 1)
end

T["reports a clean tree, a bad revision and a missing repository"] = function()
	local child = H.child
	local function says(command, expected)
		local ok, output = pcall(child.cmd, child, command)
		eq({ expected, tostring(output):find(expected, 1, true) ~= nil }, { expected, true })
		return ok
	end
	says("GitDiff", "Not a git repository")
	child:git("init", "-q")
	child:write("f.txt", { "one" })
	child:git("add", "-A")
	child:git("commit", "-qm", "initial")
	says("GitDiff", "No changes against HEAD")
	says("GitDiff nonsense", "Unknown revision: nonsense")
end

T["fugitive diffs have full-width line colours"] = function()
	local child = repository()
	child:request("nvim_ui_attach", 100, 30, { rgb = true })
	child:cmd("Git")
	child:cmd([[call search("f\\.txt")]])
	child:input("=")
	local colours = child:wait("an inline diff", function()
		return child:lua([[
			vim.cmd("redraw!")
			local info = vim.fn.getwininfo(vim.api.nvim_get_current_win())[1]
			local found = {}
			for i, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
				if line == "-two" or line == "+2" then
					local row = vim.fn.screenpos(0, i, 1).row
					local cell = vim.api.nvim__inspect_cell(1, row - 1, info.wincol + info.width - 3)
					found[line] = cell[2] and cell[2].background
				end
			end
			return found["-two"] and found["+2"] and { found["-two"], found["+2"] }
		]])
	end)
	eq(colours, { 0x4d2f35, 0x34462f })
end

return T
