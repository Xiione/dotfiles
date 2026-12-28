local M = {}

local citation_click_ns = vim.api.nvim_create_namespace("UserCitationClick")
local citation_wrap_limit = 7

local function parse_citation_position(position, is_labeled)
	if is_labeled then
		local line, column = position:match("^L(%d+):?C(%d+)$")
		return tonumber(line or position:match("^L(%d+)$")), tonumber(column)
	end
	local line, column = position:match("^(%d+):?(%d*)$")
	return tonumber(line), tonumber(column)
end

-- Parse location text without a path or a leading ':' or '#'.
function M.parse_location(location)
	location = location:gsub("–", "-")
	local is_labeled = vim.startswith(location, "L")
	local range_start, range_end = location:match("^([^%-]+)%-([^%-]+)$")
	local line, column = parse_citation_position(range_start or location, is_labeled)
	if not line then
		return
	end

	local end_line, end_column
	if range_end then
		end_line, end_column = parse_citation_position(range_end, is_labeled)
		if is_labeled and not end_line then
			end_column = tonumber(range_end:match("^C(%d+)$"))
			end_line = end_column and line
		end
		if not end_line then
			return
		end
	end
	return line, column, end_line, end_column
end

local function resolve_citation_path(path, cwd)
	if vim.startswith(path, "~/") then
		path = vim.fs.joinpath(vim.uv.os_homedir(), path:sub(3))
	elseif not vim.startswith(path, "/") then
		path = vim.fs.joinpath(cwd, path)
	end

	local stat = vim.uv.fs_stat(path)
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
		line, column, end_line, end_column = M.parse_location(location)
		if not line then
			path = nil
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

local function find_selected_citation(buf, row, column, cwd)
	local start = math.max(0, row - 1 - citation_wrap_limit)
	local rows = vim.api.nvim_buf_get_lines(buf, start, row + citation_wrap_limit + 1, false)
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
			hl_group = "CitationClick",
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

-- Called by Autolith with a decoded local path and optional Markdown fragment.
function M.open_file_link(path, fragment)
	vim.schedule(function()
		local cwd = vim.fn.getcwd()
		local resolved_path = resolve_citation_path(path, cwd)
		local citation
		if resolved_path then
			local line, column, end_line, end_column = M.parse_location(fragment)
			citation = {
				path = resolved_path,
				line = line or 1,
				column = column,
				end_line = end_line,
				end_column = end_column,
			}
		elseif fragment == "" then
			-- Interpret a colon suffix only if the literal filename doesn't exist.
			citation = resolve_citation(path, cwd, 1)
		end
		if not citation then
			vim.notify("Citation file not found: " .. path, vim.log.levels.WARN)
			return
		end
		local ok, err = pcall(open_citation, citation, false)
		if not ok then
			vim.notify("Could not open citation: " .. tostring(err), vim.log.levels.ERROR)
		end
	end)
	return 1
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

M.click_citation = function(key)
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

	local citation = find_selected_citation(terminal.buf, mouse.line, mouse.column, terminal.cwd)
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

-- <leader>gf version, no flash
M.key_citation = function()
	local row, col = unpack(vim.api.nvim_win_get_cursor(0))

	-- we take 1-based rather than api 0-based cols
	local citation = find_selected_citation(vim.api.nvim_get_current_buf(), row, col + 1, vim.fn.getcwd())
	if not citation then
		vim.notify("No valid citation found under cursor", vim.log.levels.WARN)
		return
	end

	open_citation(citation, false)
end

M.release_citation = function(key)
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

return M
