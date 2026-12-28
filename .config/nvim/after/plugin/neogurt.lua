-- neogurt
if not vim.g.neogurt then
	return
end

local utils = require("user.lib.utils")
local map = utils.map
local neogurt = require("user.lib.neogurt")
local colors = require("user.cfg.colors")
local icons = require("user.cfg.icons")
local zoxide = require("user.lib.zoxide")

local silent = { silent = true }
local remap = { remap = true }

local function paste_clipboard()
	vim.api.nvim_paste(vim.fn.getreg("+"), true, -1)
end

local function create_session(dir, startup)
	local absolute_dir = vim.fn.fnamemodify(dir, ":p")
	local name = neogurt.session_name(absolute_dir)

	vim.g.neogurt_cmd("session_new", { dir = absolute_dir, name = name })
	require("user.lib.zoxide").add(absolute_dir)
	if startup then
		vim.g.neogurt_cmd("session_kill")
	end
end

-- all modes
local mode = { "", "!", "t", "l" }

vim.g.neogurt_cmd("option_set", {
	titlebar = "none",
	show_title = false,
	blur = 20,
	gamma = 1.7,
	vsync = true,
	fps = 120,

	margin_top = 0,
	margin_bottom = 0,
	margin_left = 0,
	margin_right = 0,

	macos_option_is_meta = "both",
	cursor_idle_time = 10,
	cursor_animate_in_insert_mode = false,
	cursor_animate_in_terminal_mode = false,

	scroll_speed = 1,

	bg_color = tonumber(colors.nord17:sub(2), 16),
	opacity = 1.0,
})

-- sessionizer (create or select session)
-- from wiliam config
local choose_session = function(startup)
	local curr_id = not startup and vim.g.neogurt_cmd("session_info").id or -1
	local session_list = not startup and vim.g.neogurt_cmd("session_list", { sort = "time" }) or {}

	local home = vim.uv.os_homedir()
	local commands = {
		{ "find", home .. "/code", "-mindepth", "0", "-maxdepth", "2", "-type", "d" },
		{ "find", home .. "/Documents", "-mindepth", "0", "-maxdepth", "1", "-type", "d" },
		{ "find", home .. "/figma", "-mindepth", "0", "-maxdepth", "1", "-type", "d" },
		{ "zoxide", "query", "--list" },
	}
	-- Deduplicate directory suggestions independently of existing sessions.
	local seen = {}

	local function add_directory(dir)
		dir = vim.fs.normalize(vim.fn.fnamemodify(dir, ":p"))
		if not seen[dir] then
			seen[dir] = true
			table.insert(session_list, { dir = dir })
		end
	end

	add_directory(home)
	add_directory(home .. "/dotfiles")
	for _, command in ipairs(commands) do
		if vim.fn.executable(command[1]) == 1 then
			local result = vim.system(command, { text = true, stderr = false }):wait()
			for dir in (result.stdout or ""):gmatch("[^\n]+") do
				add_directory(dir)
			end
		end
	end

	local items = {}
	local search_text_by_dir = {}
	for _, session in ipairs(session_list) do
		local dir = vim.fs.normalize(vim.fn.fnamemodify(session.dir, ":p"))
		local path_label = vim.fn.fnamemodify(dir, ":~")
		local label = path_label
		if session.id ~= nil then
			local icon = session.id == curr_id and icons.status.current_session or icons.status.available_session
			label = icon .. " " .. session.name
			if seen[dir] then
				search_text_by_dir[dir] = (search_text_by_dir[dir] or path_label) .. " " .. session.name
			end
		end
		items[#items + 1] = { session = session, dir = dir, label = label }
	end

	-- Same-path entries share a match score, so Snacks keeps them in input order.
	for _, item in ipairs(items) do
		item.text = search_text_by_dir[item.dir] or item.label
	end

	local completed = false
	local picker = Snacks.picker({
		items = items,
		title = not startup and "Select a session" or "Welcome back :)",
		format = function(item)
			return { { item.label } }
		end,
		preview = function()
			return false
		end,
		layout = { preset = "select", preview = false },
		actions = {
			confirm = function(current_picker, item)
				if completed then
					return
				end
				local manual_path = vim.trim(current_picker.input:get())
				completed = true
				current_picker:close()

				if item and item.session then
					if item.session.id ~= nil then
						if item.session.id ~= curr_id then
							vim.g.neogurt_cmd("session_switch", { id = item.session.id })
						end
					else
						create_session(item.session.dir, startup)
						zoxide.add(item.session.dir)
					end
					return
				end

				if manual_path ~= "" then
					create_session(manual_path, startup)
					zoxide.add(manual_path)
				end
			end,
		},
		on_close = function()
			if not completed then
				completed = true
			end
		end,
	})

	return picker
end

-- change font size
map(mode, "<D-=>", "<Cmd>Neogurt font_size_change 1 all=false<CR>")
map(mode, "<D-->", "<Cmd>Neogurt font_size_change -1 all=false<CR>")
map(mode, "<D-0>", "<Cmd>Neogurt font_size_reset all=false<CR>")

-- session mappings
map(mode, "<D-l>", "<Cmd>Neogurt session_prev<CR>")
-- map(mode, "<D-m>", "<Cmd>Neogurt session_select sort=time<CR>")
map(mode, "<D-S-r>", "<Cmd>Neogurt session_restart cmd=qa curr_dir=true<CR>")

-- neogurt doesn't intercept CMD-v
map({ "n", "v" }, "<D-v>", '"+p', silent)
map({ "i", "c" }, "<D-v>", paste_clipboard, silent)
map("t", "<D-v>", "<C-\\><C-n><D-v>i", remap)

-- whatever
map(mode, "<D-s>", function()
	choose_session(false)
end)
map(mode, "<D-m>", function()
	choose_session(false)
end)

vim.g.neogurt_startup = function()
	choose_session(true)
end

vim.g.neogurt_on_quit = function()
	local cmd = vim.g.neogurt_cmd
	local sessions = cmd("session_list")
	local current = cmd("session_info")
	if not sessions or not current then
		return false
	end

	for _, session in ipairs(sessions) do
		if session.id ~= current.id then
			if cmd("session_vim_cmd", { id = session.id, cmd = "qa" }) == nil then
				vim.notify(("Session %d (%s) failed to quit"):format(session.id, session.name), vim.log.levels.WARN)
				return false
			end
		end
	end

	-- quit the session running this callback last because a successful :qa disconnects it
	return cmd("session_vim_cmd", { id = current.id, cmd = "qa" }) ~= nil
end

-- kitty and etc usually set this
vim.env.COLORTERM = "truecolor"
