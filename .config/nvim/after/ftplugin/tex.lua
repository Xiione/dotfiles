vim.opt_local.shiftwidth = 2
vim.opt_local.tabstop = 2
-- vim.opt_local.spell = true
vim.opt.conceallevel = 2
vim.opt_local.wrap = true
vim.opt_local.smoothscroll = true
vim.opt_local.formatoptions:remove("t")

local undo_ftplugin = vim.b.undo_ftplugin
local undo_wrap = "setlocal wrap< smoothscroll< formatoptions<"
vim.b.undo_ftplugin = undo_ftplugin and (undo_ftplugin .. " | " .. undo_wrap) or undo_wrap
