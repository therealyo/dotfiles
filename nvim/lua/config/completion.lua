-- Native completion. See `:help ins-completion`, `:help lsp-completion` and
-- `:help cmdline-autocompletion`.
--
-- The menu opens as you type, with nothing selected: CTRL-N and CTRL-P select,
-- CTRL-Y accepts and CTRL-E closes.

-- Words from this and other buffers. Buffers with a language server use that
-- instead, see LspAttach below.
vim.o.autocomplete = true
vim.o.complete = "o,.^5,w^5,b^5"
vim.o.completeopt = "menu,menuone,noselect,popup,fuzzy"
vim.o.pumheight = 12
vim.o.pumwidth = 30
vim.o.pummaxwidth = 70

-- Accept the selected item, or the first one if none is selected.
vim.keymap.set("i", "<C-y>", function()
	if vim.fn.pumvisible() == 1 and vim.fn.complete_info({ "selected" }).selected == -1 then
		return "<C-n><C-y>"
	end
	return "<C-y>"
end, { expr = true })

-- No snippets: servers are asked for plain text, so accepting a function inserts
-- only its name.
vim.lsp.config("*", {
	capabilities = { textDocument = { completion = { completionItem = { snippetSupport = false } } } },
})

local group = vim.api.nvim_create_augroup("therealyo_completion", { clear = true })

vim.api.nvim_create_autocmd("LspAttach", {
	group = group,
	callback = function(event)
		-- Offer only the server's items ("o" is 'omnifunc'). Buffer words would
		-- arrive first and be preselected, hiding the server's items.
		local client = vim.lsp.get_client_by_id(event.data.client_id)
		if client and client:supports_method("textDocument/completion") then
			vim.bo[event.buf].complete = "o"
		end
		-- Applies auto-imports and other side effects when an item is accepted.
		vim.lsp.completion.enable(true, event.data.client_id, event.buf, {
			convert = function(item)
				local kind = vim.lsp.protocol.CompletionItemKind[item.kind] or "Text"
				local icon, highlight = require("mini.icons").get("lsp", kind)
				return {
					abbr = item.label:gsub("%b()", ""),
					kind = icon .. " " .. kind,
					kind_hlgroup = highlight,
					menu = " ",
				}
			end,
		})
	end,
})

-- Search prompts take what is typed as it is.
vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = "TelescopePrompt",
	callback = function(event)
		vim.bo[event.buf].autocomplete = false
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	group = group,
	pattern = { "sql", "mysql", "plsql" },
	callback = function(event)
		vim.bo[event.buf].omnifunc = "vim_dadbod_completion#omni"
	end,
})

-- Command line
vim.o.wildmode = "noselect:lastused,full"
vim.o.wildoptions = "pum,fuzzy"

vim.api.nvim_create_autocmd("CmdlineChanged", {
	group = group,
	pattern = ":",
	callback = function()
		-- Completing shell commands and man pages can hang.
		local line = vim.fn.getcmdline()
		if not line:match("^%s*!") and not line:match("^%s*Man%s") then
			vim.fn.wildtrigger()
		end
	end,
})

-- Keep command history on the arrow keys.
vim.keymap.set("c", "<Up>", [[wildmenumode() ? "\<C-E>\<Up>" : "\<Up>"]], { expr = true })
vim.keymap.set("c", "<Down>", [[wildmenumode() ? "\<C-E>\<Down>" : "\<Down>"]], { expr = true })
