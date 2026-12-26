local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

-- Delete the entry `name` from the Oil listing of `dir` and confirm.
local function oil_delete(child, dir, name)
	child:cmd("Oil " .. dir)
	child:wait("the listing with " .. name, function()
		return child:lua(
			[[
			for i, line in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
				if line:find(..., 1, true) then
					vim.api.nvim_win_set_cursor(0, { i, 0 })
					return true
				end
			end
			return false
		]],
			name
		)
	end)
	child:input("dd")
	child:input(":w<CR>")
	child:wait("the confirmation", function()
		return child:lua("return vim.bo.filetype") == "oil_preview"
	end)
	child:input("y")
	child:wait(name .. " to be deleted", function()
		return vim.uv.fs_stat(dir .. "/" .. name) == nil
	end)
	vim.wait(1000)
end

local function buffers(child)
	return child:lua([[
		local names = {}
		for _, b in ipairs(vim.api.nvim_list_bufs()) do
			local name = vim.api.nvim_buf_get_name(b)
			if name ~= "" and not name:find("://") then table.insert(names, vim.fs.basename(name)) end
		end
		table.sort(names)
		return names
	]])
end

local function quickfix(child, nr)
	return child:lua(
		[[
		return vim.tbl_map(function(item)
			return vim.fs.basename(vim.api.nvim_buf_get_name(item.bufnr))
		end, vim.fn.getqflist({ nr = ..., items = 0 }).items)
	]],
		nr or 0
	)
end

local function set_quickfix(child, files)
	child:lua(
		[[
		local items = vim.tbl_map(function(f) return { filename = f, lnum = 1, text = "x" } end, ...)
		vim.fn.setqflist({}, " ", { title = "probe", items = items })
	]],
		files
	)
end

T["deleting a file removes its buffer and quickfix entries"] = function()
	local child = H.child
	child:write("keep.txt", { "keep" })
	child:write("unopened.txt", { "never opened" })
	child:edit("gone.txt", { "gone" })
	set_quickfix(child, { "gone.txt", "keep.txt" })
	set_quickfix(child, { "keep.txt", "gone.txt", "unopened.txt" })
	child:cmd("edit keep.txt")
	oil_delete(child, child.dir, "gone.txt")
	eq(buffers(child), { "keep.txt", "unopened.txt" })
	eq(quickfix(child), { "keep.txt", "unopened.txt" })
	eq(quickfix(child, 1), { "keep.txt" })
	eq(child:lua("return vim.fn.getqflist({ title = 0 }).title"), "probe")
	oil_delete(child, child.dir, "unopened.txt")
	eq(quickfix(child), { "keep.txt" })
end

T["deleting a directory removes the buffers inside it"] = function()
	local child = H.child
	child:edit("sub/inner.txt", { "inner" })
	child:edit("subway.txt", { "same prefix, not inside" })
	set_quickfix(child, { "sub/inner.txt", "subway.txt" })
	oil_delete(child, child.dir, "sub/")
	eq(buffers(child), { "subway.txt" })
	eq(quickfix(child), { "subway.txt" })
end

T["windows showing a deleted file stay open"] = function()
	local child = H.child
	child:edit("keep.txt", { "keep" })
	child:cmd("vsplit")
	child:edit("gone.txt", { "gone" })
	child:cmd("wincmd p")
	oil_delete(child, child.dir, "gone.txt")
	eq(
		child:lua([[return #vim.tbl_filter(function(w)
			return vim.api.nvim_win_get_config(w).relative == ""
		end, vim.api.nvim_tabpage_list_wins(0))]]),
		2
	)
	eq(buffers(child), { "keep.txt" })
end

T["a deleted file with unsaved changes keeps its buffer"] = function()
	local child = H.child
	child:edit("gone.txt", { "saved" })
	child:lua([[vim.api.nvim_buf_set_lines(0, 0, -1, false, { "unsaved" })]])
	oil_delete(child, child.dir, "gone.txt")
	eq(buffers(child), { "gone.txt" })
	eq(child:cmd("messages"):find("unsaved changes", 1, true) ~= nil, true)
end

T["gopls forgets a deleted file"] = function()
	H.need("gopls", "go")
	local child = H.child
	child:write("go.mod", { "module probe", "", "go 1.22" })
	child:write("main.go", { "package main", "", "func main() { helper() }" })
	child:write("helper.go", { "package main", "", "func helper() { var unused int }" })
	child:cmd("edit helper.go")
	child:cmd("edit main.go")
	local function messages()
		return child:lua([[return table.concat(vim.tbl_map(function(d)
				return vim.fs.basename(vim.api.nvim_buf_get_name(d.bufnr)) .. ": " .. d.message
			end, vim.diagnostic.get()), "\n")]])
	end
	child:wait("the error in helper.go", function()
		return messages():find("helper.go: declared and not used", 1, true) ~= nil
	end, 60000)
	oil_delete(child, child.dir, "helper.go")
	child:cmd("edit main.go")
	child:wait("only the new error in main.go, got:\n" .. messages(), function()
		local all = messages()
		return all:find("main.go: undefined: helper", 1, true) ~= nil and not all:find("helper.go:", 1, true)
	end, 30000)
end

return T
