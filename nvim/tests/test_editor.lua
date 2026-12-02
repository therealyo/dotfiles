local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

T["starts without errors"] = function()
	vim.wait(1500)
	-- Not v:errmsg: vim-dadbod-ui sets it from a `silent!` command.
	eq(H.child:cmd("messages"):find("Error", 1, true), nil)
end

T["replaced plugins are not loaded"] = function()
	local active = H.child:lua([[
		return vim.iter(vim.pack.get(nil, { info = false }))
			:filter(function(p) return p.active end)
			:map(function(p) return p.spec.name end)
			:totable()
	]])
	for _, name in ipairs({ "nvim-cmp", "LuaSnip", "conform.nvim", "nvim-ufo", "diffview.nvim", "accent.vim" }) do
		eq({ name, vim.tbl_contains(active, name) }, { name, false })
	end
end

T["accent colorscheme is loaded from the config"] = function()
	eq(H.child:lua("return vim.g.colors_name"), "accent")
	eq(H.child:lua([[return vim.api.nvim_get_hl(0, { name = "Normal" }).bg]]), 0x282c34)
	eq(H.child:lua([[return vim.api.nvim_get_hl(0, { name = "String" }).fg]]), 0xe5c07b)
	eq(H.child:lua([[return vim.api.nvim_get_hl(0, { name = "DiffAdd" }).bg]]), 0x34462f)
end

T["multicursor: CTRL-J adds cursors downwards"] = function()
	H.child:edit("a.txt", { "aaa", "bbb", "ccc", "ddd" })
	H.child:input("<C-j>")
	H.child:input("<C-j>")
	H.child:input("IX<Esc>")
	H.child:wait("edits at every cursor", function()
		return vim.deep_equal(H.child:lines(), { "Xaaa", "Xbbb", "Xccc", "ddd" })
	end)
end

T["multicursor: CTRL-N adds the next whole word"] = function()
	H.child:edit("a.txt", { "foo a", "foo b", "foo c", "food" })
	H.child:cursor(1, 1)
	H.child:input("<C-n>")
	H.child:input("<C-n>")
	H.child:input("ciwbar<Esc>")
	H.child:wait("edits at every cursor", function()
		return vim.deep_equal(H.child:lines(), { "bar a", "bar b", "bar c", "food" })
	end)
end

T["jk leaves Insert mode"] = function()
	H.child:input("i")
	H.child:input("jk")
	eq(H.child:mode(), "n")
end

T["folds come from Treesitter"] = function()
	H.child:edit("a.lua", { "local function f()", "  return 1", "end" })
	H.child:wait("folds", function()
		return H.child:lua("return vim.fn.foldlevel(2)") > 0
	end)
	H.child:input("zM")
	H.child:wait("the fold to close", function()
		return H.child:lua("return vim.fn.foldclosed(2)") == 1
	end)
end

T["gcc comments JSX with JSX syntax"] = function()
	H.child:edit("c.tsx", { "const A = () => (", "  <div>", "    <span>hi</span>", "  </div>", ")" })
	vim.wait(500)
	H.child:cursor(3, 4)
	H.child:input("gcc")
	eq(H.child:line(), "    {/* <span>hi</span> */}")
end

T["<leader>u opens the built-in undo tree"] = function()
	H.child:edit("a.txt", { "a" })
	H.child:input(" u")
	H.child:wait("the undo tree", function()
		return H.child:lua([[
			return vim.iter(vim.api.nvim_list_wins()):any(function(w)
				return vim.bo[vim.api.nvim_win_get_buf(w)].filetype == "nvim-undotree"
			end)
		]])
	end)
end

T["CTRL-W h and l move between windows"] = function()
	H.child:cmd("vsplit")
	H.child:cmd("wincmd t")
	H.child:input("<C-w>l")
	eq(H.child:lua("return vim.fn.winnr()"), 2)
	H.child:input("<C-w>h")
	eq(H.child:lua("return vim.fn.winnr()"), 1)
end

T["project root is the closest directory with .git"] = function()
	local child = H.child
	child:write(".git/HEAD", { "" })
	child:write("deep/er/x", { "" })
	child:cmd("cd " .. child:path("deep/er"))
	eq(child:lua([[return require("config.root")()]]), child.dir)
end

T["language server progress reaches the statusline"] = function()
	H.child:lua([[
		vim.api.nvim_exec_autocmds("LspProgress", {
			pattern = "begin",
			data = { client_id = 1, params = { token = 1, value = { kind = "begin", title = "Indexing", percentage = 40 } } },
		})
	]])
	H.child:wait("a progress status", function()
		return H.child:lua("return vim.ui.progress_status() ~= ''")
	end)
end

T["oil shows nvim-web-devicons icons"] = function()
	H.child:write("probe.lua", { "return 1" })
	H.child:cmd("Oil " .. H.child.dir)
	local icon = H.child:lua([[return (require("nvim-web-devicons").get_icon("probe.lua"))]])
	H.child:wait("the devicons Lua icon in the listing", function()
		for _, mark in
			ipairs(H.child:lua([[
			local text = {}
			for _, m in ipairs(vim.api.nvim_buf_get_extmarks(0, -1, 0, -1, { details = true })) do
				for _, chunk in ipairs(m[4].virt_text or {}) do table.insert(text, chunk[1]) end
			end
			vim.list_extend(text, vim.api.nvim_buf_get_lines(0, 0, -1, false))
			return text
		]]))
		do
			if mark:find(icon, 1, true) then
				return true
			end
		end
		return false
	end)
end

return T
