return {
	"mfussenegger/nvim-dap",
	"leoluz/nvim-dap-go",
	"ownself/nvim-dap-unity",
	"rcarriga/nvim-dap-ui",
	"theHamsta/nvim-dap-virtual-text",
	"nvim-neotest/nvim-nio",
	"williamboman/mason.nvim",

	config = function()
		local dap = require("dap")
		local ui = require("dapui")

		require("dapui").setup()
		require("dap-go").setup()

		-- C#: netcoredbg for plain .NET. Built from source into ~/.local/share/netcoredbg,
		-- because the prebuilt macOS binaries need macOS 15's libc++.
		local netcoredbg = vim.fn.expand("~/.local/share/netcoredbg/netcoredbg")
		if vim.fn.executable(netcoredbg) == 1 then
			dap.adapters.coreclr = {
				type = "executable",
				command = netcoredbg,
				args = { "--interpreter=vscode" },
			}

			dap.configurations.cs = {
				{
					type = "coreclr",
					name = "Launch .NET dll",
					request = "launch",
					program = function()
						return vim.fn.input("Path to dll: ", vim.fn.getcwd() .. "/bin/Debug/", "file")
					end,
				},
			}
		end

		-- "Attach to Unity" (vstuc adapter, installed by the PackChanged build hook).
		-- Appends to dap.configurations.cs, so it runs after netcoredbg.
		require("nvim-dap-unity").setup({})

		require("nvim-dap-virtual-text").setup({})

		-- Installed by Mason, whose bin directory is not on PATH yet at this point.
		local elixir_ls_debugger = vim.fn.stdpath("data") .. "/mason/bin/elixir-ls-debugger"
		if vim.fn.executable(elixir_ls_debugger) == 1 then
			dap.adapters.mix_task = {
				type = "executable",
				command = elixir_ls_debugger,
			}

			dap.configurations.elixir = {
				{
					type = "mix_task",
					name = "mix test",
					task = "test",
					taskArgs = { "--trace" },
					request = "launch",
					projectDir = "${workspaceFolder}",
					startApps = true,
					requireFiles = { "test/**/test_helper.exs", "test/**/*_test.exs" },
				},
				{
					type = "mix_task",
					name = "phoenix server",
					task = "phx.server",
					request = "launch",
					projectDir = "${workspaceFolder}",
					exitAfterTaskReturns = false,
					debugAutoInterpretAllModules = false,
				},
			}
		end

		-- UI
		vim.keymap.set("n", "<leader>b", dap.toggle_breakpoint, { desc = "Toggle [B]reakpoint" })
		vim.keymap.set("n", "<leader>gb", dap.run_to_cursor, { desc = "Go To [B]reakpoint" })

		-- Eval var under cursor
		vim.keymap.set("n", "<leader>?", function()
			require("dapui").eval(nil, { enter = true })
		end, { desc = "Eval var under cursor" })

		vim.keymap.set("n", "<F1>", dap.continue, { desc = "Dap Continue" })
		vim.keymap.set("n", "<F2>", dap.step_into, { desc = "Dap Step Into" })
		vim.keymap.set("n", "<F3>", dap.step_over, { desc = "Dap Step Over" })
		vim.keymap.set("n", "<F4>", dap.step_out, { desc = "Dap Step Out" })
		vim.keymap.set("n", "<F5>", dap.step_back, { desc = "Dap Step Back" })
		vim.keymap.set("n", "<F13>", dap.restart, { desc = "Dap Restart" })

		dap.listeners.before.attach.dapui_config = function()
			ui.open()
		end
		dap.listeners.before.launch.dapui_config = function()
			ui.open()
		end
		dap.listeners.before.event_terminated.dapui_config = function()
			ui.close()
		end
		dap.listeners.before.event_exited.dapui_config = function()
			ui.close()
		end

		vim.fn.sign_define(
			"DapBreakpoint",
			{ text = "", texthl = "DapBreakpoint", linehl = "DapBreakpoint", numhl = "DapBreakpoint" }
		)
		vim.fn.sign_define(
			"DapBreakpointCondition",
			{ text = "ﳁ", texthl = "DapBreakpoint", linehl = "DapBreakpoint", numhl = "DapBreakpoint" }
		)
		vim.fn.sign_define(
			"DapBreakpointRejected",
			{ text = "", texthl = "DapBreakpoint", linehl = "DapBreakpoint", numhl = "DapBreakpoint" }
		)
		vim.fn.sign_define(
			"DapLogPoint",
			{ text = "", texthl = "DapLogPoint", linehl = "DapLogPoint", numhl = "DapLogPoint" }
		)
		vim.fn.sign_define(
			"DapStopped",
			{ text = "", texthl = "DapStopped", linehl = "DapStopped", numhl = "DapStopped" }
		)
	end,
}
