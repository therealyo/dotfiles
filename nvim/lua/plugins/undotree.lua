-- The undo tree bundled with Neovim, see `:help :Undotree`.
return {
	config = function()
		vim.cmd.packadd("nvim.undotree")
		vim.keymap.set("n", "<leader>u", "<cmd>Undotree<CR>", { desc = "[U]ndo tree" })
	end,
}
