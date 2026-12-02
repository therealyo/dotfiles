-- Review git changes with the bundled DiffTool (`:help :DiffTool`).
--
--   :GitDiff [rev]   compare the working tree with `rev` (default: HEAD)
--
-- The right side links to the real files, so you can edit and save them.

vim.cmd.packadd("nvim.difftool")

local function git(root, ...)
	local result = vim.system({ "git", "-C", root, ... }):wait()
	return result.code == 0 and result.stdout or nil
end

local function write(path, data)
	vim.fn.mkdir(vim.fs.dirname(path), "p")
	local file = assert(io.open(path, "wb"))
	file:write(data)
	file:close()
end

local function open(rev)
	local top = git(vim.uv.cwd(), "rev-parse", "--show-toplevel")
	if not top then
		return vim.notify("Not a git repository", vim.log.levels.WARN)
	end
	local root = vim.trim(top)

	local changed = git(root, "diff", "--name-only", "--no-renames", "-z", rev, "--")
	if not changed then
		return vim.notify("Unknown revision: " .. rev, vim.log.levels.ERROR)
	end
	local untracked = git(root, "ls-files", "--others", "--exclude-standard", "-z") or ""
	local paths = vim.split(changed .. untracked, "\0", { trimempty = true })
	if #paths == 0 then
		return vim.notify("No changes against " .. rev)
	end

	local tmp = vim.fn.tempname()
	local left, right = tmp .. "/" .. rev:gsub("[^%w._-]", "_"), tmp .. "/worktree"
	vim.fn.mkdir(left, "p")
	vim.fn.mkdir(right, "p")
	for _, path in ipairs(paths) do
		local before = git(root, "show", rev .. ":" .. path)
		if before then
			write(left .. "/" .. path, before)
		end
		local real = root .. "/" .. path
		if vim.uv.fs_stat(real) then
			vim.fn.mkdir(vim.fs.dirname(right .. "/" .. path), "p")
			vim.uv.fs_symlink(real, right .. "/" .. path)
		end
	end

	vim.cmd.tabnew()
	vim.t.gitdiff = true
	require("difftool").open(left, right)
end

-- Show the old side in red and the new side in green.
local sides = {
	old = "DiffAdd:GitDiffRemoved,DiffChange:GitDiffRemoved,DiffText:GitDiffRemovedText,"
		.. "DiffTextAdd:GitDiffRemovedText,DiffDelete:GitDiffFiller",
	new = "DiffAdd:GitDiffAdded,DiffChange:GitDiffAdded,DiffText:GitDiffAddedText,"
		.. "DiffTextAdd:GitDiffAddedText,DiffDelete:GitDiffFiller",
}

vim.api.nvim_create_autocmd("OptionSet", {
	group = vim.api.nvim_create_augroup("therealyo_gitdiff", { clear = true }),
	pattern = "diff",
	callback = function()
		vim.schedule(function()
			if not vim.t.gitdiff then
				return
			end
			local side = "old" -- the leftmost diff window
			for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
				if vim.wo[win].diff then
					vim.wo[win].winhighlight = sides[side]
					side = "new"
				end
			end
		end)
	end,
})

-- Paint whole lines in patches, such as fugitive's inline diffs and `:Git diff`.
local patch = { fugitive = true, git = true, diff = true, gitcommit = true }
local line_highlight = { ["+"] = "DiffAdd", ["-"] = "DiffDelete" }
local ns = vim.api.nvim_create_namespace("therealyo_patch_lines")

vim.api.nvim_set_decoration_provider(ns, {
	on_win = function(_, _, buf)
		return patch[vim.bo[buf].filetype] == true
	end,
	on_line = function(_, _, buf, row)
		local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1] or ""
		local group = line_highlight[line:sub(1, 1)]
		-- "+++ file" and "--- file" are headers.
		if group and not line:match("^%+%+%+ ") and not line:match("^%-%-%- ") then
			-- `line_hl_group` is not supported for ephemeral marks.
			vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
				end_row = row + 1,
				end_col = 0,
				hl_group = group,
				hl_eol = true,
				ephemeral = true,
			})
		end
	end,
})

vim.api.nvim_create_user_command("GitDiff", function(opts)
	open(opts.args ~= "" and opts.args or "HEAD")
end, { nargs = "?", desc = "Diff the working tree with a revision" })

local function map(lhs, rhs, desc)
	vim.keymap.set("n", lhs, rhs, { desc = desc })
end

map("<leader>do", "<cmd>GitDiff<CR>", "[D]iff [O]pen")
map("<leader>dc", "<cmd>tabclose<CR>", "[D]iff [C]lose")
map("<leader>df", function()
	local open_list = vim.fn.getqflist({ winid = 0 }).winid ~= 0
	vim.cmd(open_list and "cclose" or "botright copen")
end, "[D]iff toggle [F]ile list")
map("<leader>dp", "<cmd>botright copen<CR>", "[D]iff focus file list")
map("<leader>dh", "<cmd>Gclog -100<CR>", "[D]iff [H]istory")
