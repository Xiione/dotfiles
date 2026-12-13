local uv = vim.uv
local rendezvous_dir = vim.fn.stdpath("state") .. "/sidekick/rendezvous"

local function resolve_citation(citation, cwd)
	if citation:find("://", 1, true) or citation:find("%c") then
		return
	end

	local path, location = citation:match("^(.-):(%d[%d:–%-]*)$")
	local line, column, end_line, end_column
	if location then
		location = location:gsub("–", "-")
		local range_start, range_end = location:match("^(%d+:?%d*)%-(%d+:?%d*)$")
		line, column = (range_start or location):match("^(%d+):?(%d*)$")
		if range_end then
			end_line, end_column = range_end:match("^(%d+):?(%d*)$")
		end
		if not line then
			path = nil
		end
	end
	path = path or citation
	if vim.startswith(path, "~/") then
		path = vim.fs.joinpath(uv.os_homedir(), path:sub(3))
	elseif not vim.startswith(path, "/") then
		path = vim.fs.joinpath(cwd, path)
	end

	local stat = uv.fs_stat(path)
	if stat and stat.type == "file" then
		return {
			path = path,
			line = tonumber(line) or 1,
			column = tonumber(column),
			end_line = tonumber(end_line),
			end_column = tonumber(end_column),
		}
	end
end

local function find_parenthesized_citation(text, column, cwd)
	-- Codex displays named local links as "label (path:line)".
	for first, target, after in text:gmatch("()(%b())()") do
		if first <= column and column < after then
			local citation = resolve_citation(target:sub(2, -2), cwd)
			if citation then
				return citation
			end
		end
	end
end

local function find_bare_citation(text, column, cwd)
	for first, target, after in text:gmatch("()([^%s%(%)[%]<>`]+)()") do
		if first <= column and column < after then
			local citation = resolve_citation(target, cwd)
			local trimmed = target:gsub("[,.;]+$", "")
			return citation or (trimmed ~= target and resolve_citation(trimmed, cwd))
		end
	end
end

local function find_clicked_citation(terminal, row, column)
	local wrap_limit = 7
	local start = math.max(0, row - 1 - wrap_limit)
	local rows = vim.api.nvim_buf_get_lines(terminal.buf, start, row + wrap_limit, false)
	local clicked = row - start
	local text = rows[clicked]
	if not text or column < 1 or column > #text then
		return
	end

	local citation = find_parenthesized_citation(text, column, terminal.cwd)
	if citation then
		return citation
	end
	local bare_citation = find_bare_citation(text, column, terminal.cwd)

	-- Like visual gx, trim each continuation row before joining it.
	-- Check complete parenthesized citations before accepting a bare fragment.
	local first, last = clicked, clicked
	while first > 1 and vim.trim(rows[first - 1]) ~= "" do
		first = first - 1
	end
	while last < #rows and vim.trim(rows[last + 1]) ~= "" do
		last = last + 1
	end
	column = column - #text:match("^%s*")
	local trimmed = vim.tbl_map(vim.trim, rows)
	if column < 1 or column > #trimmed[clicked] then
		return
	end

	for extra = 1, math.min(wrap_limit, last - first) do
		for top = math.max(first, clicked - extra), math.min(clicked, last - extra) do
			local bottom = top + extra
			for _, separator in ipairs({ "", " " }) do
				local joined = table.concat(trimmed, separator, top, bottom)
				local offset = clicked > top and #table.concat(trimmed, separator, top, clicked - 1) + #separator or 0
				citation = find_parenthesized_citation(joined, offset + column, terminal.cwd)
				if citation then
					return citation
				end
				bare_citation = bare_citation or find_bare_citation(joined, offset + column, terminal.cwd)
			end
		end
	end
	return bare_citation
end

local function set_citation_cursor(line, column, is_blockwise)
	line = math.min(math.max(1, line), vim.api.nvim_buf_line_count(0))
	local byte
	if is_blockwise then
		local width = vim.fn.virtcol({ line, "$" })
		byte = vim.fn.virtcol2col(0, line, math.min(math.max(1, column), width)) - 1
	else
		local text = vim.api.nvim_buf_get_lines(0, line - 1, line, false)[1]
		local index = math.min(math.max(1, column or #text), #text)
		byte = index > 0 and index + vim.str_utf_start(text, index) - 1 or 0
	end
	vim.api.nvim_win_set_cursor(0, { line, math.max(0, byte) })
end

local function open_citation(citation, is_block_click)
	vim.cmd.stopinsert()
	local mode = vim.fn.mode()
	if mode == "v" or mode == "V" or mode == "\22" then
		vim.cmd.normal({ bang = true, args = { vim.keycode("<Esc>") } })
	end
	local win = require("snacks.picker.core.main").new():get()
	if win and vim.bo[vim.api.nvim_win_get_buf(win)].buftype == "" and not vim.wo[win].winfixbuf then
		vim.api.nvim_set_current_win(win)
	else
		vim.cmd("topleft vnew")
	end
	vim.cmd.edit({ args = { citation.path }, magic = { file = false, bar = false } })
	-- A rectangle needs screen columns at both endpoints.
	local is_blockwise = is_block_click
		and citation.end_line ~= nil
		and citation.column ~= nil
		and citation.end_column ~= nil
	set_citation_cursor(citation.line, citation.column or 1, is_blockwise)
	if citation.end_line then
		local has_columns = citation.column ~= nil or citation.end_column ~= nil
		local selection = is_blockwise and "\22" or has_columns and "v" or "V"
		vim.cmd.normal({ bang = true, args = { selection } })
		set_citation_cursor(citation.end_line, selection == "V" and 1 or citation.end_column, is_blockwise)
	end
end

local function register_citation_click()
	for _, key in ipairs({ "<C-LeftMouse>", "<C-M-LeftMouse>" }) do
		vim.keymap.set({ "n", "t", "x" }, key, function()
			local mouse = vim.fn.getmousepos()
			if mouse.winid ~= 0 and mouse.line > 0 then
				local session = vim.w[mouse.winid].sidekick_session_id
				local terminal = session and require("sidekick.cli.terminal").get(session)
				if terminal and terminal.tool.name == "codex" then
					local citation = find_clicked_citation(terminal, mouse.line, mouse.column)
					if citation then
						vim.schedule(function()
							open_citation(citation, key == "<C-M-LeftMouse>")
						end)
						return ""
					end
				end
			end
			return key
		end, { expr = true, desc = "Open Codex file citation" })
	end
end

local function register_terminal_refresh()
	vim.api.nvim_create_autocmd("BufWinEnter", {
		group = vim.api.nvim_create_augroup("UserSidekickTerminalView", { clear = true }),
		desc = "Refresh the Sidekick terminal after reopening its split",
		callback = function(event)
			if vim.bo[event.buf].filetype ~= "sidekick_terminal" or vim.bo[event.buf].buftype ~= "terminal" then
				return
			end

			local win = vim.api.nvim_get_current_win()
			-- Wait for Sidekick to finish applying the new split's window options.
			vim.schedule(function()
				if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= event.buf then
					return
				end

				vim.api.nvim_win_call(win, function()
					if vim.fn.winsaveview().leftcol ~= 0 then
						vim.fn.winrestview({ leftcol = 0 })
					end
				end)
				-- Repaint the grid even when the stored offset is already correct.
				vim.api.nvim__redraw({ win = win, valid = false, flush = true })
			end)
		end,
	})
end

local function codex_session(event)
	local id = event.data and event.data.id
	return type(id) == "string" and id:match("^terminal: (codex [%da-f]+)$") or nil
end

local function rendezvous_path(session)
	return rendezvous_dir .. "/" .. session .. ".json"
end

local function read_rendezvous(path)
	local file = io.open(path, "r")
	if not file then
		return nil
	end
	local content = file:read("*a")
	file:close()
	local ok, rendezvous = pcall(vim.json.decode, content)
	return ok and rendezvous or nil
end

local function register_codex_host(event)
	local session = codex_session(event)
	if not session or vim.v.servername == "" then
		return
	end

	local session_state = require("sidekick.util").get_state(session)
	if not session_state or session_state.tool ~= "codex" then
		return
	end

	vim.fn.mkdir(rendezvous_dir, "p")
	local path = rendezvous_path(session)
	local temp_path = path .. "." .. uv.os_getpid() .. ".tmp"
	local rendezvous = vim.json.encode({
		version = 1,
		session = session,
		server = vim.v.servername,
		pid = uv.os_getpid(),
		cwd = session_state.cwd,
	})
	if vim.fn.writefile({ rendezvous }, temp_path, "b") ~= 0 then
		vim.notify("Failed to write Codex Neovim rendezvous", vim.log.levels.ERROR)
		return
	end
	local renamed, err = uv.fs_rename(temp_path, path)
	if not renamed then
		uv.fs_unlink(temp_path)
		vim.notify("Failed to publish Codex Neovim rendezvous: " .. tostring(err), vim.log.levels.ERROR)
	end
end

local function remove_codex_host(event)
	local session = codex_session(event)
	if not session then
		return
	end
	local path = rendezvous_path(session)
	local rendezvous = read_rendezvous(path)
	if rendezvous and rendezvous.server == vim.v.servername then
		uv.fs_unlink(path)
	end
end

local function remove_owned_hosts()
	local directory = uv.fs_scandir(rendezvous_dir)
	if not directory then
		return
	end
	while true do
		local name, kind = uv.fs_scandir_next(directory)
		if not name then
			break
		end
		if kind == "file" and name:match("^codex [%da-f]+%.json$") then
			local path = rendezvous_dir .. "/" .. name
			local rendezvous = read_rendezvous(path)
			if rendezvous and rendezvous.server == vim.v.servername then
				uv.fs_unlink(path)
			end
		end
	end
end

local function resolve_path(path)
	local normalized = vim.fs.normalize(uv.fs_realpath(path) or vim.fn.fnamemodify(path, ":p")):gsub("/+$", "")
	return normalized == "" and "/" or normalized
end

local function focus_codex(args)
	local target = vim.json.decode(args.args)
	assert(
		type(target) == "table" and type(target.cwd) == "string" and type(target.session) == "string",
		"Invalid Codex notification target"
	)
	assert(vim.g.neogurt and target.pid == uv.os_getpid(), "The target Neogurt session is no longer available")
	local terminal = require("sidekick.cli.session").attached()[target.session]
	assert(
		terminal
			and terminal.backend == "terminal"
			and terminal.tool.name == "codex"
			and resolve_path(terminal.cwd) == resolve_path(target.cwd),
		"The matching Codex terminal is no longer attached"
	)
	local session = vim.g.neogurt_cmd("session_info")
	assert(session and vim.g.neogurt_cmd("session_switch", { id = session.id }), "Failed to select the Neogurt session")
	require("user.lib.sidebars").open("sidekick", true)
	-- show() keeps focus on repeated clicks; focus() would toggle it away.
	require("sidekick.cli").show({
		focus = true,
		filter = { name = "codex", session = target.session, attached = true },
	})
end

return {
	"folke/sidekick.nvim",
	lazy = false,
	keys = {
		-- {
		-- 	"<S-Tab>",
		-- 	function()
		-- 		if not require("sidekick").nes_jump_or_apply() then
		-- 			return "<S-Tab>"
		-- 		end
		-- 	end,
		-- 	mode = "i",
		-- 	expr = true,
		-- 	desc = "Go to/apply next edit suggestion",
		-- },
		{
			"<C-.>",
			function()
				require("user.lib.sidebars").open("sidekick", true)
				require("sidekick.cli").focus("codex")
			end,
			mode = { "n", "t", "i" },
			desc = "Focus Codex",
		},
		{
			"<leader>aa",
			function()
				require("user.lib.sidebars").toggle("sidekick")
			end,
			desc = "Toggle Codex",
		},
		{
			"<leader>a?",
			function()
				require("sidekick.cli").select({ filter = { name = "codex" } })
			end,
			desc = "Select Codex session",
		},
		{
			"<leader>ad",
			function()
				require("sidekick.cli").close("codex")
			end,
			desc = "Detach a Codex session",
		},
		{
			"<leader>at",
			function()
				require("user.lib.sidebars").open("sidekick", true)
				require("sidekick.cli").send({ name = "codex", msg = "{this}" })
			end,
			mode = { "x", "n" },
			desc = "Send this to Codex",
		},
		{
			"<leader>ac",
			function()
				require("user.lib.sidebars").open("sidekick", true)
				require("sidekick.cli").send({ name = "codex", msg = "{file}" })
			end,
			desc = "Send file to Codex",
		},
		-- {
		-- 	"<D-i>",
		-- 	function()
		-- 		require("user.lib.sidebars").open("sidekick", true)
		-- 		require("sidekick.cli").send({ name = "codex", msg = "{selection}" })
		-- 	end,
		-- 	mode = "x",
		-- 	desc = "Send visual selection to Codex",
		-- },
		{
			"<leader>ap",
			function()
				local cli = require("sidekick.cli")
				cli.prompt(function(_, text)
					if text then
						require("user.lib.sidebars").open("sidekick", true)
						cli.send({ name = "codex", text = text })
					end
				end)
			end,
			mode = { "n", "x" },
			desc = "Select prompt for Codex",
		},
		{
			"<leader>ak",
			function()
				require("sidekick.cli").select({
					filter = { name = "codex", started = true },
					cb = function(state)
						local session = state and state.session
						local name = session and session.mux_session

						if not name then
							vim.notify("No Zellij session found", vim.log.levels.WARN)
							return
						end

						Snacks.picker.util.confirm(("Kill Codex session in %s?"):format(session.cwd), function()
							vim.system({ "zellij", "kill-session", name })
						end)
					end,
				})
			end,
			desc = "Kill Codex session",
		},
	},
	opts = {
		cli = {
			tools = {
				codex = {
					cmd = { vim.fn.expand("~/.codex/bin/codex-terminal-filter") },
					is_proc = "\\<codex\\>\\|\\<codex-terminal-filter\\>",
				},
			},
			prompts = {
				diagnostics = "{diagnostics}",
				diagnostics_all = "{diagnostics_all}",
			},
			win = {
				wo = {
					winfixbuf = true,
				},
				keys = {
					hide_n = false,
					scroll_down = { "<C-d>", "<C-d>", mode = "n", desc = "Scroll down half a page" },
					scroll_up = { "<C-u>", "<C-u>", mode = "n", desc = "Scroll up half a page" },
					-- nav_right = {
					-- 	"<C-l>",
					-- 	function() end,
					-- 	mode = "t",
					-- 	desc = "Ignore Ctrl-L in Sidekick terminal", -- codex clear chat is annoying and i dont need it
					-- },
				},
			},
			mux = {
				backend = "zellij",
				enabled = true,
			},
		},
		nes = {
			enabled = false,
		},
	},
	config = function(_, opts)
		require("sidekick").setup(opts)
		register_citation_click()
		register_terminal_refresh()
		vim.api.nvim_create_user_command("CodexNotifyFocus", focus_codex, {
			nargs = 1,
			desc = "Focus the existing Neogurt Codex terminal named by a notification target",
		})

		local group = vim.api.nvim_create_augroup("UserSidekickRendezvous", { clear = true })
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = "SidekickCliAttach",
			callback = register_codex_host,
		})
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = "SidekickCliDetach",
			callback = remove_codex_host,
		})
		vim.api.nvim_create_autocmd("VimLeavePre", {
			group = group,
			callback = remove_owned_hosts,
		})
	end,
}
