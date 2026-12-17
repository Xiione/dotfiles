local utils = require("user.lib.utils")
local term = require("user.lib.term")
local map = utils.map

local silent = { silent = true }
local remap = { remap = true }

-- Use capital modifier names: `<C-l>`, `<M-b>`, `<D-i>`, `<S-Tab>`.
-- Use canonical named keys: `<Tab>`, `<BS>`, `<CR>`, `<Esc>`, `<Up>`, `<ScrollWheelDown>`.
-- Keep `<leader>` lowercase.
-- Spell shifted modified letter chords explicitly when shift is part of the chord: `<M-S-q>` instead of `<M-Q>`.
-- Preserve intentional letter case after `<leader>` and in plain Vim keys, like `<leader>O`, `gD`, or `zR`.
-- In RHS command strings, use `<Cmd>`, `<CR>`, `<Esc>`, and `<Bar>`.

-- move it here, no harm done
map("n", "K", function()
	vim.lsp.buf.hover({ border = require("user.lib.utils").window_border })
end, { silent = true })

--Remap space as leader key
map("", "<Space>", "<Nop>", silent)

-- normal_mode = "n",
-- insert_mode = "i",
-- visual_mode = "v",
-- visual_block_mode = "x",
-- term_mode = "t",
-- command_mode = "c",

-- Editing maps

-- stole from william - delete a word at a time
map({ "i", "c" }, "<M-BS>", "<C-w>", remap)

-- adjustments in insert and cmd
map({ "i", "c" }, "<C-h>", "<Left>", silent)
map({ "i", "c" }, "<C-l>", "<Right>", silent)

-- Use 'iskeyword'. Treat punctuation runs as stops and step over a single separator attached to a word.
-- kind of doing too much but robust is robust
local word_separator = [[\%(\%(\k\|\s\)\@!.\)]]
local next_word_pattern = word_separator .. [[\?\k\+\|]] .. word_separator .. [[\+]]
local previous_word_pattern = [[\%(\k\+]] .. word_separator .. [[\?\|]] .. word_separator .. [[\+\)\s*$]]

local function move_insert_word(is_forward)
	local cursor = vim.api.nvim_win_get_cursor(0)
	local row, col = cursor[1], cursor[2]
	local line = vim.api.nvim_get_current_line()
	if (is_forward and col == #line) or (not is_forward and col == 0) then
		local adjacent_row = row + (is_forward and 1 or -1)
		if adjacent_row < 1 or adjacent_row > vim.api.nvim_buf_line_count(0) then
			return ""
		end
		row = adjacent_row
		line = vim.fn.getline(row)
		col = is_forward and 0 or #line
	end

	local target_col = is_forward and vim.fn.matchend(line, next_word_pattern, col)
		or vim.fn.match(line:sub(1, col), previous_word_pattern)
	if target_col < 0 then
		target_col = is_forward and #line or 0
	end
	if row == cursor[1] and target_col == cursor[2] then
		return ""
	end

	-- Keep the undo break of an Insert-mode arrow and move directly by byte column.
	return ("<C-g>u<Cmd>call cursor(%d, %d)<CR>"):format(row, target_col + 1)
end

map("i", "<M-Left>", function()
	return move_insert_word(false)
end, { expr = true, desc = "Move to word start" })
map("i", "<M-Right>", function()
	return move_insert_word(true)
end, { expr = true, desc = "Move to word end" })
map("i", "<M-Up>", "<Up>", silent)
map("i", "<M-Down>", "<Down>", silent)

local default_ctrl_l = vim.fn.maparg("<C-l>", "n", false, true)
if default_ctrl_l.desc == ":help CTRL-L-default" then
	map("n", "<C-S-l>", default_ctrl_l.rhs, { desc = "Clear multicursors and redraw" })
end

map({ "n", "x" }, "j", function()
	return vim.wo.wrap and vim.v.count == 0 and "<Cmd>normal! gj<CR>" or "j"
end, { expr = true, desc = "Move down a displayed line when wrapped" })
map({ "n", "x" }, "k", function()
	return vim.wo.wrap and vim.v.count == 0 and "<Cmd>normal! gk<CR>" or "k"
end, { expr = true, desc = "Move up a displayed line when wrapped" })

-- Better window navigation
map("n", "<C-h>", "<C-w>h", silent)
map("n", "<C-j>", "<C-w>j", silent)
map("n", "<C-k>", "<C-w>k", silent)
map("n", "<C-l>", "<C-w>l", silent)
map("n", "<leader>wq", function()
	Snacks.bufdelete({ force = true })
	vim.cmd.quit()
end, silent)
--
-- Resize with arrows
local function resize_window(command, step)
	return function()
		vim.cmd(("%s %+d"):format(command, step))
	end
end

map("n", "<C-Up>", resize_window("resize", -vim.v.count1))
map("n", "<C-Down>", resize_window("resize", vim.v.count1))
map("n", "<C-Left>", resize_window("vertical resize", -vim.v.count1))
map("n", "<C-Right>", resize_window("vertical resize", vim.v.count1))

-- cmd-A select all
map("n", "<D-a>", "ggVG", silent)

-- No overwrite paste and system clipboard paste
map("x", "<leader>p", '"_dP', silent)

map({ "n", "x" }, "<leader>y", '"+y', silent)
map({ "n", "x" }, "<D-c>", '"+y', silent)
map("n", "<leader>Y", '"+Y', remap)

-- cut
map("x", "<D-x>", '"+d', silent)

map({ "n", "x" }, "<leader>d", '"_d', silent)

-- Stay in indent mode
map("v", "<", "<gv", silent)
map("v", ">", ">gv", silent)

-- Center screen when C-u C-d
map("n", "<C-d>", "<C-d>zz", silent)
map("n", "<C-u>", "<C-u>zz", silent)

-- qf navigation
map("n", "<leader>k", "<Cmd>cprev<CR>zz")
map("n", "<leader>j", "<Cmd>cnext<CR>zz")
-- close quickfix
map("n", "<leader>q", "<Cmd>cclose<CR>", silent)

-- fixing that stupid typo when trying to [save]exit
vim.cmd([[
    cnoreabbrev <expr> W     ((getcmdtype()  is# ':' && getcmdline() is# 'W')?('w'):('W'))
    cnoreabbrev <expr> Q     ((getcmdtype()  is# ':' && getcmdline() is# 'Q')?('q'):('Q'))
    cnoreabbrev <expr> WQ    ((getcmdtype()  is# ':' && getcmdline() is# 'WQ')?('wq'):('WQ'))
    cnoreabbrev <expr> Wq    ((getcmdtype()  is# ':' && getcmdline() is# 'Wq')?('wq'):('Wq'))
    cnoreabbrev <expr> Qa    ((getcmdtype()  is# ':' && getcmdline() is# 'Qa')?('qa'):('Qa'))
    cnoreabbrev <expr> QA    ((getcmdtype()  is# ':' && getcmdline() is# 'QA')?('qa'):('QA'))
    cnoreabbrev <expr> E     ((getcmdtype()  is# ':' && getcmdline() is# 'E')?('e'):('E'))
]])

-- theprimeagen replace thingie - inner word text obj
map("n", "<leader>s", ":%s/\\<<C-r><C-w>\\>/<C-r><C-w>/gI<Left><Left><Left>")

-- same as above using visual selection
local function substitute_selection()
	local selection = table.concat(
		vim.fn.getregion(vim.fn.getpos("v"), vim.fn.getpos("."), {
			type = vim.fn.mode(),
		}),
		"\n"
	)
	local pattern = vim.fn.escape(selection, [[\/]]):gsub("\t", [[\t]]):gsub("\n", [[\n]])
	local replacement = vim.fn.escape(selection, [[\/&~]]):gsub("\t", [[\t]]):gsub("\n", [[\r]])
	local command = (":%%s/\\V%s/%s/gc"):format(pattern, replacement)
	local leave_visual = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
	local edit_replacement = vim.api.nvim_replace_termcodes("<Left><Left><Left>", true, false, true)

	vim.api.nvim_feedkeys(leave_visual .. command .. edit_replacement, "n", false)
end

map("v", "<leader>s", substitute_selection)

-- easier leave term
-- map("t", "<Esc>", "<C-\\><C-n>", silent)
-- map("t", "<C-h>", "<C-\\><C-n><C-w>h", silent)
-- map("t", "<C-j>", "<C-\\><C-n><C-w>j", silent)
-- map("t", "<C-k>", "<C-\\><C-n><C-w>k", silent)
-- map("t", "<C-l>", "<C-\\><C-n><C-w>l", silent)

-- alt-tab between recent spaces
map("n", "<leader><Tab>", "<C-6>", silent)

-- term.set_global_build_cmd("<M-c>", "make build")
-- term.set_global_debug_cmd("<M-d>", "make build")
-- term.set_global_term_cmd("<M-r>", "make run")

-- newcpprob
map("n", "<M-o>", function()
	vim.cmd("cd ..")
	vim.notify(vim.fn.getcwd())
end)
map("n", "<M-p>", function()
	local probname = vim.fn.input(" Enter problem name (ESC to cancel): ")
	if not probname:match("^%s*$") then
		vim.fn.system("newcpprob " .. probname)
		vim.fn.chdir(probname)
		term.kill_term()
		vim.cmd("edit " .. probname .. ".cpp")
	end
end)

-- Alpha
-- map("n", "<leader>A", "<Cmd>Alpha<CR>", silent)

-- Symbols outline
-- replaced with Snacks picker

-- map("n", "<leader>o", function()
-- 	sidebars.toggle("symbols_outline")
-- end, silent)

-- Change trackpad scroll to move window instead of cursor
map("n", "<Up>", "<C-y>", silent)
map("n", "<Down>", "<C-e>", silent)
map("n", "<Left>", "zh", silent)
map("n", "<Right>", "zl", silent)

-- Add :Inspect to insert mode for weird customization case for lsp_signature
map("i", "<C-i>", "<Cmd>Inspect<CR>", silent)

-- cd root
map("n", "<leader>.", "<Cmd>cd .<CR>")

-- shadow the built-in "move to bottom of screen" command
map("n", "L", "<Nop>", silent)

-- use richer citation jump
map("n", "<leader>gf", require("user.lib.citations").key_citation)

-- ufo
-- map("n", "zR", require("ufo").openAllFolds)
-- map("n", "zM", require("ufo").closeAllFolds)

--[[ map("n", "<leader>APM", function()
    require("vim-apm"):toggle_monitor()
end) ]]

-- map("n", "<leader>c", function ()
--     vim.cmd("SupermavenStop")
-- 	-- vim.notify("Supermaven off")
-- end)
-- map("n", "<leader>C", function ()
--     vim.cmd("SupermavenStart")
-- 	-- vim.notify("Supermaven on")
-- end)

-- map("n", "<leader>c", function()
-- 	require("copilot.suggestion").toggle_auto_trigger()
-- end, silent)

-- avante
-- map("v", "<D-i>", "<Cmd>AvanteAsk<CR><Esc><Cmd>AvanteFocus<CR>", remap)
-- -- clear selected code
-- map("n", "<leader>aD", "<Cmd>AvanteToggle<CR><Cmd>AvanteToggle<CR>", silent)
-- -- lazy load avante
-- map("n", "<leader>aa", function()
-- 	require("avante.api").ask()
-- end, silent)

-- worktrees
-- map("n", "<leader>wc", function()
-- 	require("user.lib.worktrees").new()
-- end)

-- throttle trackpad scroll spam
-- local function throttled(keys, interval_ms)
-- 	local last = 0
-- 	local interval_ns = interval_ms * 1000000
--
-- 	return function()
-- 		local now = vim.uv.hrtime()
-- 		if now - last < interval_ns then
-- 			return
-- 		end
-- 		last = now
-- 		vim.api.nvim_feedkeys(vim.keycode(keys), "n", false)
-- 	end
-- end
-- map("n", "<ScrollWheelDown>", throttled("2<C-e>", 1), silent)
-- map("n", "<ScrollWheelUp>", throttled("2<C-y>", 1), silent)

return {}
