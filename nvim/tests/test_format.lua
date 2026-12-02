local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

local function save_after_attach(server)
	H.child:wait(server, function()
		return H.child:lua("return #vim.lsp.get_clients({ bufnr = 0, name = ... }) > 0", server)
	end, 60000)
	vim.wait(1500)
	H.child:cmd("write")
end

T["Lua is formatted by stylua on save, keeping marks"] = function()
	H.need("stylua")
	local child = H.child
	child:edit("a.lua", { "local M={}", "function M.add(a,b)", "      return a+b", "end", "return M" })
	child:cursor(5)
	child:cmd("normal! ma")
	save_after_attach("stylua")
	eq(child:lines(), { "local M = {}", "function M.add(a, b)", "\treturn a + b", "end", "return M" })
	eq(child:request("nvim_buf_get_mark", 0, "a")[1], 5)
end

T["Go imports are organized and the file formatted on save"] = function()
	H.need("gopls", "go")
	local child = H.child
	child:write("go.mod", { "module probe", "", "go 1.22" })
	child:edit("main.go", { "package main", 'import ("os"', '"fmt")', 'func main(){fmt.Println("x")}' })
	child:wait_completion("gopls", "func", 3, 0)
	child:cmd("write")
	local text = table.concat(child:lines(), "\n")
	eq(text:find('"os"', 1, true), nil)
	eq(text:find('func main() { fmt.Println("x") }', 1, true) ~= nil, true)
end

T["TypeScript goes through Prettier"] = function()
	H.need("prettierd")
	H.child:edit("a.ts", { "const a = {b:1}" })
	H.child:cmd("write")
	eq(H.child:lines(), { "const a = { b: 1 };" })
end

T["JSON goes through Prettier"] = function()
	H.need("prettierd")
	H.child:edit("a.json", { '{"a":1,"b":[1,2]}' })
	H.child:cmd("write")
	eq(H.child:lines(), { '{ "a": 1, "b": [1, 2] }' })
end

T["<leader>f reports a filetype without a formatter"] = function()
	H.child:edit("a.txt", { "text" })
	H.child:input(" f")
	H.child:wait("the warning", function()
		return H.child:cmd("messages"):find("No formatter for text", 1, true)
	end)
end

return T
