return {
	"folke/persistence.nvim",
	-- A new file can be written without ever triggering BufReadPre.
	event = { "BufReadPre", "BufWritePost" },
	opts = {
		dir = vim.fn.expand("~/.vim/sessions/"),
	},
}
