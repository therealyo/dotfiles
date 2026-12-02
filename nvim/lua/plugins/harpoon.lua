local find_project_root = require("config.root")

return {
	{ src = "ThePrimeagen/harpoon", version = "harpoon2" },
	"nvim-lua/plenary.nvim",

	config = function()
		local harpoon = require("harpoon")

		harpoon:setup({
			cwd = {
				get_root_dir = find_project_root,
			},
		})
		vim.keymap.set("n", "<leader>a", function()
			harpoon:list():add()
		end, { desc = "[A]ncore" })

		vim.keymap.set("n", "<leader>sa", function()
			harpoon.ui:toggle_quick_menu(harpoon:list())
		end, { desc = "[S]earch [a]ncore" })

		for i = 1, 9 do
			vim.keymap.set("n", "<leader>" .. i, function()
				harpoon:list():select(i)
			end, { desc = "Go to Harpoon mark " .. i })
		end
	end,
}
