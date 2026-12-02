return {
	"lewis6991/gitsigns.nvim",

	config = function()
		require("gitsigns").setup({
			signs = {
				add = { text = " ▎" },
				change = { text = " ▎" },
				delete = { text = "" },
				topdelete = { text = "" },
				changedelete = { text = " ▎" },
				untracked = { text = " ▎" },
			},
			signs_staged = {
				add = { text = " ▎" },
				change = { text = " ▎" },
				delete = { text = "" },
				topdelete = { text = "" },
				changedelete = { text = " ▎" },
			},
			on_attach = function(bufnr)
				local gitsigns = require("gitsigns")
				local map = function(lhs, rhs, desc)
					vim.keymap.set("n", lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
				end

				-- In a diff, ]c and [c keep their built-in meaning.
				local function nav(key, direction)
					return function()
						if vim.wo.diff then
							vim.cmd.normal({ vim.v.count1 .. key, bang = true })
						else
							gitsigns.nav_hunk(direction, { count = vim.v.count1 })
						end
					end
				end

				map("]c", nav("]c", "next"), "Next Hunk")
				map("[c", nav("[c", "prev"), "Previous Hunk")
				-- On an already staged hunk, stage_hunk unstages it.
				map("<leader>hs", gitsigns.stage_hunk, "Stage/Unstage Hunk")
				map("<leader>hu", gitsigns.stage_hunk, "Unstage Hunk (on a staged sign)")
				map("<leader>hr", gitsigns.reset_hunk, "Reset Hunk")
				map("<leader>hS", gitsigns.stage_buffer, "Stage Buffer")
				map("<leader>hR", gitsigns.reset_buffer, "Reset Buffer")
				map("<leader>hp", gitsigns.preview_hunk, "Preview Hunk")
				map("<leader>hb", gitsigns.blame_line, "Blame Line")

				-- Highlight Definitions (remove deprecation warnings)
				vim.api.nvim_set_hl(0, "GitSignsAdd", { link = "Added" })
				vim.api.nvim_set_hl(0, "GitSignsChange", { link = "Changed" })
				vim.api.nvim_set_hl(0, "GitSignsDelete", { link = "Removed" })
			end,
		})
	end,
}
