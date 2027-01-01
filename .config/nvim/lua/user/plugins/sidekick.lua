local uv = vim.uv
local citations = require("user.lib.citations")
local rendezvous_dir = vim.fn.stdpath("state") .. "/sidekick/rendezvous"

local citation_suffix_tags = {
	SidekickLocCol = true,
	SidekickLocDelim = true,
	SidekickLocNum = true,
	SidekickLocRow = true,
}

-- convert sidekick `file.ext :L123-L456` to vim `file.ext:123-456`
local function format_vim_citations(text)
	local lines = {}
	for _, line in ipairs(text) do
		local parts, index = {}, 1
		while index <= #line do
			local chunk = line[index]
			parts[#parts + 1] = chunk[1]
			index = index + 1
			if chunk[2] == "SidekickLocFile" then
				local suffix = {}
				-- Only rewrite location chunks attached to this file.
				while line[index] and citation_suffix_tags[line[index][2]] and line[index][1] ~= "@" do
					suffix[#suffix + 1] = line[index][1]
					index = index + 1
				end
				local suffix_text = table.concat(suffix)
				local location = suffix_text:match("^%s*:(.+)$")
				local row, col, end_row, end_col
				if location then
					row, col, end_row, end_col = citations.parse_location(location)
				end
				if row then
					parts[#parts + 1] = ":" .. row .. (col and ":" .. col or "")
					if end_row then
						parts[#parts + 1] = "-" .. end_row .. (end_col and ":" .. end_col or "")
					end
				else
					parts[#parts + 1] = suffix_text
				end
			end
		end
		lines[#lines + 1] = table.concat(parts)
	end
	return table.concat(lines, "\n")
end

local function paste_clipboard(term)
	if term.tool.name == "autolith" and term.job and vim.fn.executable("pngpaste") == 1 then
		local path = vim.fn.tempname() .. ".png"
		local result = vim.system({ "pngpaste", path }, { timeout = 2000 }):wait()
		if result.code == 0 then
			-- Use Autolith's literal paste without relying on bracketed paste passthrough.
			vim.api.nvim_chan_send(term.job, "\22" .. path)
			return
		end
		uv.fs_unlink(path)
	end

	local text = vim.fn.getreg("+")
	if text ~= "" then
		vim.api.nvim_paste(text, true, -1)
	end
end

local function register_citation_click()
	local modes = { "n", "t", "x" }
	for _, key in ipairs({ "<C-LeftMouse>", "<C-M-LeftMouse>" }) do
		vim.keymap.set(modes, key, function()
			return citations.click_citation(key)
		end, { expr = true, desc = "Open Codex file citation" })
	end
	for _, key in ipairs({ "<LeftRelease>", "<C-LeftRelease>", "<M-LeftRelease>", "<C-M-LeftRelease>" }) do
		vim.keymap.set(modes, key, function()
			return citations.release_citation(key)
		end, { expr = true, desc = "Choose window for Codex file citation" })
	end
end

local function register_autolith_keys()
	if not vim.g.neogurt then
		return
	end

	vim.api.nvim_create_autocmd("TermOpen", {
		group = vim.api.nvim_create_augroup("UserSidekickAutolithKeys", { clear = true }),
		callback = function(event)
			local tool = vim.b[event.buf].sidekick_cli
			if not tool or tool.name ~= "autolith" then
				return
			end

			-- Neovim's terminal drops legacy Ctrl-Space (NUL). Send its CSI-u form.
			local function focus_sidebar()
				vim.api.nvim_chan_send(vim.bo[event.buf].channel, "\27[32;5u")
			end
			for _, key in ipairs({ "<C-Space>", "<C-@>" }) do
				vim.keymap.set(
					"t",
					key,
					focus_sidebar,
					{ buffer = event.buf, desc = "Focus Autolith channels sidebar" }
				)
			end

			-- Zellij folds CSI-u Ctrl-J into LF and Shift-Enter into CR.
			-- The xterm modifyOtherKeys forms survive the embedded client.
			vim.keymap.set("t", "<C-j>", function()
				vim.api.nvim_chan_send(vim.bo[event.buf].channel, "\27[27;5;106~")
			end, { buffer = event.buf, desc = "Forward Ctrl-J to Autolith" })
			vim.keymap.set("t", "<S-CR>", function()
				vim.api.nvim_chan_send(vim.bo[event.buf].channel, "\27[27;2;13~")
			end, { buffer = event.buf, desc = "Forward Shift-Enter to Autolith" })
		end,
	})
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

local function rendezvous_session(event)
	local id = event.data and event.data.id
	return type(id) == "string"
			and (id:match("^terminal: (codex [%da-f]+)$") or id:match("^terminal: (autolith [%da-f]+)$"))
		or nil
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

local function register_host(event)
	local session = rendezvous_session(event)
	if not session or vim.v.servername == "" then
		return
	end

	local session_state = require("sidekick.util").get_state(session)
	if not session_state or session_state.tool ~= session:match("^%S+") then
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
		vim.notify("Failed to write Sidekick Neovim rendezvous", vim.log.levels.ERROR)
		return
	end
	local renamed, err = uv.fs_rename(temp_path, path)
	if not renamed then
		uv.fs_unlink(temp_path)
		vim.notify("Failed to publish Sidekick Neovim rendezvous: " .. tostring(err), vim.log.levels.ERROR)
	end
end

local function remove_host(event)
	local session = rendezvous_session(event)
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
		if kind == "file" and (name:match("^codex [%da-f]+%.json$") or name:match("^autolith [%da-f]+%.json$")) then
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

local function toggle_term_from_sidekick()
	local origin = vim.api.nvim_get_current_win()
	local buf = vim.api.nvim_get_current_buf()
	vim.cmd.ToggleTerm()

	local term_win = vim.api.nvim_get_current_win()
	if term_win == origin or vim.bo.filetype ~= "toggleterm" then
		return
	end

	vim.api.nvim_create_autocmd("WinClosed", {
		pattern = tostring(term_win),
		once = true,
		callback = function()
			-- ToggleTerm stops insert mode after closing its window.
			vim.schedule(function()
				if vim.api.nvim_get_current_win() == origin and vim.api.nvim_get_current_buf() == buf then
					vim.cmd.startinsert()
				end
			end)
		end,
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
				require("user.lib.sidebars").open("autolith", true)
				require("sidekick.cli").focus("autolith")
			end,
			mode = { "n", "t", "i" },
			desc = "Focus Autolith",
		},
		{
			"<leader>aa",
			function()
				require("user.lib.sidebars").toggle("autolith")
			end,
			desc = "Toggle Autolith",
		},
		{
			"<leader>aC",
			function()
				require("user.lib.sidebars").toggle("sidekick")
			end,
			desc = "Toggle Codex",
		},
		{
			"<leader>a?",
			function()
				require("sidekick.cli").select({
					filter = { name = "autolith" },
					cb = function(state)
						if state then
							require("user.lib.sidebars").open("autolith", true)
							require("sidekick.cli.state").attach(state, { show = true })
						end
					end,
				})
			end,
			desc = "Select Autolith session",
		},
		{
			"<leader>ad",
			function()
				require("sidekick.cli").close("autolith")
			end,
			desc = "Detach an Autolith session",
		},
		{
			"<leader>at",
			function()
				require("user.lib.sidebars").open("autolith", true)
				require("sidekick.cli").send({ name = "autolith", msg = "{this}" })
			end,
			mode = { "x", "n" },
			desc = "Send this to Autolith",
		},
		{
			"<leader>ac",
			function()
				require("user.lib.sidebars").open("autolith", true)
				require("sidekick.cli").send({ name = "autolith", msg = "{file}" })
			end,
			desc = "Send file to Autolith",
		},
		-- {
		-- 	"<D-i>",
		-- 	function()
		-- 		require("user.lib.sidebars").open("autolith", true)
		-- 		require("sidekick.cli").send({ name = "autolith", msg = "{selection}" })
		-- 	end,
		-- 	mode = "x",
		-- 	desc = "Send visual selection to Autolith",
		-- },
		{
			"<leader>ap",
			function()
				local cli = require("sidekick.cli")
				cli.prompt(function(_, text)
					if text then
						require("user.lib.sidebars").open("autolith", true)
						cli.send({ name = "autolith", text = text })
					end
				end)
			end,
			mode = { "n", "x" },
			desc = "Select prompt for Autolith",
		},
		{
			"<leader>ak",
			function()
				require("sidekick.cli").select({
					filter = { name = "autolith", started = true },
					cb = function(state)
						local session = state and state.session
						local name = session and session.mux_session

						if not name then
							vim.notify("No Zellij session found", vim.log.levels.WARN)
							return
						end

						Snacks.picker.util.confirm(("Kill Autolith session in %s?"):format(session.cwd), function()
							vim.system({ "zellij", "kill-session", name })
						end)
					end,
				})
			end,
			desc = "Kill Autolith session",
		},
	},
	opts = {
		cli = {
			tools = {
				autolith = {
					cmd = { vim.fn.expand("~/.local/bin/autolith") },
					format = format_vim_citations,
				},
				codex = {
					cmd = { vim.fn.expand("~/.codex/bin/codex-terminal-filter") },
					is_proc = "\\<codex\\>\\|\\<codex-terminal-filter\\>",
					format = format_vim_citations,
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
					-- Sidekick serializes tool configs into a buffer variable, so keep the callback here.
					paste_clipboard = { "<D-v>", paste_clipboard, mode = "t", desc = "Paste clipboard" },
					toggleterm = { "<C-]>", toggle_term_from_sidekick, mode = "t", desc = "Toggle Terminal" },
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
		register_autolith_keys()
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
			callback = register_host,
		})
		vim.api.nvim_create_autocmd("User", {
			group = group,
			pattern = "SidekickCliDetach",
			callback = remove_host,
		})
		vim.api.nvim_create_autocmd("VimLeavePre", {
			group = group,
			callback = remove_owned_hosts,
		})
	end,
}
