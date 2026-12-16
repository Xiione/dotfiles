local uv = vim.uv
local rendezvous_dir = vim.fn.stdpath("state") .. "/sidekick/rendezvous"
local citation_click_ns = vim.api.nvim_create_namespace("UserSidekickCitationClick")
local citation_wrap_limit = 7

local citation_suffix_tags = {
	SidekickLocCol = true,
	SidekickLocDelim = true,
	SidekickLocNum = true,
	SidekickLocRow = true,
}

-- convert `file.ext :L123-L456` to `file.ext:123-456`
local function format_codex_citations(text)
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
				local location = table.concat(suffix)
				local same_line = location:match("^%s*:L(%d+):C%d+%-C%d+$")
				if same_line then
					location = location:gsub("%-C", "-" .. same_line .. ":C", 1)
				end
				parts[#parts + 1] = location:gsub("^%s*:L", ":"):gsub(":C", ":"):gsub("%-L", "-")
			end
		end
		lines[#lines + 1] = table.concat(parts)
	end
	return table.concat(lines, "\n")
end

local function parse_citation_position(position, is_labeled)
	if is_labeled then
		local line, column = position:match("^L(%d+):C(%d+)$")
		return tonumber(line or position:match("^L(%d+)$")), tonumber(column)
	end
	local line, column = position:match("^(%d+):?(%d*)$")
	return tonumber(line), tonumber(column)
end

local function resolve_citation_path(path, cwd)
	if vim.startswith(path, "~/") then
		path = vim.fs.joinpath(uv.os_homedir(), path:sub(3))
	elseif not vim.startswith(path, "/") then
		path = vim.fs.joinpath(cwd, path)
	end

	local stat = uv.fs_stat(path)
	if stat and stat.type == "file" then
		return path
	end
end

local function resolve_citation(citation, cwd, first_byte)
	local quoted = citation:match("^%s*`(.*)`%s*$")
	if quoted then
		first_byte = first_byte + #citation:match("^%s*`")
		citation = quoted
	end
	first_byte = first_byte + #citation:match("^%s*")
	citation = vim.trim(citation)
	if citation:find("://", 1, true) then
		return
	end

	local path, location = citation:match("^(.-)%s*:(L?%d[%d:CL–%-]*)$")
	local line, column, end_line, end_column
	if location then
		location = location:gsub("–", "-")
		local is_labeled = vim.startswith(location, "L")
		local range_start, range_end = location:match("^([^%-]+)%-([^%-]+)$")
		line, column = parse_citation_position(range_start or location, is_labeled)
		if range_end then
			end_line, end_column = parse_citation_position(range_end, is_labeled)
			if is_labeled and not end_line then
				end_column = tonumber(range_end:match("^C(%d+)$"))
				end_line = end_column and line
			end
		end
		if not line or (range_end and not end_line) then
			path, line, column, end_line, end_column = nil, nil, nil, nil, nil
		end
	end
	path = path or citation
	if path:find("%c") then
		return
	end
	local resolved_path = resolve_citation_path(path, cwd)
	if not resolved_path and vim.startswith(path, "@") then
		resolved_path = resolve_citation_path(path:sub(2), cwd)
	end

	if resolved_path then
		return {
			path = resolved_path,
			line = line or 1,
			column = column,
			end_line = end_line,
			end_column = end_column,
			first_byte = first_byte,
			after_byte = first_byte + #citation,
		}
	end
end

local function find_delimited_citation(text, column, cwd)
	for _, pattern in ipairs({ "()(%b())()", "()(`[^`]+`)()" }) do
		for first, target, after in text:gmatch(pattern) do
			if first <= column and column < after then
				local citation = resolve_citation(target:sub(2, -2), cwd, first + 1)
				if citation then
					return citation
				end
			end
		end
	end
end

local function find_located_citation(text, column, cwd)
	for locator, after in text:gmatch("():L?%d[%d:CL–%-]*()") do
		if column < after and (after > #text or text:sub(after, after):match("[%s%)%]>,.;`]")) then
			-- Try starts at word boundaries so bare paths can include literal spaces.
			local prefix = text:sub(1, locator - 1):match("[^%(%)[%]<>`]*$") or ""
			local offset = locator - #prefix - 1
			for first in prefix:gmatch("()[^%s]+") do
				first = offset + first
				if first <= column then
					local citation = resolve_citation(text:sub(first, after - 1), cwd, first)
					if citation then
						return citation
					end
				end
			end
		end
	end
end

local function find_bare_citation(text, column, cwd)
	for first, target, after in text:gmatch("()([^%s%(%)[%]<>`]+)()") do
		if first <= column and column < after then
			local citation = resolve_citation(target, cwd, first)
			local trimmed = target:gsub("[,.;]+$", "")
			return citation or (trimmed ~= target and resolve_citation(trimmed, cwd, first))
		end
	end
end

local function join_citation_rows(rows, top, bottom, clicked, space_mask)
	local joined, offset = rows[top], 0
	for row = top + 1, bottom do
		if space_mask % 2 == 1 then
			joined = joined .. " "
		end
		if row == clicked then
			offset = #joined
		end
		joined = joined .. rows[row]
		space_mask = math.floor(space_mask / 2)
	end
	return joined, offset
end

local function find_diff_path_start(text)
	local branch = text:match("^└%s*()")
	if branch then
		return branch
	end
	-- The terminal filter can replace the leading glyph.
	local verb, rest = text:match("^[^%w]*(%a+)(.*)$")
	if (verb == "Edited" or verb == "Added" or verb == "Deleted") and (rest == "" or rest:match("^%s")) then
		return #text - #rest + #rest:match("^%s*") + 1
	end
end

local function parse_diff_line_number(text)
	-- Codex indents the gutter four cells and displays a space as the context sign.
	return tonumber(text:match("^    %s*(%d+) [ +%-]") or text:match("^    %s*(%d+)%s*$"))
end

local function resolve_diff_citation(header, column, line, cwd)
	local first = find_diff_path_start(header)
	local summary = header:match("()%(%+%d+%s+%-%d+%)$")
	if not first or not summary then
		return
	end
	local path = vim.trim(header:sub(first, summary - 1))
	local after = first + #path
	if column < first or column >= after or path:find("%c") or path:find("://", 1, true) then
		return
	end
	local resolved_path = resolve_citation_path(path, cwd)
	local moved_to = path:match("^.+ → (.+)$") or path:match("^.+  (.+)$")
	if not resolved_path and moved_to then
		resolved_path = resolve_citation_path(moved_to, cwd)
	end
	if resolved_path then
		return { path = resolved_path, line = line, first_byte = first, after_byte = after }
	end
end

local function find_diff_citation(rows, trimmed, clicked, column, cwd)
	local top = clicked
	while
		top > 1
		and trimmed[top] ~= ""
		and not find_diff_path_start(trimmed[top])
		and not parse_diff_line_number(rows[top])
	do
		top = top - 1
	end
	if not find_diff_path_start(trimmed[top]) then
		return
	end

	for bottom = clicked, math.min(#rows - 1, top + citation_wrap_limit) do
		if trimmed[bottom] == "" or (bottom > top and find_diff_path_start(trimmed[bottom])) then
			return
		end
		local line = parse_diff_line_number(rows[bottom + 1])
		if line then
			-- The first displayed gutter differs between the compact and expanded views.
			for space_mask = 0, 2 ^ (bottom - top) - 1 do
				local header, offset = join_citation_rows(trimmed, top, bottom, clicked, space_mask)
				local citation = resolve_diff_citation(header, offset + column, line, cwd)
				if citation then
					return citation, top, bottom, space_mask
				end
			end
			return
		end
	end
end

local function find_clicked_citation(terminal, row, column)
	local start = math.max(0, row - 1 - citation_wrap_limit)
	local rows = vim.api.nvim_buf_get_lines(terminal.buf, start, row + citation_wrap_limit + 1, false)
	local clicked = row - start
	local trimmed = vim.tbl_map(vim.trim, rows)
	local text = trimmed[clicked]
	if not text then
		return
	end
	column = column - #rows[clicked]:match("^%s*")
	if column < 1 or column > #text then
		return
	end

	local function record_source_spans(citation, top, bottom, space_mask)
		citation.spans = {}
		local offset = 0
		for row_index = top, bottom do
			local width = #trimmed[row_index]
			local first_col = math.max(0, citation.first_byte - offset - 1)
			local end_col = math.min(width, citation.after_byte - offset - 1)
			if first_col < end_col then
				local indent = #rows[row_index]:match("^%s*")
				citation.spans[#citation.spans + 1] = {
					row = start + row_index - 1,
					col = indent + first_col,
					end_col = indent + end_col,
					text = rows[row_index],
				}
			end
			offset = offset + width + space_mask % 2
			space_mask = math.floor(space_mask / 2)
		end
		return citation
	end

	local cwd = terminal.cwd
	local diff, top, bottom, space_mask = find_diff_citation(rows, trimmed, clicked, column, cwd)
	if diff then
		return record_source_spans(diff, top, bottom, space_mask)
	end
	local citation = find_delimited_citation(text, column, cwd)
	if citation then
		return record_source_spans(citation, clicked, clicked, 0)
	end
	local located_citation = find_located_citation(text, column, cwd)
	local locator_end = located_citation and located_citation.after_byte
	if located_citation then
		record_source_spans(located_citation, clicked, clicked, 0)
	end
	local bare_citation = find_bare_citation(text, column, cwd)
	if bare_citation then
		record_source_spans(bare_citation, clicked, clicked, 0)
	end

	-- Like visual gx, trim each continuation row before joining it.
	-- Check complete citations before accepting a path-only fragment.
	local first, last = clicked, clicked
	while first > 1 and trimmed[first - 1] ~= "" do
		first = first - 1
	end
	while last < #rows and trimmed[last + 1] ~= "" do
		last = last + 1
	end

	for extra = 1, math.min(citation_wrap_limit, last - first) do
		for top = math.max(first, clicked - extra), math.min(clicked, last - extra) do
			local bottom = top + extra
			local join_count = 2 ^ extra
			local unspaced = table.concat(trimmed, "", top, bottom)
			-- A wrap can drop a space in a filename and split another word mid-token.
			local has_citation_markers = unspaced:find(":L?%d") ~= nil or unspaced:find("[%(`]") ~= nil
			local variants = has_citation_markers and join_count or 2
			for variant = 1, variants do
				local space_mask = variant == 1 and 0 or variant == 2 and join_count - 1 or variant - 2
				local joined, offset = join_citation_rows(trimmed, top, bottom, clicked, space_mask)
				local joined_column = offset + column
				citation = find_delimited_citation(joined, joined_column, cwd)
				if citation then
					return record_source_spans(citation, top, bottom, space_mask)
				end
				local located = find_located_citation(joined, joined_column, cwd)
				if located then
					local last_column = located.after_byte - offset - 1
					local extends_locator = located_citation ~= nil
						and located.path == located_citation.path
						and last_column >= locator_end
						and last_column > #trimmed[clicked]
					if not located_citation or extends_locator then
						located_citation = record_source_spans(located, top, bottom, space_mask)
						locator_end = last_column + 1
					end
				end
				if variant <= 2 and not bare_citation then
					local bare = find_bare_citation(joined, joined_column, cwd)
					if bare then
						bare_citation = record_source_spans(bare, top, bottom, space_mask)
					end
				end
			end
		end
	end
	return located_citation or bare_citation
end

local function flash_citation(buf, spans)
	if not vim.api.nvim_buf_is_loaded(buf) then
		return
	end
	-- The terminal can change between resolving the click and drawing the flash.
	for _, span in ipairs(spans) do
		if vim.api.nvim_buf_get_lines(buf, span.row, span.row + 1, false)[1] ~= span.text then
			return
		end
	end
	local marks = {}
	for _, span in ipairs(spans) do
		marks[#marks + 1] = vim.api.nvim_buf_set_extmark(buf, citation_click_ns, span.row, span.col, {
			end_col = span.end_col,
			hl_group = "SidekickCitationClick",
			priority = vim.hl.priorities.user,
			invalidate = true,
			undo_restore = false,
		})
	end
	local function clear_flash()
		if vim.api.nvim_buf_is_valid(buf) then
			for _, mark in ipairs(marks) do
				vim.api.nvim_buf_del_extmark(buf, citation_click_ns, mark)
			end
		end
	end
	vim.defer_fn(clear_flash, 100)
	return clear_flash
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
	local picker = require("user.lib.window_picker")
	local win = picker.pick_edit_window()
	if not win then
		return false
	end

	vim.cmd.stopinsert()
	local mode = vim.fn.mode()
	if mode == "v" or mode == "V" or mode == "\22" then
		vim.cmd.normal({ bang = true, args = { vim.keycode("<Esc>") } })
	end
	picker.focus_edit_window(win)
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
	return true
end

local open_citation_with_flash = vim.schedule_wrap(function(buf, citation, is_block_click)
	local clear_flash = flash_citation(buf, citation.spans)
	if clear_flash then
		vim.api.nvim__redraw({ buf = buf, valid = true, flush = true })
	end

	local ok, result = pcall(open_citation, citation, is_block_click)
	if ok and result then
		return
	end
	if clear_flash then
		clear_flash()
	end
	if not ok then
		error(result, 0)
	end
end)

local pending_citation

local function click_citation(key)
	pending_citation = nil
	local mouse = vim.fn.getmousepos()
	if mouse.winid == 0 or mouse.line < 1 then
		return key
	end

	local session = vim.w[mouse.winid].sidekick_session_id
	local terminal = session and require("sidekick.cli.terminal").get(session)
	if not terminal or terminal.tool.name ~= "codex" then
		return key
	end

	local citation = find_clicked_citation(terminal, mouse.line, mouse.column)
	if not citation then
		return key
	end

	local is_block_click = key == "<C-M-LeftMouse>"
	if #require("user.lib.window_picker").list_edit_windows() > 1 then
		-- The picker reads one key. Wait until release so it can read the window label.
		pending_citation = { mouse = mouse, buf = terminal.buf, citation = citation, is_block_click = is_block_click }
	else
		open_citation_with_flash(terminal.buf, citation, is_block_click)
	end
	return ""
end

local function release_citation(key)
	local pending = pending_citation
	pending_citation = nil
	if not pending then
		return key
	end

	local mouse = vim.fn.getmousepos()
	if
		mouse.winid == pending.mouse.winid
		and mouse.line == pending.mouse.line
		and mouse.column == pending.mouse.column
		and vim.api.nvim_win_get_buf(mouse.winid) == pending.buf
	then
		open_citation_with_flash(pending.buf, pending.citation, pending.is_block_click)
	end
	return ""
end

local function register_citation_click()
	local modes = { "n", "t", "x" }
	for _, key in ipairs({ "<C-LeftMouse>", "<C-M-LeftMouse>" }) do
		vim.keymap.set(modes, key, function()
			return click_citation(key)
		end, { expr = true, desc = "Open Codex file citation" })
	end
	for _, key in ipairs({ "<LeftRelease>", "<C-LeftRelease>", "<M-LeftRelease>", "<C-M-LeftRelease>" }) do
		vim.keymap.set(modes, key, function()
			return release_citation(key)
		end, { expr = true, desc = "Choose window for Codex file citation" })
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
					format = format_codex_citations,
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
