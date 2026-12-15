return {
	"s1n7ax/nvim-window-picker",
	name = "window-picker",
	main = "window-picker",
	version = "2.*",
	lazy = true,
	opts = function()
		local hint = require("window-picker.hints.floating-big-letter-hint"):new()
		local open_letter = hint._show_letter_in_window
		-- The big-letter hint has no border option. Replace its rounded frame before redraw.
		if type(open_letter) == "function" then
			function hint:_show_letter_in_window(win, letter)
				local float = open_letter(self, win, letter)
				vim.api.nvim_win_set_config(float, { border = "solid" })
				return float
			end
		end
		return { hint = hint, show_prompt = false }
	end,
}
