-- Report language server progress as native progress messages.
-- `vim.ui.progress_status()` shows them in the statusline.
vim.api.nvim_create_autocmd("LspProgress", {
	group = vim.api.nvim_create_augroup("progress", { clear = true }),
	callback = function(event)
		local value = event.data.params.value
		vim.api.nvim_echo({ { value.message or "" } }, false, {
			id = ("lsp.%d.%s"):format(event.data.client_id, event.data.params.token),
			kind = "progress",
			source = "vim.lsp",
			title = value.title,
			status = value.kind == "end" and "success" or "running",
			percent = value.percentage,
		})
		vim.cmd.redrawstatus()
	end,
})
