-- Native folding: Treesitter by default, the language server when it can.
vim.o.foldmethod = "expr"
vim.o.foldexpr = "v:lua.vim.treesitter.foldexpr()"
vim.o.foldtext = "" -- keep the first line, with highlighting
vim.opt.fillchars:append({ foldinner = " " })

vim.api.nvim_create_autocmd("LspAttach", {
	group = vim.api.nvim_create_augroup("therealyo_folding", { clear = true }),
	callback = function(event)
		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if client and client:supports_method("textDocument/foldingRange") then
			for _, win in ipairs(vim.fn.win_findbuf(event.buf)) do
				vim.wo[win][0].foldexpr = "v:lua.vim.lsp.foldexpr()"
			end
		end
	end,
})
