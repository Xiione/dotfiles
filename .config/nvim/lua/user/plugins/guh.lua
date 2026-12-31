return {
	"justinmk/guh.nvim",
	config = function()
		vim.api.nvim_create_autocmd("FileType", {
			group = vim.api.nvim_create_augroup("GuhCommitDiff", { clear = true }),
			pattern = "gitcommit",
			nested = true,
			callback = function(event)
				-- Guh has no filetype option, and gitcommit treats its patch as message text.
				local name = vim.api.nvim_buf_get_name(event.buf)
				if name:match("^guh://[^/]+/[^/]+/commit/%x+$") then
					vim.bo[event.buf].filetype = "diff"
				end
			end,
		})
	end,
}
