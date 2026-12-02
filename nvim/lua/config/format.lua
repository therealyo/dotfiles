-- Formatting. Language servers do the work, except for the filetypes below,
-- which are piped through a command line formatter.

local function prettier(path)
	if vim.fn.executable("prettierd") == 1 then
		return { "prettierd", path }
	end
	-- Prefer the project's own prettier.
	local root = vim.fs.root(path, "node_modules/.bin/prettier")
	local bin = root and vim.fs.joinpath(root, "node_modules/.bin/prettier") or "prettier"
	if vim.fn.executable(bin) == 1 then
		return { bin, "--stdin-filepath", path }
	end
end

local function json(path, buf)
	local cmd = prettier(path)
	if cmd or vim.fn.executable("jq") == 0 then
		return cmd
	end
	-- Follow the buffer's indent, so .editorconfig decides the width.
	if not vim.bo[buf].expandtab then
		return { "jq", "--tab", "." }
	end
	return { "jq", "--indent", tostring(math.min(vim.fn.shiftwidth(), 7)), "." }
end

local external = {
	html = prettier,
	javascript = prettier,
	javascriptreact = prettier,
	typescript = prettier,
	typescriptreact = prettier,
	json = json,
	sh = function(path)
		if vim.fn.executable("shfmt") == 1 then
			return { "shfmt", "--filename", path }
		end
	end,
}

-- Filetypes where only the named server may format.
local only_server = { lua = "stylua" }

-- Replace only the changed lines, so marks, folds and cursors stay put.
local function apply(buf, output)
	local old = vim.api.nvim_buf_get_lines(buf, 0, -1, false)
	local new = vim.split((output:gsub("\r\n", "\n"):gsub("\n$", "")), "\n", { plain = true })
	local hunks = vim.text.diff(table.concat(old, "\n") .. "\n", table.concat(new, "\n") .. "\n", {
		result_type = "indices",
	})
	for i = #hunks, 1, -1 do
		local old_start, old_count, new_start, new_count = unpack(hunks[i])
		local first = old_count == 0 and old_start or old_start - 1
		local lines = vim.list_slice(new, new_start, new_start + new_count - 1)
		vim.api.nvim_buf_set_lines(buf, first, first + old_count, false, lines)
	end
end

---@param opts { buf: integer, on_save?: boolean }
local function format(opts)
	local buf = opts.buf
	local ft = vim.bo[buf].filetype
	local path = vim.api.nvim_buf_get_name(buf)
	local cmd = external[ft] and external[ft](path, buf)

	if cmd then
		local input = table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") .. "\n"
		local cwd = vim.fn.isdirectory(vim.fs.dirname(path)) == 1 and vim.fs.dirname(path) or nil
		local result = vim.system(cmd, { stdin = input, cwd = cwd, text = true }):wait(2000)
		if result.code == 0 and result.stdout ~= "" then
			apply(buf, result.stdout)
		elseif not opts.on_save then
			vim.notify(("%s failed: %s"):format(cmd[1], result.stderr), vim.log.levels.WARN)
		end
		return
	end

	-- C and C++ have no agreed style, so don't reformat them on save.
	if opts.on_save and (ft == "c" or ft == "cpp") then
		return
	end

	local function filter(client)
		return not only_server[ft] or client.name == only_server[ft]
	end
	local clients = vim.tbl_filter(filter, vim.lsp.get_clients({ bufnr = buf, method = "textDocument/formatting" }))
	if #clients > 0 then
		vim.lsp.buf.format({ bufnr = buf, filter = filter, timeout_ms = 2000 })
	elseif not opts.on_save then
		vim.notify("No formatter for " .. ft, vim.log.levels.WARN)
	end
end

vim.api.nvim_create_autocmd("BufWritePre", {
	group = vim.api.nvim_create_augroup("therealyo_format", { clear = true }),
	callback = function(event)
		if vim.bo[event.buf].buftype == "" then
			format({ buf = event.buf, on_save = true })
		end
	end,
})

vim.keymap.set({ "n", "x" }, "<leader>f", function()
	format({ buf = vim.api.nvim_get_current_buf() })
end, { desc = "[F]ormat buffer" })
