vim.g.mapleader = " "
vim.g.maplocalleader = ","
vim.keymap.set("i", "jk", "<Esc>")
vim.keymap.set("", "<Space>", "<Nop>", { silent = true, noremap = true })
vim.keymap.set("n", "<Esc>", "<cmd>nohlsearch<CR>")

-- Move lines up and down in visual mode
vim.keymap.set("v", "J", ":m '>+1<CR>gv=gv")
vim.keymap.set("v", "K", ":m '<-2<CR>gv=gv")

-- Multiple cursors, see `:help multicursor`
vim.keymap.set("n", "<C-j>", "1Qj", { desc = "Add cursor, move down" })
vim.keymap.set("n", "<C-k>", "1Qk", { desc = "Add cursor, move up" })
vim.keymap.set(
	"n",
	"<C-n>",
	[[:let @/='\<'.expand('<cword>').'\>'<Bar>call search(@/,'bc',line('.'))<CR>1Qn]],
	{ silent = true, desc = "Add cursor, go to next match of word" }
)

-- Keep screen centered on cursor on moves
vim.keymap.set("n", "J", "mzJ`z")
vim.keymap.set("n", "n", "nzzzv")
vim.keymap.set("n", "N", "Nzzzv")

vim.keymap.set("n", "<leader>zig", "<cmd>LspRestart<cr>")

-- greatest remap ever(don't clear yank buffer on paste)
vim.keymap.set("x", "<leader>p", [["_dP]])

-- next greatest remap ever : asbjornHaland (copy to system clipboard)
vim.keymap.set({ "n", "v" }, "<leader>y", [["+y]])
vim.keymap.set("n", "<leader>Y", [["+Y]])

-- Copy absolute path of current buffer (in oil: the entry under the cursor)
vim.keymap.set("n", "<leader>cp", function()
	local path
	if vim.bo.filetype == "oil" then
		local oil = require("oil")
		local entry, dir = oil.get_cursor_entry(), oil.get_current_dir()
		path = entry and dir and (dir .. entry.name) or dir
	else
		path = vim.fn.expand("%:p")
	end
	if not path or path == "" then
		return vim.notify("No path to copy", vim.log.levels.WARN)
	end
	vim.fn.setreg("+", path)
	vim.notify("Copied: " .. path)
end, { desc = "[C]opy absolute [P]ath" })

vim.keymap.set({ "n", "v" }, "<leader>d", [["_d]])

-- NOTE: this are in trouble.nvim
-- vim.keymap.set("n", "<A-k>", "<cmd>cnext<CR>zz")
-- vim.keymap.set("n", "<A-j>", "<cmd>cprev<CR>zz")
-- vim.keymap.set("n", "<leader>k", "<cmd>lnext<CR>zz")
-- vim.keymap.set("n", "<leader>j", "<cmd>lprev<CR>zz")

-- Find and replace
vim.keymap.set("n", "<leader>F", [[:%s/\<<C-r><C-w>\>/<C-r><C-w>/gI<Left><Left><Left>]])
vim.keymap.set("n", "<leader>X", "<cmd>!chmod +x %<CR>", { silent = true })

vim.keymap.set("n", "<leader>ee", "oif err != nil {<CR>}<Esc>Oreturn err<Esc>")

vim.keymap.set("n", "<leader><leader>", function()
	vim.cmd("so")
end)

vim.keymap.set("n", "<leader>w", "<cmd>w<cr><esc>", { desc = "Save file" })

-- BufferLine
vim.keymap.set("n", "<S-b>", "<cmd> enew <CR>") --"烙 new buffer"
vim.keymap.set("n", "<leader>B", "<cmd> bp|sp|bn|bd! <CR>")
for i = 1, 9 do
	-- vim.keymap.set("n", "<A-" .. i .. ">", function() require("bufferline").go_to_buffer(i) end)
	vim.keymap.set("n", "<A-" .. i .. ">", "<cmd>" .. i .. "tabn<CR>")
end

vim.keymap.set("t", "<Esc>", [[<C-\><C-n>]])

-- vim.keymap.set("n", "<leader>z", "<cmd>:tabnew %<CR>", { desc = "Create new tab from current" })
--
function toggle_term()
	vim.api.nvim_command(":13 split")
	for i, buffer in ipairs(vim.api.nvim_list_bufs()) do
		local buffer_name = vim.api.nvim_buf_get_name(buffer)
		if string.sub(buffer_name, 1, 7) == "term://" then
			vim.api.nvim_win_set_buf(0, buffer)
			return
		end
	end
	vim.api.nvim_command(":terminal")
end

vim.keymap.set("n", "<leader>t", toggle_term, { desc = "Open terminal" })

-- remove s bind in visual mode for mini.surround to work
-- vim.api.nvim_del_keymap("x", "s")
