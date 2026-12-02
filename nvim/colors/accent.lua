-- accent: a simple colorscheme with a configurable accent colour.
--
-- Lua port of https://github.com/Alligator/accent.vim
--
-- MIT License
--
-- Copyright (c) 2025 alligator
--
-- Permission is hereby granted, free of charge, to any person obtaining a copy
-- of this software and associated documentation files (the "Software"), to deal
-- in the Software without restriction, including without limitation the rights
-- to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
-- copies of the Software, and to permit persons to whom the Software is
-- furnished to do so, subject to the following conditions:
--
-- The above copyright notice and this permission notice shall be included in all
-- copies or substantial portions of the Software.
--
-- THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR
-- IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY,
-- FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE
-- AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER
-- LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM,
-- OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE
-- SOFTWARE.

-- Options:
--   vim.g.accent_colour         red, orange, yellow (default), green, blue,
--                               magenta or cyan
--   vim.g.accent_darken         1 darkens the background and some text
--   vim.g.accent_invert_status  1 inverts the status line text
--   vim.g.accent_no_bg          1 keeps the terminal's background

vim.o.background = "dark"
vim.cmd.highlight("clear")
vim.g.colors_name = "accent"

-- Each colour is a { gui, cterm } pair.
local accents = {
	red = { fg = { "#e06c75", 167 }, bg = { "#b04c55", 131 } },
	orange = { fg = { "#ee9360", 173 }, bg = { "#b66930", 166 } },
	yellow = { fg = { "#e5c07b", 179 }, bg = { "#a5803b", 136 } },
	green = { fg = { "#98c379", 149 }, bg = { "#689349", 107 } },
	blue = { fg = { "#61afe7", 74 }, bg = { "#3876af", 67 } },
	magenta = { fg = { "#c688cd", 176 }, bg = { "#965498", 133 } },
	cyan = { fg = { "#56b6c2", 73 }, bg = { "#3696a2", 30 } },
}

local function enabled(option)
	return option == 1 or option == true
end

local accent = accents[vim.g.accent_colour] or accents.yellow
local darken = enabled(vim.g.accent_darken)

local fg = darken and { "#acafb4", 248 } or { "#bcbfc4", 250 }
local fg_b1 = darken and { "#dfdfef", 253 } or { "#efefff", 255 }
local fg_d1 = darken and { "#888888", 244 } or { "#999999", 246 }
local fg_d2 = darken and { "#666666", 242 } or { "#777777", 244 }
local fg_inv = { "#282c34", 236 }
local fg_invd = { "#181c24", 234 }

local bg = darken and { "#181c24", 234 } or { "#282c34", 236 }
local bg_b1 = { "#383c44", 237 }
local bg_b2 = { "#484c54", 238 }
local bg_inv = { "#cccfd4", 188 }
local none = { "NONE", "NONE" }

-- Like `:highlight`, only the given attributes change; the rest keep the
-- defaults restored by `:highlight clear`.
local function hi(group, spec)
	local val = { update = true }
	if spec.fg then
		val.fg, val.ctermfg = spec.fg[1], spec.fg[2]
	end
	if spec.bg then
		val.bg, val.ctermbg = spec.bg[1], spec.bg[2]
	end
	if spec.sp then
		val.sp, val.ctermfg = spec.sp[1], spec.sp[2]
	end
	for _, key in ipairs({ "bold", "underline", "undercurl", "reverse", "cterm" }) do
		val[key] = spec[key]
	end
	vim.api.nvim_set_hl(0, group, val)
end

-- Removes all text attributes, like `:highlight Group gui=NONE cterm=NONE`.
local function plain(group, spec)
	spec.bold, spec.underline, spec.undercurl, spec.reverse = false, false, false, false
	spec.cterm = {}
	hi(group, spec)
end

local function link(group, target)
	vim.api.nvim_set_hl(0, group, { link = target })
end

-- general
hi("Normal", { fg = fg, bg = enabled(vim.g.accent_no_bg) and none or bg })
plain("StatusLine", { fg = enabled(vim.g.accent_invert_status) and fg_invd or fg_b1, bg = accent.bg })
plain("StatusLineNC", { fg = fg_d1, bg = bg_b2 })
plain("VertSplit", { fg = accent.fg, bg = bg_b1 })
plain("LineNr", { fg = fg_d2, bg = none })
plain("CursorLineNr", { fg = fg_b1, bg = none })
plain("CursorLine", { bg = bg_b1 })
hi("MatchParen", { fg = fg_b1, bg = bg_b1, bold = true, cterm = { bold = true, underline = true } })
plain("NonText", { fg = fg_d2, bg = none })
-- Replaced outright: updating it would inherit `blend` from its default link.
vim.api.nvim_set_hl(0, "WildMenu", { fg = fg_inv[1], ctermfg = fg_inv[2], bg = bg_inv[1], ctermbg = bg_inv[2] })
plain("Search", { fg = fg_inv, bg = accent.bg })
plain("Folded", { fg = fg_b1, bg = bg_b1 })
hi("Visual", { bg = bg_b2 })
plain("Pmenu", { fg = fg_d1, bg = bg_b1 })
plain("PmenuSel", { fg = fg_b1, bg = bg_b2 })
-- completion menu and its documentation popup
hi("Pmenu", { fg = fg })
hi("PmenuMatch", { fg = accent.fg, bg = bg_b1, bold = true })
hi("PmenuMatchSel", { fg = accent.fg, bg = bg_b2, bold = true })
hi("PmenuKind", { fg = fg_d1, bg = bg_b1 })
hi("PmenuKindSel", { fg = fg_d1, bg = bg_b2 })
hi("PmenuExtra", { fg = fg_d2, bg = bg_b1 })
hi("PmenuExtraSel", { fg = fg_d2, bg = bg_b2 })
hi("PmenuSbar", { bg = bg_b1 })
hi("PmenuThumb", { bg = fg_d2 })
hi("NormalFloat", { fg = fg, bg = bg_b1 })
hi("FloatBorder", { fg = fg_d2, bg = bg_b1 })
plain("TabLine", { fg = fg_d1, bg = bg_b1 })
plain("TabLineFill", { fg = fg_d1, bg = bg_b2 })
link("StatusLineTerm", "StatusLine")
link("StatusLineTermNC", "StatusLineNC")
hi("Question", { fg = accent.fg })
link("MoreMsg", "Question")
link("FoldColumn", "Folded")

-- spellchecking
hi("SpellBad", { bg = { nil, "NONE" }, sp = accents.red.fg, undercurl = true })
hi("SpellRare", { bg = { nil, "NONE" }, sp = accents.magenta.fg, undercurl = true })
hi("SpellCap", { bg = { nil, "NONE" }, sp = accents.blue.fg, undercurl = true })
hi("SpellLocal", { bg = { nil, "NONE" }, sp = accents.cyan.fg, undercurl = true })

-- syntax
plain("Comment", { fg = fg_d2, bg = none })
plain("String", { fg = accent.fg, bg = none })
plain("Type", { fg = fg_b1, bg = none })
plain("PreProc", { fg = fg_d1, bg = none })
hi("Underlined", { fg = fg, bg = none, underline = true })
plain("Special", { fg = accent.fg, bg = none })
plain("Error", { fg = fg_b1, bg = accents.red.bg })

link("Operator", "Normal")
link("Identifier", "Normal")
link("Todo", "Normal")
link("Macro", "PreProc")
link("Statement", "Type")
link("Constant", "Type")
link("SpecialKey", "Comment")
link("Title", "Type")
link("Directory", "Type")
link("Function", "Type")
link("Number", "String")
link("Character", "String")
link("ErrorMsg", "Error")

-- special stuff
link("xmlAttrib", "Normal")
link("sqlKeyword", "Type")

-- diff: whole lines get a green or red background, syntax colours stay.
local added, removed, changed = { "#34462f", 22 }, { "#4d2f35", 52 }, { "#333c4d", 17 }

local function set(group, spec)
	vim.api.nvim_set_hl(0, group, spec)
end

local function background(group, colour)
	set(group, { bg = colour[1], ctermbg = colour[2] })
end

background("DiffAdd", added)
background("DiffDelete", removed)
background("DiffChange", changed)
background("DiffText", { "#4a5c7e", 24 })
background("DiffTextAdd", { "#4a6b3c", 28 })

-- Side-by-side review, see config/gitdiff.lua.
background("GitDiffRemoved", removed)
background("GitDiffRemovedText", { "#7d3c47", 88 })
background("GitDiffAdded", added)
background("GitDiffAddedText", { "#4a6b3c", 28 })
set("GitDiffFiller", { fg = bg_b2[1], ctermfg = bg_b2[2] })

-- text and signs
set("Added", { fg = accents.green.fg[1], ctermfg = accents.green.fg[2] })
set("Removed", { fg = accents.red.fg[1], ctermfg = accents.red.fg[2] })
set("Changed", { fg = accents.blue.fg[1], ctermfg = accents.blue.fg[2] })
link("diffAdded", "DiffAdd")
link("diffRemoved", "DiffDelete")
