-- A child Nvim running the real config, driven over RPC with typed input.
local H = {}

local Child = {}
Child.__index = Child

function H.new()
	local dir = vim.fn.tempname()
	vim.fn.mkdir(dir, "p")
	dir = assert(vim.uv.fs_realpath(dir))
	local job = vim.fn.jobstart({ vim.v.progpath, "--embed", "--headless", "-i", "NONE" }, { rpc = true, cwd = dir })
	local child = setmetatable({ job = job, dir = dir }, Child)
	child:wait("startup", function()
		return child:request("nvim_eval", "v:vim_did_enter") == 1
	end)
	child:lua("vim.o.undofile = false")
	return child
end

function Child:request(method, ...)
	return vim.rpcrequest(self.job, method, ...)
end

function Child:lua(code, ...)
	return self:request("nvim_exec_lua", code, { ... })
end

function Child:cmd(command)
	return self:request("nvim_exec2", command, { output = true }).output
end

function Child:input(keys)
	self:request("nvim_input", keys)
	vim.wait(100)
	self:request("nvim_eval", "1")
end

-- Polls until `check` returns a truthy value, and returns it.
function Child:wait(what, check, timeout)
	local result
	local ok = vim.wait(timeout or 10000, function()
		result = check()
		return result and result ~= vim.NIL
	end, 100)
	if not ok then
		error(("timed out waiting for %s"):format(what), 2)
	end
	return result
end

function Child:path(name)
	return self.dir .. "/" .. name
end

function Child:write(name, lines)
	vim.fn.mkdir(vim.fs.dirname(self:path(name)), "p")
	vim.fn.writefile(lines, self:path(name))
end

function Child:edit(name, lines)
	if lines then
		self:write(name, lines)
	end
	self:cmd("edit! " .. vim.fn.fnameescape(self:path(name)))
end

function Child:lines()
	return self:request("nvim_buf_get_lines", 0, 0, -1, false)
end

function Child:line()
	return self:request("nvim_get_current_line")
end

function Child:mode()
	return self:request("nvim_get_mode").mode
end

function Child:cursor(row, col)
	self:request("nvim_win_set_cursor", 0, { row, col or 0 })
end

function Child:git(...)
	local args = { "git", "-C", self.dir, "-c", "user.name=test", "-c", "user.email=test@example.invalid", ... }
	local result = vim.system(args):wait()
	assert(result.code == 0, result.stderr)
end

-- Waits until `server` is attached and offers `label` at the position.
function Child:wait_completion(server, label, row, col)
	self:wait(server .. " completion of " .. label, function()
		return self:lua(
			[[
			local server, label, row, col = ...
			local client = vim.lsp.get_clients({ bufnr = 0, name = server })[1]
			if not client then return false end
			local params = {
				textDocument = vim.lsp.util.make_text_document_params(0),
				position = { line = row, character = col },
			}
			local response = client:request_sync("textDocument/completion", params, 2000, 0)
			local result = response and response.result
			for _, item in ipairs(result and (result.items or result) or {}) do
				if item.label:find(label, 1, true) then return true end
			end
			return false
		]],
			server,
			label,
			row,
			col
		)
	end, 60000)
end

function Child:menu()
	return self:lua([[
		local info = vim.fn.complete_info({ "items", "pum_visible" })
		local words = vim.tbl_map(function(item) return item.word end, info.items)
		return { visible = info.pum_visible == 1, words = words }
	]])
end

function Child:wait_menu(word)
	return self:wait("menu with " .. word, function()
		local menu = self:menu()
		return menu.visible and vim.tbl_contains(menu.words, word)
	end, 20000)
end

function Child:stop()
	vim.fn.jobstop(self.job)
	vim.fn.delete(self.dir, "rf")
end

-- A test set with a fresh child per case, available as `H.child`.
function H.set()
	return MiniTest.new_set({
		hooks = {
			pre_case = function()
				H.child = H.new()
			end,
			post_case = function()
				H.child:stop()
			end,
		},
	})
end

function H.need(...)
	local mason = vim.fn.stdpath("data") .. "/mason/bin/"
	for _, tool in ipairs({ ... }) do
		if vim.fn.executable(tool) == 0 and vim.fn.executable(mason .. tool) == 0 then
			MiniTest.skip(tool .. " is not installed")
		end
	end
end

return H
