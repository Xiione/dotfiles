local utils = require("user.lib.utils")
local icons = require("user.cfg.icons")

local function install_help_border()
	local loaded, help = pcall(require, "nvim-tree.help")
	if not loaded or type(help.toggle) ~= "function" or help._user_solid_border then
		return
	end

	local function apply_help_border()
		if not help.winnr or not vim.api.nvim_win_is_valid(help.winnr) then
			return
		end
		vim.api.nvim_win_set_config(help.winnr, { border = "solid" })

		-- The sort mapping recreates the help float with its hardcoded border.
		if vim.api.nvim_get_current_win() ~= help.winnr then
			return
		end
		local sort_mapping = vim.fn.maparg("s", "n", false, true)
		local toggle_sort = sort_mapping.callback
		if sort_mapping.buffer == 1 and type(toggle_sort) == "function" then
			sort_mapping.callback = function()
				toggle_sort()
				apply_help_border()
			end
			vim.fn.mapset(sort_mapping)
		end
	end

	-- The help float has no border option and opens with autocommands suppressed.
	local toggle_help = help.toggle
	function help.toggle()
		toggle_help()
		apply_help_border()
	end
	help._user_solid_border = true
end

local function send_nodes_to_autolith(nodes)
	if #nodes == 0 then
		return
	end

	local location = require("sidekick.cli.context.location")
	local cwd = require("sidekick.cli.context").ctx().cwd
	local line = { { " " } }
	for _, node in ipairs(nodes) do
		vim.list_extend(line, location.get({ name = node.absolute_path, cwd = cwd }, { kind = "file" })[1])
		line[#line + 1] = { " " }
	end

	require("user.lib.sidebars").open("autolith", true)
	require("nvim-tree.api").marks.clear()
	require("sidekick.cli").send({ name = "autolith", text = { line } })
end

local function open_pdf_in_sioyek()
	local node = require("nvim-tree.api").tree.get_node_under_cursor()
	if not node or node.type ~= "file" or node.extension:lower() ~= "pdf" then
		return
	end

	if vim.fn.executable("sioyek") ~= 1 then
		vim.notify("Sioyek is not installed", vim.log.levels.WARN)
		return
	end

	local ok, job = pcall(vim.fn.jobstart, { "sioyek", node.absolute_path }, { detach = true })
	if not ok or job <= 0 then
		vim.notify("Could not open PDF in Sioyek", vim.log.levels.ERROR)
	end
end

-- https://github.com/nvim-tree/nvim-tree.lua/wiki/Recipes#sorting-files-naturally-respecting-numbers-within-files-names
local function natural_cmp(left, right)
	left = left.name:lower()
	right = right.name:lower()

	if left == right then
		return false
	end

	for i = 1, math.max(string.len(left), string.len(right)), 1 do
		local l = string.sub(left, i, -1)
		local r = string.sub(right, i, -1)

		if type(tonumber(string.sub(l, 1, 1))) == "number" and type(tonumber(string.sub(r, 1, 1))) == "number" then
			local l_number = tonumber(string.match(l, "^[0-9]+"))
			local r_number = tonumber(string.match(r, "^[0-9]+"))

			if l_number ~= r_number then
				return l_number < r_number
			end
		elseif string.sub(l, 1, 1) ~= string.sub(r, 1, 1) then
			return l < r
		end
	end
end

return {
	"nvim-tree/nvim-tree.lua",
	lazy = false,
	dependencies = { "nvim-tree/nvim-web-devicons" },
	keys = {
		{
			"<leader>e",
			function()
				require("user.lib.sidebars").toggle("nvimtree")
			end,
			desc = "Toggle file tree",
		},
	},
	opts = {
		disable_netrw = true,
		update_focused_file = {
			enable = true,
			update_root = false,
			-- ignore_list = {"help"}
		},
		sync_root_with_cwd = true,
		actions = {
			open_file = {
				window_picker = {
					picker = function()
						local picker = require("user.lib.window_picker")
						local win = picker.pick_edit_window()
						if win == 0 then
							vim.cmd("belowright vnew")
							return vim.api.nvim_get_current_win()
						end
						return win
					end,
				},
			},
			file_popup = {
				open_win_config = {
					border = utils.window_border,
				},
			},
		},
		renderer = {
			root_folder_modifier = ":~",
			icons = {
				web_devicons = {
					file = {
						enable = true,
						color = true,
					},
					folder = {
						enable = false,
						color = true,
					},
				},
				git_placement = "after",
				show = {
					file = true,
					folder = true,
					folder_arrow = false,
					git = true,
					modified = true,
				},
				glyphs = {
					default = "",
					symlink = "",
					folder = {
						default = "",
						open = "",
						empty = "",
						empty_open = "",
						symlink = "",
						symlink_open = "",
					},
					git = {
						unstaged = icons.git.unstaged,
						staged = icons.git.staged,
						unmerged = icons.git.unmerged,
						renamed = icons.git.renamed,
						untracked = icons.git.untracked,
						deleted = icons.git.deleted,
						ignored = icons.git.ignored,
					},
				},
			},
			indent_width = 2,
			indent_markers = {
				enable = true,
				inline_arrows = false,
				icons = {
					corner = "└",
					edge = "│",
					item = "│",
					bottom = "─",
					none = " ",
				},
			},
			group_empty = true,
		},
		diagnostics = {
			enable = true,
			show_on_dirs = false,
			icons = {
				hint = icons.diagnostic.hint,
				info = icons.diagnostic.info,
				warning = icons.diagnostic.warn,
				error = icons.diagnostic.error,
			},
		},
		experimental = {
			git_async_load = true,
		},
		on_attach = function(bufnr)
			local api = require("nvim-tree.api")

			local function opts(desc)
				return { desc = "nvim-tree: " .. desc, buffer = bufnr, noremap = true, silent = true, nowait = true }
			end

			vim.keymap.set("n", "<C-e>", api.node.open.replace_tree_buffer, opts("Open: In Place"))
			vim.keymap.set("n", "<C-k>", api.node.show_info_popup, opts("Info"))
			vim.keymap.set("n", "<C-r>", api.fs.rename_sub, opts("Rename: Omit Filename"))
			vim.keymap.set("n", "<C-t>", api.node.open.tab, opts("Open: New Tab"))
			vim.keymap.set("n", "<C-v>", api.node.open.vertical, opts("Open: Vertical Split"))
			vim.keymap.set("n", "<C-x>", api.node.open.horizontal, opts("Open: Horizontal Split"))
			vim.keymap.set("n", "<BS>", api.node.navigate.parent_close, opts("Close Directory"))
			vim.keymap.set("n", "<CR>", api.node.open.edit, opts("Open"))
			vim.keymap.set("n", "<Tab>", api.node.open.preview, opts("Open Preview"))
			vim.keymap.set("n", ">", api.node.navigate.sibling.next, opts("Next Sibling"))
			vim.keymap.set("n", "<", api.node.navigate.sibling.prev, opts("Previous Sibling"))
			vim.keymap.set("n", ".", api.node.run.cmd, opts("Run Command"))
			vim.keymap.set("n", "-", api.tree.change_root_to_parent, opts("Up"))
			vim.keymap.set("n", "<leader>ac", function()
				send_nodes_to_autolith({ api.tree.get_node_under_cursor() })
			end, opts("Send Node to Autolith"))
			vim.keymap.set({ "n", "x" }, "<leader>at", function()
				local nodes = api.marks.list()
				send_nodes_to_autolith(#nodes > 0 and nodes or { api.tree.get_node_under_cursor() })
			end, opts("Send Bookmarks or Current Node to Autolith"))
			vim.keymap.set("n", "a", api.fs.create, opts("Create"))
			vim.keymap.set("n", "bmv", api.marks.bulk.move, opts("Move Bookmarked"))
			vim.keymap.set("n", "B", api.tree.toggle_no_buffer_filter, opts("Toggle No Buffer"))
			vim.keymap.set("n", "c", api.fs.copy.node, opts("Copy"))
			vim.keymap.set("n", "C", api.tree.toggle_git_clean_filter, opts("Toggle Git Clean"))
			vim.keymap.set("n", "[c", api.node.navigate.git.prev, opts("Prev Git"))
			vim.keymap.set("n", "]c", api.node.navigate.git.next, opts("Next Git"))
			vim.keymap.set("n", "d", api.fs.trash, opts("Trash"))
			vim.keymap.set("n", "E", api.tree.expand_all, opts("Expand All"))
			vim.keymap.set("n", "e", api.fs.rename_basename, opts("Rename: Basename"))
			vim.keymap.set("n", "]e", api.node.navigate.diagnostics.next, opts("Next Diagnostic"))
			vim.keymap.set("n", "[e", api.node.navigate.diagnostics.prev, opts("Prev Diagnostic"))
			vim.keymap.set("n", "F", api.live_filter.clear, opts("Clean Filter"))
			vim.keymap.set("n", "f", api.live_filter.start, opts("Filter"))
			vim.keymap.set("n", "g?", api.tree.toggle_help, opts("Help"))
			vim.keymap.set("n", "H", api.tree.toggle_hidden_filter, opts("Toggle Dotfiles"))
			vim.keymap.set("n", "I", api.tree.toggle_gitignore_filter, opts("Toggle Git Ignore"))
			vim.keymap.set("n", "J", api.node.navigate.sibling.last, opts("Last Sibling"))
			vim.keymap.set("n", "K", api.node.navigate.sibling.first, opts("First Sibling"))
			vim.keymap.set("n", "m", api.marks.toggle, opts("Toggle Bookmark"))
			vim.keymap.set("n", "o", api.node.open.edit, opts("Open"))
			vim.keymap.set("n", "O", api.node.open.no_window_picker, opts("Open: No Window Picker"))
			vim.keymap.set("n", "p", api.fs.paste, opts("Paste"))
			vim.keymap.set("n", "P", api.node.navigate.parent, opts("Parent Directory"))
			vim.keymap.set("n", "q", api.tree.close, opts("Close"))
			vim.keymap.set("n", "r", api.fs.rename, opts("Rename"))
			vim.keymap.set("n", "R", api.tree.reload, opts("Refresh"))
			vim.keymap.set("n", "s", api.node.run.system, opts("Run System"))
			vim.keymap.set("n", "S", open_pdf_in_sioyek, opts("Open PDF in Sioyek"))
			vim.keymap.set("n", "U", api.tree.toggle_custom_filter, opts("Toggle Hidden"))
			vim.keymap.set("n", "W", api.tree.collapse_all, opts("Collapse"))
			vim.keymap.set("n", "x", api.fs.cut, opts("Cut"))

			vim.keymap.set("n", "yn", api.fs.copy.filename, opts("Copy Name"))
			vim.keymap.set("n", "yp", api.fs.copy.relative_path, opts("Copy Relative Path"))
			vim.keymap.set("n", "yP", api.fs.copy.absolute_path, opts("Copy Absolute Path"))

			vim.keymap.set("n", "l", api.node.open.edit, opts("Open"))
			vim.keymap.set("n", ".", api.tree.change_root_to_node, opts("CD"))
			vim.keymap.set("n", "h", api.node.navigate.parent, opts("Navigate to Parent"))
			vim.keymap.set("n", "K", api.node.show_info_popup, opts("Info"))
		end,
		view = {
			width = 40,
			side = "left",
			signcolumn = "yes",
			float = { open_win_config = { border = "solid" } },
			-- mappings = {
			--     list = {
			--         { key = "l", cb = tree_cb("edit") },
			--         { key = ".", cb = tree_cb("cd") },
			--         { key = "h", cb = tree_cb("close_node") },
			--         { key = "v", cb = tree_cb("vsplit") },
			--         { key = "K", cb = tree_cb("toggle_file_info") },
			--     },
			-- },
		},
		sort_by = function(nodes)
			table.sort(nodes, natural_cmp)
		end,
	},
	config = function(_, opts)
		require("nvim-tree").setup(opts)
		install_help_border()

		local events = require("nvim-tree.api").events
		if rawget(events, "_user_snacks_rename_subscribed") then
			return
		end
		rawset(events, "_user_snacks_rename_subscribed", true)

		events.subscribe(events.Event.NodeRenamed, function(rename)
			Snacks.rename.on_rename_file(rename.old_name, rename.new_name)
		end)
	end,
}
