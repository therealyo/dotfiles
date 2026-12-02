-- Runs the config tests with mini.test (part of mini.nvim).
--
--   nvim -l tests/run.lua                      all tests
--   nvim -l tests/run.lua tests/test_diff.lua  one file
--
-- The tests drive child Nvim instances that load the real config from
-- stdpath("config"). Tests that need a missing language server or tool are
-- skipped.
local tests = vim.fs.dirname(vim.fs.abspath(_G.arg[0]))
local file = _G.arg[1] and vim.fs.abspath(_G.arg[1])
vim.fn.chdir(vim.fs.dirname(tests))

vim.opt.runtimepath:prepend(vim.fn.stdpath("data") .. "/site/pack/core/opt/mini.nvim")
package.path = tests .. "/?.lua;" .. package.path

local MiniTest = require("mini.test")
MiniTest.setup()

MiniTest.run({
	collect = {
		find_files = function()
			return file and { file } or vim.fn.globpath(tests, "test_*.lua", true, true)
		end,
	},
	execute = { reporter = MiniTest.gen_reporter.stdout({ group_depth = 2, quit_on_finish = true }) },
})

-- Cases run on the event loop; the reporter quits with the exit code.
vim.wait(30 * 60 * 1000, function()
	return false
end)
os.exit(1) -- timed out
