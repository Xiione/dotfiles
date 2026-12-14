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

		local function format_line_number(args, segment)
			if args.empty or args.virtnum < 0 or not args.rnu or not vim.wo[args.win].wrap then
				return builtin.lnumfunc(args, segment)
			end

			if args.relnum == 0 then
				local row = args.lnum - 1
				local height = vim.api.nvim_win_text_height(args.win, { start_row = row, end_row = row })
				local middle = math.floor((height.all - height.fill - 1) / 2)
				if args.virtnum ~= middle then
					return "%="
				end
			end

			return builtin.lnumfunc(vim.tbl_extend("force", args, { virtnum = 0 }), segment)
		end

		return {
			foldfunc = "builtin",
			setopt = true,
			ft_ignore = require("user.lib.sidebars").sidebar_types,
			segments = {
				{ text = { "%s" }, click = "v:lua.ScSa" },
				{
					text = { format_line_number, " " },
					condition = { true, builtin.not_empty },
				},
			},
			clickhandlers = {
				FoldClose = builtin.foldclose_click,
				FoldOpen = builtin.foldopen_click,
				FoldOther = builtin.foldother_click,
				["diagnostic/signs"] = builtin.diagnostic_click,
				gitsigns = builtin.gitsigns_click,
			},
		}
	end,
}
