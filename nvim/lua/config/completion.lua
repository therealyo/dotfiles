-- Native completion. See `:help ins-completion`, `:help lsp-completion` and
-- `:help cmdline-autocompletion`.
--
-- The menu opens on demand: CTRL-N (or CTRL-P) in Insert mode, then the same
-- keys to select, CTRL-Y to accept and CTRL-E to close. Once open it follows
-- your typing, until you accept, close it or leave Insert mode.

-- Words from this and other buffers. Buffers with a language server use that
-- instead, see LspAttach below.
vim.o.complete = "o,.^5,w^5,b^5"
vim.o.completeopt = "menu,menuone,noinsert,popup,fuzzy"
vim.o.pumheight = 12
vim.o.pumwidth = 30
vim.o.pummaxwidth = 70

-- A completion "session": 'autocomplete' is on only between opening the menu and
-- finishing with it.
local function start(key)
	if vim.fn.pumvisible() == 0 then
		vim.bo.autocomplete = true
	end
	return key
end

local function stop()
	vim.bo.autocomplete = false
end

for _, key in ipairs({ "<C-n>", "<C-p>" }) do
	vim.keymap.set("i", key, function()
		return start(key)
	end, { expr = true })
end

vim.keymap.set("i", "<C-e>", function()
	stop()
	return "<C-e>"
end, { expr = true })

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

vim.api.nvim_create_autocmd("CompleteDone", {
	group = group,
	callback = function()
		if vim.v.event.reason == "accept" then
			stop()
		end
	end,
})

vim.api.nvim_create_autocmd({ "InsertLeave", "BufLeave" }, { group = group, callback = stop })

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
