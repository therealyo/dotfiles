-- Used by the dashboard footer to report startup time.
_G.NVIM_STARTED_AT = vim.uv.hrtime()

-- keymaps
require("config.keymaps")

-- Autocommands
require("config.autocommands")

-- Options
require("config.options")

-- Plugins
require("config.pack")

-- Native features. Formatting loads after the autocommands, so that on save
-- Go imports are organized first.
require("config.completion")
require("config.format")
require("config.folding")
require("config.progress")
require("config.gitdiff")
require("config.deleted")

-- Colorscheme
require("config.colorscheme")

-- Filetypes
require("config.filetypes")

vim.lsp.log.set_level("warn")
