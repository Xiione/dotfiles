return {
	"luukvbaal/statuscol.nvim",
	event = "VeryLazy",
	opts = function()
		local builtin = require("statuscol.builtin")

		--[[
		local guide = require("user.cfg.icons").ui.wrap_guide
		local wrap_marker = "%=%#NonText#" .. guide.vertical .. "%*"
		local wrap_end = "%=%#NonText#" .. guide.corner .. "%*"

		local function format_line_number(args, segment)
			local is_current = args.relnum == 0
			if args.empty or args.virtnum < 0 or not args.rnu or not vim.wo[args.win].wrap then
				return builtin.lnumfunc(args, segment)
			end
			if not is_current and args.virtnum == 0 then
				return builtin.lnumfunc(args, segment)
			end

			local row = args.lnum - 1
			local height = vim.api.nvim_win_text_height(args.win, { start_row = row, end_row = row })
			local last = height.all - height.fill - 1
			if not is_current then
				return args.virtnum == last and wrap_end or wrap_marker
			end

			if args.virtnum == math.floor(last / 2) then
				return builtin.lnumfunc(vim.tbl_extend("force", args, { virtnum = 0 }), segment)
			end
			return "%="
		end
		]]

		local function middle_row(args)
			local row = args.lnum - 1
			local height = vim.api.nvim_win_text_height(args.win, { start_row = row, end_row = row })
			return math.floor((height.all - height.fill - 1) / 2)
		end

		local function diagnostic_row(args, diagnostic)
			local start = vim.fn.screenpos(args.win, args.lnum, 1).row
			local target = vim.fn.screenpos(args.win, args.lnum, diagnostic.col + 1).row
			if start > 0 and target >= start then
				return target - start
			end

			local row = args.lnum - 1
			local column = vim.fn.virtcol({ args.lnum, diagnostic.col + 1 }, true, args.win)[1]
			local height = vim.api.nvim_win_text_height(args.win, {
				start_row = row,
				end_row = row,
				start_vcol = 0,
				end_vcol = column,
			})
			return math.max(0, height.all - 1)
		end

		local function line_signs(args)
			local row = args.lnum - 1
			return vim.api.nvim_buf_get_extmarks(args.buf, -1, { row, 0 }, { row, -1 }, {
				type = "sign",
				details = true,
			})
		end

		local function diagnostic_on_row(args, sign, diagnostics, default)
			local matched = false
			for _, diagnostic in ipairs(diagnostics) do
				local namespace = vim.diagnostic.get_namespace(diagnostic.namespace)
				local severity = vim.diagnostic.severity[diagnostic.severity]:lower():gsub("^%l", string.upper)
				-- Sign extmarks use column zero. Match the diagnostic handler's sign
				-- namespace and severity to recover the source column.
				if
					namespace.user_data
					and namespace.user_data.sign_ns == sign.ns_id
					and sign.sign_hl_group == "DiagnosticSign" .. severity
				then
					matched = true
					if diagnostic_row(args, diagnostic) == args.virtnum then
						return true
					end
				end
			end
			return not matched and default
		end

		local function format_sign_column(args)
			local window = vim.wo[args.win]
			if args.empty or args.virtnum < 0 or not window.wrap or window.signcolumn ~= "yes" then
				return "%s"
			end

			local signs = line_signs(args)
			if #signs == 0 then
				return "%s"
			end
			if args.virtnum == 0 then
				local row = args.lnum - 1
				local height = vim.api.nvim_win_text_height(args.win, { start_row = row, end_row = row })
				if height.all - height.fill <= 1 then
					return "%s"
				end
			end

			local sign_row = args.rnu and args.relnum == 0 and middle_row(args) or 0
			local namespaces = vim.api.nvim_get_namespaces()
			local diagnostics
			local selected
			for _, mark in ipairs(signs) do
				local sign = mark[4]
				local is_git = sign.ns_id == namespaces.gitsigns_signs_
					or sign.ns_id == namespaces.gitsigns_signs_staged
				if sign.sign_text and (not selected or sign.priority > selected.priority) then
					local show = is_git or args.virtnum == sign_row
					if (sign.sign_hl_group or ""):match("^DiagnosticSign") then
						diagnostics = diagnostics or vim.diagnostic.get(args.buf, { lnum = args.lnum - 1 })
						show = diagnostic_on_row(args, sign, diagnostics, show)
					end
					if show then
						selected = sign
					end
				end
			end

			local background = args.cul and args.relnum == 0 and "CursorLineSign" or "SignColumn"
			local text = selected and vim.trim(selected.sign_text) or ""
			local padding = "%#" .. background .. "#" .. (" "):rep(2 - vim.fn.strdisplaywidth(text)) .. "%*"
			if text == "" then
				return padding
			end
			return "%#" .. (selected.sign_hl_group or background) .. "#" .. text:gsub("%%", "%%%%") .. "%*" .. padding
		end

		local function format_line_number(args, segment)
			if args.empty or args.virtnum < 0 or not args.rnu or not vim.wo[args.win].wrap then
				return builtin.lnumfunc(args, segment)
			end

			if args.relnum == 0 and args.virtnum ~= middle_row(args) then
				return "%="
			end

			return builtin.lnumfunc(vim.tbl_extend("force", args, { virtnum = 0 }), segment)
		end

		return {
			foldfunc = "builtin",
			setopt = true,
			ft_ignore = require("user.lib.sidebars").sidebar_types,
			segments = {
				{ text = { format_sign_column }, click = "v:lua.ScSa" },
				{
					text = { format_line_number, " " },
					condition = { true, builtin.not_empty },
				},
			},
			clickhandlers = {
				FoldClose = builtin.foldclose_click,
				FoldOpen = builtin.foldopen_click,
				FoldOther = builtin.foldother_click,
				["diagnostic.signs"] = builtin.diagnostic_click,
				gitsigns = builtin.gitsigns_click,
			},
		}
	end,
}
