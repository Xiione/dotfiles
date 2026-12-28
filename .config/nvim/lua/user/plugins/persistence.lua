return {
	"folke/persistence.nvim",
	event = "BufReadPre",
	init = function()
		if not vim.g.neogurt then
			return
		end

		-- Neogurt restarts into a fresh Neovim without file arguments.
		vim.api.nvim_create_autocmd("VimEnter", {
			desc = "Restore the project session on an empty Neogurt startup",
			once = true,
			nested = true,
			callback = function()
				if
					vim.fn.argc(-1) == 0
					and vim.v.this_session == ""
					and vim.fn.bufname() == ""
					and not vim.bo.modified
				then
					require("persistence").load()
				end
			end,
		})
	end,
	opts = {
		dir = vim.fn.expand("~/.vim/sessions/"),
	},
}
