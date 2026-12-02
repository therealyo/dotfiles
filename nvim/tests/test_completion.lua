local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

local function open_lua()
	local child = H.child
	child:write(".luarc.json", { "{}" })
	child:edit("a.lua", { "local M = {}", "", "return M" })
	child:wait_completion("lua_ls", "math", 1, 0)
	child:cursor(2)
	return child
end

T["menu does not open while typing"] = function()
	H.need("lua-language-server")
	local child = open_lua()
	child:input("ivim.api.nvim_buf_se")
	vim.wait(1500)
	eq(child:menu().visible, false)
end

T["menu stays open while typing and deleting"] = function()
	H.need("lua-language-server")
	local child = open_lua()
	child:input("ivim.api.nvim_b")
	child:input("<C-n>")
	child:wait_menu("nvim_buf_set_name")
	child:input("uf_set_li")
	child:wait_menu("nvim_buf_set_lines")
	child:input("<BS><BS>")
	child:wait_menu("nvim_buf_set_name")
end

T["accepting a function inserts only its name"] = function()
	H.need("lua-language-server")
	local child = open_lua()
	child:input("ivim.api.nvim_buf_set_li")
	child:input("<C-n>")
	child:wait_menu("nvim_buf_set_lines")
	child:input("<C-y>")
	child:wait("menu to close", function()
		return not child:menu().visible
	end)
	vim.wait(1000)
	eq(child:line(), "vim.api.nvim_buf_set_lines")
	eq(child:mode(), "i")
	eq(child:lua("return vim.snippet.active()"), false)
	eq(child:lua("return vim.bo.autocomplete"), false)
end

T["CTRL-E and leaving Insert mode end the session"] = function()
	H.need("lua-language-server")
	local child = open_lua()
	child:input("ivim.api.nvim_b")
	child:input("<C-n>")
	child:wait_menu("nvim_buf_set_name")
	child:input("<C-e>")
	eq(child:menu().visible, false)
	eq(child:lua("return vim.bo.autocomplete"), false)
	child:input("<C-n>")
	child:wait_menu("nvim_buf_set_name")
	child:input("<Esc><Esc>")
	eq(child:lua("return vim.bo.autocomplete"), false)
end

T["Go functions complete without arguments"] = function()
	H.need("gopls", "go")
	local child = H.child
	child:write("go.mod", { "module probe", "", "go 1.22" })
	child:edit("main.go", { "package main", "", 'import "strings"', "", "func main() {", "\tstrings.", "}" })
	child:wait_completion("gopls", "Replace", 5, 9)
	child:cursor(6, 8)
	child:input("aRepl")
	child:input("<C-n>")
	child:wait_menu("Replace")
	child:input("<C-y>")
	vim.wait(1500)
	eq(child:line(), "\tstrings.Replace")
end

T["TypeScript functions complete without arguments, also after other files"] = function()
	H.need("typescript-language-server")
	local child = H.child
	child:edit("other.lua", { "return 1" })
	child:cmd("silent! %bwipeout!")
	child:write("tsconfig.json", { "{}" })
	child:edit("a.ts", { "function greet(name: string, times: number) {}", "", "" })
	child:wait_completion("ts_ls", "greet", 1, 0)
	child:cursor(2)
	child:input("igre")
	child:input("<C-n>")
	child:wait_menu("greet")
	child:input("e")
	child:wait_menu("greet")
	child:input("<C-y>")
	vim.wait(2000)
	eq(child:line(), "greet")
end

T["SQL buffers complete through dadbod"] = function()
	H.child:edit("q.sql", { "select 1;" })
	eq(H.child:lua("return vim.bo.omnifunc"), "vim_dadbod_completion#omni")
end

T["command line suggests as you type"] = function()
	H.child:input(":Git")
	H.child:wait("wildmenu", function()
		return H.child:request("nvim_eval", "wildmenumode()") == 1
	end)
end

T["Telescope prompt has no autocompletion"] = function()
	H.child:input(" sf")
	H.child:wait("the prompt", function()
		return H.child:lua("return vim.bo.filetype") == "TelescopePrompt"
	end)
	eq(H.child:lua("return vim.api.nvim_eval([[&l:autocomplete]]) == 1"), false)
end

return T
