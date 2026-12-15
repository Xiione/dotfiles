-- Entry point for `nvim -l` from lazygit.
local server, path, line = unpack(arg)
local channel = vim.fn.sockconnect("pipe", server, { rpc = true })
vim.rpcrequest(
	channel,
	"nvim_exec_lua",
	[[
	local path, line = ...
	vim.schedule(function()
		local buf = vim.api.nvim_get_current_buf()
		for _, terminal in ipairs(Snacks.terminal.list()) do
			if terminal.buf == buf then
				terminal:hide()
				break
			end
		end

		local picker = require("user.lib.window_picker")
		local win = picker.pick_edit_window()
		if not win then
			return
		end
		picker.focus_edit_window(win)
		vim.cmd.edit({ args = { path }, magic = { file = false, bar = false } })
		if line then
			vim.api.nvim_win_set_cursor(0, { math.min(math.max(line, 1), vim.api.nvim_buf_line_count(0)), 0 })
		end
	end)
	return true
]],
	{ vim.fn.fnamemodify(path, ":p"), tonumber(line) }
)
