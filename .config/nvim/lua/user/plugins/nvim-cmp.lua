return {
	"hrsh7th/nvim-cmp",
	event = {
		"InsertEnter",
		"CmdlineEnter",
	},
	dependencies = {
		"luckasRanarison/tailwind-tools.nvim",
		"onsails/lspkind-nvim",
		"hrsh7th/cmp-buffer",
		"f3fora/cmp-spell",
		"hrsh7th/cmp-path",
		"saadparwaiz1/cmp_luasnip",
		"hrsh7th/cmp-nvim-lsp",
		"hrsh7th/cmp-nvim-lua",
		"hrsh7th/cmp-cmdline",
		"hrsh7th/cmp-nvim-lsp-signature-help",
		"micangl/cmp-vimtex",
	},
	config = function()
		local cmp = require("cmp")
		local cmp_types = require("cmp.types")
		local context = require("cmp.config.context")
		cmp.register_source("math_buffer", require("user.lib.cmp_math").new())
		local luasnip = require("luasnip")
		local lspkind = require("lspkind")
		local sidebars = require("user.lib.sidebars")
		local icons = require("user.cfg.icons")
		local buffer = require("cmp_buffer")
		cmp.register_source("visible_buffer", buffer.new())
		local compare = cmp.config.compare
		local function has_change(entry, ctx)
			local input = ctx.cursor_before_line:sub(entry.offset)
			return entry.word ~= input
		end

		local format = lspkind.cmp_format({
			mode = "symbol",
			maxwidth = { menu = 50, abbr = 50 },
			ellipsis_char = "...",
			show_labelDetails = true,
		})

		cmp.setup({
			enabled = true,
			snippet = {
				expand = function(args)
					luasnip.lsp_expand(args.body)
				end,
			},
			mapping = cmp.mapping.preset.insert({
				["<C-k>"] = cmp.mapping(
					cmp.mapping.select_prev_item({ behavior = cmp.SelectBehavior.Select }),
					{ "i" }
				),
				["<C-j>"] = cmp.mapping(
					cmp.mapping.select_next_item({ behavior = cmp.SelectBehavior.Select }),
					{ "i" }
				),
				["<C-u>"] = cmp.mapping(cmp.mapping.scroll_docs(-1), { "i", "c" }),
				["<C-d>"] = cmp.mapping(cmp.mapping.scroll_docs(1), { "i", "c" }),
				["<C-Space>"] = cmp.mapping(cmp.mapping.complete(), { "i", "c" }),
				["<C-c>"] = cmp.mapping(cmp.mapping.abort(), { "i", "c" }),
				["<C-f>"] = cmp.mapping(cmp.mapping.confirm({ select = true }), { "i", "c" }),
				["<CR>"] = cmp.mapping(cmp.mapping.confirm({ select = true }), { "i" }),
				["<Tab>"] = cmp.mapping(function(fallback)
					if luasnip.expand_or_locally_jumpable() then
						luasnip.expand_or_jump()
					else
						fallback()
					end
				end, { "i", "s" }),
				["<S-Tab>"] = cmp.mapping(function(fallback)
					if luasnip.jumpable(-1) then
						luasnip.jump(-1)
					else
						fallback()
					end
				end, { "i", "s" }),
			}),
			formatting = {
				fields = { "icon", "abbr", "menu" },
				format = function(entry, item)
					item = format(entry, item)
					if entry.source.name == "visible_buffer" then
						item.icon = icons.completion.visible_buffer
					elseif entry.source.name == "spell" then
						item.icon = icons.completion.spell
					elseif entry.source.name == "nvim_lsp_signature_help" then
						item.icon = ""
					end
					return item
				end,
			},
			sources = {
				{ name = "nvim_lsp_signature_help" },
				{ name = "nvim_lsp" },
				{ name = "lazydev" },
				{ name = "nvim_lua", group_index = 1 },
				{ name = "vimtex" },
				{ name = "math_buffer" },
				{ name = "path" },
				{ name = "luasnip" },
				{
					name = "spell",
					option = {
						keep_all_entries = true,
						enable_in_context = function()
							return vim.wo.spell
								and (vim.bo.filetype == "text" or context.in_treesitter_capture("spell"))
						end,
					},
				},
				{
					name = "buffer",
					group_index = 1,
					entry_filter = has_change,
					option = {
						get_bufnrs = function()
							local ft = vim.bo.filetype
							return (sidebars.sidebar_types_set[ft] == nil or ft == "sidekick_terminal")
									and { vim.api.nvim_get_current_buf() }
								or {}
						end,
					},
				},
				{
					name = "visible_buffer",
					group_index = 1,
					entry_filter = function(entry, ctx)
						if not has_change(entry, ctx) then
							return false
						end
						local current = buffer.buffers[entry.context.bufnr]
						if current then
							for _, words in ipairs(current:get_words()) do
								if words[entry.completion_item.label] then
									return false
								end
							end
						end
						return true
					end,
					option = {
						get_bufnrs = function()
							local bufs = {}
							for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
								local buf = vim.api.nvim_win_get_buf(win)
								local ft = vim.bo[buf].filetype
								if
									buf ~= vim.api.nvim_get_current_buf()
									and (sidebars.sidebar_types_set[ft] == nil or ft == "sidekick_terminal")
								then
									bufs[buf] = true
								end
							end
							return vim.tbl_keys(bufs)
						end,
					},
				},
			},
			sorting = {
				comparators = {
					compare.offset,
					compare.exact,
					compare.score,
					compare.recently_used,
					function(...)
						return buffer:compare_locality(...)
					end,
					compare.kind,
					compare.sort_text,
					compare.length,
					compare.order,
				},
			},
			confirmation = {
				default_behavior = cmp.ConfirmBehavior.Replace,
			},
			window = {
				completion = {
					border = "none",
					winhighlight = sidebars.sidebar_winhl({ cursorline = "PmenuSel" }),
					side_padding = 1,
					col_offset = -2,
				},
				documentation = {
					border = "solid",
					winhighlight = sidebars.float_winhl .. ",MarkdownError:none,luaParenError:none,texError:none",
					max_width = 40,
					max_height = 15,
				},
			},
			experimental = {
				ghost_text = false,
			},
			completion = {
				completeopt = "menu,menuone,noinsert",
			},
			performance = {
				throttle = 0,
			},
		})

		cmp.setup.filetype({ "snacks_input", "snacks_picker_input" }, {
			mapping = {
				["<Tab>"] = cmp.mapping(function(fallback)
					if cmp.visible() then
						cmp.confirm({ select = true })
					else
						fallback()
					end
				end, { "i" }),
				["<S-Tab>"] = cmp.mapping(function(fallback)
					if cmp.visible() then
						cmp.select_prev_item()
					else
						fallback()
					end
				end, { "i" }),
				["<CR>"] = cmp.mapping(function(fallback)
					if cmp.visible() then
						cmp.abort()
					end
					fallback()
				end, { "i" }),
			},
			sources = {
				{
					name = "path",
					entry_filter = function(entry)
						return entry:get_kind() == cmp_types.lsp.CompletionItemKind.Folder
					end,
				},
			},
		})

		local function trim_cmdline_text(text, max_width)
			if vim.fn.strdisplaywidth(text) <= max_width then
				return text
			end

			return vim.fn.strcharpart(text, 0, max_width - 3) .. "..."
		end

		local format_colon_cmdline_kind = lspkind.cmp_format({
			mode = "symbol",
			maxwidth = {
				menu = 50,
				abbr = 90,
			},
			ellipsis_char = "...",
		})

		local function format_colon_cmdline_item(entry, vim_item)
			vim_item = format_colon_cmdline_kind(entry, vim_item)
			vim_item.abbr = trim_cmdline_text(vim_item.abbr or "", 90)

			return vim_item
		end

		local cmdline_opts = {
			view = {
				entries = {
					name = "custom",
					selection_order = "top_down",
					follow_cursor = false,
				},
			},
			completion = {
				completeopt = "menu,menuone,noselect",
			},
			formatting = {
				fields = { "abbr", "menu" },
			},
		}

		local cmdline_mappings = {
			["<C-j>"] = { c = cmp.mapping.select_next_item() },
			["<C-k>"] = { c = cmp.mapping.select_prev_item() },
		}

		local colon_cmdline_opts = vim.tbl_extend("force", cmdline_opts, {
			formatting = {
				fields = { "abbr", "icon", "menu" },
				format = format_colon_cmdline_item,
			},
		})

		cmp.setup.cmdline(
			{ "/", "?" },
			vim.tbl_extend("force", {
				mapping = cmp.mapping.preset.cmdline(cmdline_mappings),
				sources = {
					{ name = "buffer", entry_filter = has_change },
				},
			}, cmdline_opts)
		)

		cmp.setup.cmdline(
			":",
			vim.tbl_extend("force", {
				mapping = cmp.mapping.preset.cmdline(cmdline_mappings),
				sources = cmp.config.sources({
					{ name = "path" },
				}, {
					{
						name = "cmdline",
						option = {
							ignore_cmds = { "Man", "!" },
						},
					},
				}),
				matching = { disallow_symbol_nonprefix_matching = false },
			}, colon_cmdline_opts)
		)
	end,
}
