-- Collection of various small independent plugins/modules
return {
	"echasnovski/mini.nvim",

	config = function()
		-- Better Around/Inside textobjects
		--
		-- Examples:
		--  - va)  - [V]isually select [A]round [)]paren
		--  - yinq - [Y]ank [I]nside [N]ext [Q]uote
		--  - ci'  - [C]hange [I]nside [']quote
		require("mini.ai").setup({ n_lines = 500 })

		-- Add/delete/replace surroundings (brackets, quotes, etc.)
		--
		-- - saiw) - [S]urround [A]dd [I]nner [W]ord [)]Paren
		-- - sd'   - [S]urround [D]elete [']quotes
		-- - sr)'  - [S]urround [R]eplace [)] [']
		require("mini.surround").setup()
		-- Icons for the completion menu. setup() creates their highlight groups;
		-- the global is removed so that Oil keeps using nvim-web-devicons.
		require("mini.icons").setup()
		_G.MiniIcons = nil
		local zoom = function()
			require("mini.misc").zoom()
			if vim.api.nvim_win_get_config(0).relative == "" then
				return
			end
			vim.wo.winhighlight = "NormalFloat:Normal"
		end
		vim.keymap.set("n", "<Leader>z", zoom, { desc = "Zoom" })
	end,
}
