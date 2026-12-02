local H = require("helpers")
local eq = MiniTest.expect.equality
local T = H.set()

local function hunks()
	local child = H.child
	child:git("init", "-q")
	local lines = {}
	for i = 1, 30 do
		lines[i] = "line " .. i
	end
	child:write("f.txt", lines)
	child:git("add", "-A")
	child:git("commit", "-qm", "initial")
	lines[5], lines[20] = "changed", "changed"
	child:edit("f.txt", lines)
	child:wait("hunks", function()
		return child:lua([[return #(require("gitsigns").get_hunks() or {})]]) == 2
	end)
	return child
end

local function row(child)
	return child:request("nvim_win_get_cursor", 0)[1]
end

local function wait_row(child, expected)
	child:wait("line " .. expected, function()
		return row(child) == expected
	end)
end

T["]c and [c move between hunks"] = function()
	local child = hunks()
	child:cursor(1)
	child:input("]c")
	wait_row(child, 5)
	child:input("]c")
	wait_row(child, 20)
	child:input("[c")
	wait_row(child, 5)
end

T["<leader>hs stages a hunk and <leader>hu unstages it"] = function()
	local child = hunks()
	local function staged()
		return vim.system({ "git", "-C", child.dir, "diff", "--cached", "--numstat" }):wait().stdout
	end
	child:cursor(5)
	child:input(" hs")
	child:wait("a staged hunk", function()
		return staged() ~= ""
	end)
	vim.wait(1000)
	child:input(" hu")
	child:wait("nothing staged", function()
		return staged() == ""
	end)
end

local function go_module()
	local child = H.child
	child:write("go.mod", { "module probe", "", "go 1.22" })
	child:write("add.go", { "package probe", "", "func Add(a, b int) int {", "\treturn a + b", "}" })
	child:edit("add_test.go", {
		"package probe",
		"",
		'import "testing"',
		"",
		"func TestAdd(t *testing.T) {",
		"\tif Add(1, 2) != 3 {",
		'\t\tt.Fatal("wrong")',
		"\t}",
		"}",
	})
	child:cursor(6)
	return child
end

T["neotest runs a Go test"] = function()
	H.need("go", "gotestsum")
	local child = go_module()
	-- Discovery is asynchronous, so ask again until the run is picked up.
	child:input(",tn")
	child:wait("a passed test", function()
		return child:lua([[
			local state = require("neotest").state
			for _, id in ipairs(state.adapter_ids()) do
				local counts = state.status_counts(id)
				if counts and counts.passed > 0 then return true end
			end
			return false
		]])
	end, 120000)
end

local function wait_stopped(child, line)
	child:wait("the debugger to stop", function()
		return child:lua(
			[[
			local session = require("dap").session()
			local frame = session and session.current_frame
			return frame and frame.line == ...
		]],
			line
		)
	end, 180000)
	child:lua([[require("dap").terminate()]])
end

T["a Go test stops at a breakpoint"] = function()
	H.need("go", "dlv", "gotestsum")
	local child = go_module()
	child:input(" b")
	child:input(",td")
	wait_stopped(child, 6)
end

T["an Elixir test stops at a breakpoint"] = function()
	H.need("mix", "elixir-ls-debugger")
	local child = H.child
	child:write("mix.exs", {
		"defmodule Probe.MixProject do",
		"  use Mix.Project",
		'  def project, do: [app: :probe, version: "0.1.0"]',
		"end",
	})
	child:write("test/test_helper.exs", { "ExUnit.start()" })
	child:write("test/probe_test.exs", {
		"defmodule ProbeTest do",
		"  use ExUnit.Case",
		'  test "adds" do',
		"    assert Probe.add(1, 2) == 3",
		"  end",
		"end",
	})
	child:edit("lib/probe.ex", { "defmodule Probe do", "  def add(a, b) do", "    a + b", "  end", "end" })
	local tool_versions = vim.fn.expand("~/.tool-versions")
	if vim.uv.fs_stat(tool_versions) then
		child:write(".tool-versions", vim.fn.readfile(tool_versions))
	end
	child:cursor(3)
	child:input(" b")
	child:lua([[
		local dap = require("dap")
		for _, config in ipairs(dap.configurations.elixir) do
			if config.name == "mix test" then dap.run(config) end
		end
	]])
	wait_stopped(child, 3)
end

return T
