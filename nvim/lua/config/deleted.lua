-- Clean up after files are deleted in Oil. Their buffers would otherwise stay
-- open, and language servers treat an open buffer as an existing file: its
-- diagnostics remain and other files do not see that it is gone.

-- The real path of a file that may not exist any more.
local function resolve(path)
	path = vim.fs.normalize(path)
	local real = vim.uv.fs_realpath(path)
	local parent = vim.fs.dirname(path)
	if real or parent == path then
		return real or path
	end
	return vim.fs.joinpath(resolve(parent), vim.fs.basename(path))
end

-- Whether a buffer holds a file at, or below, one of the deleted paths.
local function is_deleted(buf, deleted)
	if not vim.api.nvim_buf_is_valid(buf) or vim.bo[buf].buftype ~= "" then
		return false
	end
	local name = vim.api.nvim_buf_get_name(buf)
	if name == "" or name:find("^%a[%w+.-]*://") or vim.uv.fs_stat(name) then
		return false
	end
	name = resolve(name)
	for _, path in ipairs(deleted) do
		if name == path or vim.startswith(name, path .. "/") then
			return true
		end
	end
	return false
end

local function clean_quickfix(deleted)
	for nr = 1, vim.fn.getqflist({ nr = "$" }).nr do
		local list = vim.fn.getqflist({ nr = nr, id = 0, items = 0, idx = 0 })
		local kept, idx = {}, 1
		for i, item in ipairs(list.items) do
			if item.bufnr == 0 or not is_deleted(item.bufnr, deleted) then
				table.insert(kept, item)
				if i <= list.idx then
					idx = #kept
				end
			end
		end
		if #kept < #list.items then
			vim.fn.setqflist({}, "r", { id = list.id, items = kept, idx = idx })
		end
	end
end

local function wipe(buf)
	if vim.bo[buf].modified then
		local name = vim.fn.fnamemodify(vim.api.nvim_buf_get_name(buf), ":.")
		vim.notify(name .. " was deleted but has unsaved changes, keeping its buffer", vim.log.levels.WARN)
		return
	end
	-- Keep the windows: show another file in them first.
	for _, win in ipairs(vim.fn.win_findbuf(buf)) do
		vim.api.nvim_win_call(win, function()
			local other = vim.iter(vim.fn.getbufinfo({ buflisted = 1 })):find(function(info)
				return info.bufnr ~= buf and vim.uv.fs_stat(info.name) ~= nil
			end)
			if other then
				vim.api.nvim_win_set_buf(win, other.bufnr)
			else
				vim.cmd.enew()
			end
		end)
	end
	vim.api.nvim_buf_delete(buf, {})
end

vim.api.nvim_create_autocmd("User", {
	group = vim.api.nvim_create_augroup("therealyo_deleted", { clear = true }),
	pattern = "OilActionsPost",
	callback = function(event)
		local deleted = {}
		for _, action in ipairs(event.data.actions) do
			if action.type == "delete" then
				local scheme, path = require("oil.util").parse_url(action.url)
				if scheme == "oil://" then
					table.insert(deleted, resolve(require("oil.fs").posix_to_os_path(path)))
				end
			end
		end
		if #deleted == 0 then
			return
		end
		-- Before the buffers go: quickfix entries are matched by buffer name.
		clean_quickfix(deleted)
		for _, buf in ipairs(vim.api.nvim_list_bufs()) do
			if is_deleted(buf, deleted) then
				wipe(buf)
			end
		end
	end,
})
