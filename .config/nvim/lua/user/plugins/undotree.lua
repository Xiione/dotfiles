return {
	"mbbill/undotree",
	keys = {
		{
			"<leader>u",
			function()
				require("user.lib.sidebars").toggle("undotree")
			end,
			desc = "Toggle undo tree",
		},
	},
	cmd = {
		"UndotreeToggle",
		"UndotreeShow",
		"UndotreeHide",
		"UndotreeFocus",
		"UndotreePersistUndo",
	},
	config = function()
		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("UndotreeDiff", { clear = true }),
			pattern = "diff",
			nested = true,
			callback = function(event)
				-- Undotree marks its own buffers but has no option for the panel's filetype.
				if vim.b[event.buf].isUndotreeBuffer == 1 and vim.bo[event.buf].buftype == "nofile" then
					vim.bo[event.buf].filetype = "diff.undotree"
				end
			end,
		})
	end,
}
