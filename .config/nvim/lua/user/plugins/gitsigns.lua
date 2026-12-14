local utils = require("user.lib.utils")
local change_sign = require("user.cfg.icons").ui.wrap_guide.vertical

return {
	"lewis6991/gitsigns.nvim",
	event = "VeryLazy",
	cmd = "Gitsigns",
	keys = {
		{ "<leader>gs", "<Cmd>Gitsigns toggle_signs<CR>", desc = "Toggle Git signs" },
	},
	opts = {
		signs = {
			add = { text = change_sign },
			change = { text = change_sign },
			delete = { text = "" },
			topdelete = { text = "" },
			changedelete = { text = change_sign },
			untracked = { text = change_sign },
		},
		signs_staged = {
			add = { text = change_sign },
			change = { text = change_sign },
			delete = { text = "" },
			topdelete = { text = "" },
			changedelete = { text = change_sign },
		},
		signcolumn = true, -- Toggle with `:Gitsigns toggle_signs`
		watch_gitdir = {
			interval = 1000,
			follow_files = true,
		},
		attach_to_untracked = true,
		current_line_blame_opts = {
			virt_text = true,
			virt_text_pos = "eol", -- 'eol' | 'overlay' | 'right_align'
			delay = 1000,
		},
		sign_priority = 6,
		update_debounce = 100,
		status_formatter = nil, -- Use default
		preview_config = {
			-- Options passed to nvim_open_win
			border = utils.window_border,
			style = "minimal",
			relative = "cursor",
			row = 0,
			col = 1,
		},
	},
}
