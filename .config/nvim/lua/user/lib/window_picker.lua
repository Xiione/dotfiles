local M = {}
local labels = "ASDFGHJKLQWERTYUIOPZXCVBNM"

function M.list_edit_windows()
	return vim.tbl_filter(function(win)
		local config = vim.api.nvim_win_get_config(win)
		local buf = vim.api.nvim_win_get_buf(win)
		return config.relative == ""
			and config.focusable
			and not config.hide
			and not config.external
			and vim.bo[buf].buftype == ""
			and vim.bo[buf].filetype ~= "diff"
			and not vim.wo[win].winfixbuf
	end, vim.api.nvim_tabpage_list_wins(0))
end

-- Zero means a new split is needed. Nil means the selection was canceled.
function M.pick_edit_window()
	local windows = M.list_edit_windows()
	if #windows == 0 then
		return 0
	end
	if #windows == 1 then
		return windows[1]
	end
	if #windows > #labels then
		vim.notify(("what could you possibly need %d windows for?"):format(#windows), vim.log.levels.WARN)
		return
	end
	return require("window-picker").pick_window({
		selection_chars = labels,
		filter_func = function()
			return windows
		end,
	})
end

function M.focus_edit_window(win)
	if win == 0 then
		vim.cmd("topleft vnew")
	else
		vim.api.nvim_set_current_win(win)
	end
	return vim.api.nvim_get_current_win()
end

return M
