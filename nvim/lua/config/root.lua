-- The closest directory above the working directory that holds `.git`,
-- or the working directory itself.
return function()
	local cwd = vim.uv.cwd()
	return vim.fs.root(cwd, ".git") or cwd
end
