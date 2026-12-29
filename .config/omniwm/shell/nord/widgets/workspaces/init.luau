-- SPDX-License-Identifier: GPL-2.0-only
-- Copyright (C) 2026 OmniNull — https://github.com/OmniNull/OmniWM

spanIslands = true

local look = require("../lib/look")

local WHITE = "#D8DEE9"
local SELECTED_BORDER = "#5E81AC"
local PREVIOUS_BORDER = "#2E3440"
local SELECTED_NUMBER = "#ECEFF4"

type Metrics = {
	across: number,
	item: number,
	icon: number,
	slot: number,
	margin: number,
	scale: number,
	vertical: boolean,
	capsule: boolean,
	indicator: string,
	compact: boolean,
	hideInactiveIcons: boolean,
	occupiedBackground: boolean,
	showColumnGroups: boolean,
	markerAlways: boolean,
	focusCue: boolean,
	separator: boolean,
	tight: boolean,
}

local INDICATORS = { pills = true, underline = true, dots = true, numbers = true, minimal = true }

local function metrics(ctx: Context, style: BarStyle, settings): Metrics
	local capsule = style.transparent and style.backgrounds
	local indicator = if INDICATORS[settings.indicator] then settings.indicator else "pills"
	local across = math.max(16, style.height - 2)
	local icon = 17 * look.scale(ctx)
	local slot = (look.px(ctx, "slot") + look.px(ctx, "icon")) / 2
	local m = {
		across = across,
		item = if not style.vertical and indicator == "pills"
			then slot + math.max(0, across - slot) / 2
			elseif capsule and indicator ~= "pills" then across - 2
			else across,
		icon = icon,
		slot = slot,
		scale = look.scale(ctx),
		vertical = style.vertical,
		capsule = capsule,
		indicator = indicator,
		compact = settings.compact == true,
		hideInactiveIcons = settings.hideInactiveIcons == true,
		occupiedBackground = settings.occupiedBackground == true,
		showColumnGroups = settings.showColumnGroups == true,
		markerAlways = false,
		focusCue = false,
		separator = true,
		tight = false,
	}
	if look.workspaceMetrics then
		for key, value in look.workspaceMetrics(ctx, style, m) or {} do
			m[key] = value
		end
	end
	m.showColumnGroups = m.showColumnGroups and not m.compact and ctx.data.barWindowLayout == true
	m.margin = (m.slot - m.icon) / 2
	return m
end

local function line(vertical: boolean, props)
	return vertical and ui.column(props) or ui.row(props)
end

local function spacer(vertical: boolean, length: number)
	return vertical and ui.box({ w = 1, h = length }) or ui.box({ w = length, h = 1 })
end

local function contains(list: { string }?, value: string): boolean
	for _, entry in ipairs(list or {}) do
		if entry == value then
			return true
		end
	end
	return false
end

local function appHidden(item: BarItem): boolean
	return item.count > 0 and item.hidden == item.count
end

local function labelColor(style: BarStyle, focused: boolean): Color
	if style.textColor ~= nil then
		return "foreground"
	end
	return (focused and style.accents) and "accent" or "secondaryForeground"
end

local function iconOpacity(item: BarItem, style: BarStyle, workspaceFocused: boolean): number
	if appHidden(item) then
		return 0.9
	end
	if item.focused then
		return 1
	end
	if style.inactive >= 0 then
		return style.inactive
	end
	return workspaceFocused and 0.4 or 0.5
end

local function extent(node, vertical: boolean): number?
	return if vertical then node.h else node.w
end

local function countBadge(text: string, m: Metrics)
	if look.countBadge then
		local custom = look.countBadge(text, m)
		if custom then
			return custom
		end
	end
	local size = math.max(12, m.icon * 0.55)
	return ui.row({
		align = "topTrailing",
		dx = math.min(0, m.icon * 0.2 - m.margin),
		dy = m.margin - math.max(5, m.icon * 0.1),
		h = size,
		radius = size / 2,
		fill = "surface",
		ui.box({ w = 3, h = 1 }),
		look.text({ text = text, style = "mono", size = 10, weight = "semibold", color = "foreground" }),
		ui.box({ w = 3, h = 1 }),
	})
end

local function notificationBadge(item: BarItem, mode: string, m: Metrics)
	if mode == "off" or item.badge == "" then
		return nil
	end
	return look.notificationBadge(item, mode, m)
end

local function hiddenIndicator(item: BarItem, m: Metrics)
	if item.hidden == 0 then
		return nil
	end
	if look.hiddenIndicator then
		local custom = look.hiddenIndicator(item, m)
		if custom then
			return custom
		end
	end
	local full = appHidden(item)
	local size = math.max(8, m.icon * 0.48)
	local glyph = math.max(6, m.icon * 0.3)
	return ui.stack({
		align = "bottomTrailing",
		dx = math.min(0, m.icon * 0.2 - m.margin),
		dy = math.max(5, m.icon * 0.1) - m.margin,
		w = size,
		h = size,
		radius = size / 2,
		fill = full and "badge" or nil,
		material = (not full) and "regular" or nil,
		border = (not full) and "badge/0.72" or nil,
		borderWidth = 0.75,
		look.glyph({
			name = full and "eye.slash.fill" or "eye.slash",
			size = glyph,
			weight = full and "bold" or "semibold",
			color = full and WHITE or "badge",
		}),
	})
end

local function windowHelp(item: BarItem, bar: Bar): string
	local text
	if item.count > 1 then
		text = item.floating and string.format("%s, %d floating windows", item.name, item.count)
			or string.format("%s, %d windows", item.name, item.count)
	else
		text = item.floating and item.name .. " floating window" or item.name .. " window"
	end
	if bar.badges ~= "off" and item.badge ~= "" then
		text ..= ", " .. string.format("%s notification badge: %s", item.name, item.badge)
	end
	return text
end

local function windowIcon(item: BarItem, workspace: BarWorkspace, bar: Bar, m: Metrics, shift: number)
	local style = bar.style :: BarStyle
	local drag = bar.drag
	local glyph = {
		window = item.id,
		placeholder = "app.dashed",
		w = m.icon,
		h = m.icon,
		color = appHidden(item) and "error/0.32" or nil,
	}
	local icon = {
		w = m.slot,
		h = m.slot,
		radius = look.radius(4),
		animate = 0.15,
		hoverAnimate = 0.1,
		hoverScale = 1.05,
	}
	if look.windowIcon then
		look.windowIcon(icon, glyph, item, style, m)
	end
	local focusScale = item.focused and 1.1 or 1
	local slot = {
		key = item.id,
		w = icon.w,
		h = icon.h,
		radius = icon.radius,
		animate = icon.animate,
		hoverAnimate = icon.hoverAnimate,
		scale = focusScale,
		hoverScale = math.max(icon.hoverScale or 1, focusScale),
		target = "window " .. item.id,
		menu = true,
		preview = true,
		drag = true,
		help = windowHelp(item, bar),
	}
	icon.key = item.id .. " icon"
	icon.hoverScale = nil
	icon.dx = m.vertical and 0 or shift
	icon.dy = m.vertical and shift or 0
	if drag ~= nil and contains(drag.icons, item.id) then
		slot.border = "accent"
		slot.borderWidth = 1.5
	elseif m.showColumnGroups and item.activeTab then
		slot.border = style.accents and "accent" or "foreground/0.6"
		slot.borderWidth = 1
	end
	glyph.window = item.id
	glyph.opacity = (drag ~= nil and contains(drag.sources, item.id)) and 0.35
		or iconOpacity(item, style, workspace.focused)
	if item.focused and style.accents then
		glyph.shadow = "accent/0.5"
		glyph.shadowRadius = 4
	end
	icon[#icon + 1] = ui.icon(glyph)
	if item.count > 1 then
		slot.onClick = function(ctx)
			ctx.state.picker = item.id
		end
		slot.popout = true
		icon[#icon + 1] = countBadge(tostring(item.count), m)
	else
		slot.onClick = "window focus " .. item.id
	end
	icon[#icon + 1] = notificationBadge(item, bar.badges, m)
	icon[#icon + 1] = hiddenIndicator(item, m)
	slot[1] = ui.stack(icon)
	return ui.stack(slot)
end

local function separator(m: Metrics)
	if m.separator == false or m.indicator == "minimal" or m.indicator == "dots" then
		return nil
	end
	return m.vertical and ui.stack({ w = m.icon, h = 3, ui.box({ w = m.icon, h = 1, fill = "border" }) })
		or ui.stack({ w = 3, h = m.icon, ui.box({ w = 1, h = m.icon, fill = "border" }) })
end

local function floatingGroup(icons, style: BarStyle, m: Metrics): (any, number?)
	if look.floatingGroup then
		local custom, length = look.floatingGroup(icons, style, m)
		if custom then
			return custom, length
		end
	end
	local thickness = math.max(16, m.item - 1)
	local symbol = math.max(10, m.icon * 0.58)
	local group = {
		gap = 1.5,
		center = true,
		radius = look.radius(6),
		w = if m.vertical then thickness else nil,
		h = if m.vertical then nil else thickness,
		fill = style.backgrounds and "foreground/0.06" or nil,
		spacer(m.vertical, 1),
		look.glyph({
			name = "rectangle.on.rectangle",
			size = symbol,
			w = symbol,
			h = symbol,
			weight = "medium",
			color = style.textColor ~= nil and "foreground" or "secondaryForeground",
		}),
	}
	for _, icon in ipairs(icons) do
		group[#group + 1] = icon
	end
	group[#group + 1] = spacer(m.vertical, 1)
	return line(m.vertical, group), 2 + symbol + #icons * m.slot + (#group - 1) * group.gap
end

local function gapBefore(drag: BarDrag?, workspace: string): number?
	for _, gap in ipairs(drag and drag.gaps or {}) do
		if gap.workspace == workspace then
			return gap.before
		end
	end
	return nil
end

local function textWidth(ctx: Context, label): number?
	if type(label.text) == "string" then
		return (ctx.format.measure(label.text, { font = label.font, size = label.size, weight = label.weight }))
	end
	return nil
end

local function marker(ctx: Context, workspace: BarWorkspace, style: BarStyle, m: Metrics, occupied: boolean)
	if look.workspaceMarker then
		local custom = look.workspaceMarker(ctx, workspace, style, m, occupied)
		if custom then
			return custom
		end
	end
	local focused = workspace.focused
	if m.indicator == "dots" or (m.compact and not style.labels) then
		local dot = math.max(6, math.round(m.icon * 0.32))
		local long = if focused then dot * 2.6 else dot
		return ui.stack({
			w = if m.vertical then dot else long,
			h = if m.vertical then long else dot,
			radius = dot / 2,
			fill = if focused then "accent" elseif occupied then "foreground/0.55" else nil,
			border = if focused or occupied then nil else "foreground/0.45",
			borderWidth = 1,
		})
	end
	if m.indicator == "numbers" then
		local size = math.max(16, math.round(m.icon * 0.95))
		local pad = if utf8.len(workspace.name) <= 1 then size * 0.16 else 2.5
		local label = look.text({
			text = workspace.name,
			size = look.px(ctx, "text"),
			weight = "medium",
			color = if focused then "accentForeground" else "secondaryForeground",
			maxWidth = if m.vertical then m.item - 5 else nil,
		})
		local width = textWidth(ctx, label)
		return ui.row({
			h = size,
			radius = look.radius(size * 0.3),
			fill = if focused then "accent" else "foreground/0.1",
			ui.box({ w = pad, h = 1 }),
			label,
			ui.box({ w = pad, h = 1 }),
		}),
			width and 2 * pad + width
	end
	local minimal = m.indicator == "minimal"
	local label = look.text({
		text = workspace.name,
		size = look.px(ctx, "text"),
		weight = focused and "semibold" or "medium",
		color = if focused
			then SELECTED_NUMBER
			elseif minimal then "mutedForeground"
			elseif minimal or (m.capsule and focused) then "foreground"
			else labelColor(style, focused),
		maxWidth = m.vertical and m.item - 2 or nil,
		target = "workspace " .. workspace.id,
		help = "Focus workspace " .. workspace.name,
	})
	if not m.vertical and m.indicator == "pills" then
		local width = textWidth(ctx, label)
		if width then
			return ui.stack({ w = width + 4 * m.scale, h = m.icon, label })
		end
	end
	if utf8.len(workspace.name) <= 2 then
		return ui.stack({
			w = m.vertical and m.item - 2 or (utf8.len(workspace.name) == 1 and 16 or 28) * m.scale,
			h = m.icon,
			label,
		})
	end
	return label, textWidth(ctx, label)
end

local function paint(pill, workspace: BarWorkspace, style: BarStyle, m: Metrics, occupied: boolean)
	pill.radius = look.radius(6 * m.scale)
	pill.hover = look.hover
	pill.fill = if m.indicator == "pills" and workspace.focused
		then "foreground/0.1"
		elseif m.occupiedBackground and occupied and style.backgrounds then "foreground/0.08"
		elseif style.backgrounds then "foreground/0.04"
		else nil
	if look.workspacePill then
		look.workspacePill(pill, workspace, style, m, occupied)
	end
end

local function underline(pill, m: Metrics)
	local bar = if m.vertical
		then ui.path({ w = 2, align = "leading", viewBox = { 0, 0, 2, 100 }, d = "M0 18 H2 V82 H0 Z", fill = "accent" })
		else ui.path({
			h = 2,
			align = "bottom",
			viewBox = { 0, 0, 100, 2 },
			d = "M10 0 H90 V2 H10 Z",
			fill = "accent",
		})
	return ui.stack({ key = pill.key, pill, bar })
end

local function columnGroup(icons: { Element }, first: number, last: number, gap: number, m: Metrics)
	local group: Props = { gap = gap, radius = look.radius(5), border = "foreground/0.3", borderWidth = 1 }
	for index = first, last do
		group[#group + 1] = icons[index]
	end
	return line(m.vertical, group), #group * m.slot + (#group - 1) * gap
end

local function workspacePill(ctx: Context, workspace: BarWorkspace, bar: Bar, m: Metrics, isFirst: boolean)
	local style = bar.style
	local dropTarget = bar.drag ~= nil and contains(bar.drag.workspaces, workspace.id)
	local gap = gapBefore(bar.drag, workspace.id)
	local half = math.min(8, m.icon * 0.4) / 2
	local edge = if m.tight then 1.5 elseif m.indicator == "pills" then 3 elseif m.indicator == "minimal" then 1.5 else 2
	local pill = {
		gap = if m.indicator == "pills" then 1 else 1.5,
		center = true,
		w = if m.vertical then m.item else nil,
		h = if m.vertical then nil else m.item,
	}
	local children = { spacer(m.vertical, edge) }
	local sizes = { edge }
	local tiled, floating = {}, {}
	local columns: { [number]: number }? = nil
	if not m.compact and (workspace.focused or not m.hideInactiveIcons) then
		for _, item in ipairs(workspace.windows) do
			if item.floating then
				floating[#floating + 1] = windowIcon(item, workspace, bar, m, 0)
			else
				local index = #tiled + 1
				tiled[index] = windowIcon(item, workspace, bar, m, gap and (index < gap and -half or half) or 0)
				if m.showColumnGroups and item.column ~= nil then
					columns = columns or {}
					columns[index] = item.column
				end
			end
		end
	end
	local occupied = #workspace.windows > 0
	local hasIcons = #tiled + #floating > 0
	local mark, markWidth, overhang, backingWidth
	if m.compact or m.markerAlways or style.labels or not hasIcons then
		mark, markWidth = marker(ctx, workspace, style, m, occupied)
		if mark.target == nil and not (mark[1] and mark[1].target) then
			mark.target = "workspace " .. workspace.id
			mark.help = "Focus workspace " .. workspace.name
		end
		if hasIcons and not m.vertical and m.indicator == "pills" and mark.w then
			overhang = mark.w / 2
			backingWidth = mark.w - 1 * m.scale
			-- Match the trailing inset from the visible edge of the backing.
			local inset = edge + backingWidth / 4
			children[1] = spacer(false, inset)
			sizes[1] = inset
		else
			children[#children + 1] = mark
			sizes[#children] = extent(mark, m.vertical) or false
		end
		local rule = if hasIcons and not overhang then separator(m) else nil
		if rule then
			children[#children + 1] = rule
			sizes[#children] = extent(rule, m.vertical)
		end
	end
	local first = 1
	while first <= #tiled do
		local last = first
		local column = columns and columns[first]
		if columns and column ~= nil then
			while columns[last + 1] == column do
				last += 1
			end
		end
		if last > first then
			local group, span = columnGroup(tiled, first, last, pill.gap, m)
			children[#children + 1] = group
			sizes[#sizes + 1] = span
		else
			children[#children + 1] = tiled[first]
			sizes[#sizes + 1] = m.slot
		end
		first = last + 1
	end
	if #floating > 0 then
		local rule = if #tiled > 0 then separator(m) else nil
		if rule then
			children[#children + 1] = rule
			sizes[#children] = extent(rule, m.vertical)
		end
		local group, span = floatingGroup(floating, style, m)
		children[#children + 1] = group
		sizes[#children] = span or false
	end
	children[#children + 1] = spacer(m.vertical, edge)
	sizes[#children] = edge
	paint(pill, workspace, style, m, occupied)
	local length: number? = math.max(0, #children - 1) * pill.gap
	local span = length
	for index, child in ipairs(children) do
		local size = sizes[index]
		local width = size or (child == mark and not m.vertical and markWidth)
		length = if length and size then length + size else nil
		span = if span and width then span + width else nil
		pill[#pill + 1] = child
	end
	if dropTarget then
		pill.border = "accent"
		pill.borderWidth = 1.5
	elseif m.indicator == "pills" and workspace.focused and style.accents and not m.focusCue then
		pill.border = SELECTED_BORDER
		pill.borderWidth = 1
	elseif not workspace.focused and workspace.id == ctx.state.previousWorkspace then
		pill.border = PREVIOUS_BORDER
		pill.borderWidth = 0.75
	end
	local cell = pill
	if overhang then
		local leftMargin = if isFirst then 0 else 2 * m.scale
		local leading = overhang + leftMargin
		local opticalOffset = 0.8 * m.scale
		-- Feather the backing without dimming the number.
		table.insert(
			mark,
			1,
			ui.shader({
				source = "number-backing.metal",
				w = backingWidth,
				h = m.icon - 1 * m.scale,
				dy = opticalOffset,
				values = { 3 * m.scale, 2.5 * m.scale, 0.72 }, -- Radius, feather width, center opacity.
				fps = 0,
			})
		)
		mark.align = "leading"
		mark.dx = leftMargin
		-- Lift the numeral and cancel that shift on the backing.
		mark.dy = -opticalOffset
		cell = { ui.row({ spacer(false, leading), ui.row(pill) }), mark }
		length = length and length + leading
		span = span and span + leading
	end
	cell.key = workspace.id
	cell.onClick = "switch-workspace " .. workspace.id
	cell.target = "workspace " .. workspace.id
	cell.menu = true
	cell.drop = true
	local node = if overhang then ui.stack(cell) else line(m.vertical, cell)
	if m.indicator == "underline" and workspace.focused and style.accents then
		node = underline(node, m)
	end
	return node,
		{
			workspace = workspace,
			occupied = occupied,
			tiled = #tiled,
			floating = #floating,
			length = length,
			span = span,
		}
end

local function findItem(bar: Bar, id: string): BarItem?
	for _, workspace in ipairs(bar.workspaces) do
		for _, item in ipairs(workspace.windows) do
			if item.id == id then
				return item
			end
		end
	end
	return nil
end

local function hiddenBadge()
	return ui.row({
		gap = 4,
		h = 18,
		radius = look.radius(9),
		fill = "error/0.18",
		border = "error/0.65",
		borderWidth = 1,
		ui.box({ w = 3, h = 1 }),
		look.glyph({ name = "eye.slash.fill", size = 11, weight = "semibold", color = "foreground" }),
		look.text({ text = "App hidden", size = 11, weight = "semibold", color = "foreground" }),
		ui.box({ w = 3, h = 1 }),
	})
end

local function workspaceStrip(ctx: Context, bar: Bar, m: Metrics)
	local pills = { gap = if m.tight or m.indicator ~= "pills" then 1 else 3, center = true }
	local cells = {}
	local span: number? = 0
	for _, workspace in ipairs(bar.workspaces) do
		if bar.island == "all" or workspace.focused == (bar.island == "active") then
			local node, cell = workspacePill(ctx, workspace, bar, m, #pills == 0)
			pills[#pills + 1] = node
			cells[#cells + 1] = cell
			span = if span and cell.span then span + cell.span else nil
		end
	end
	return pills, cells, span and span + math.max(0, #pills - 1) * pills.gap
end

function render(ctx: Context)
	local bar = ctx.data.bar
	-- Match Alt-Tab's per-display history by watching the bar's active workspace.
	for _, workspace in ipairs(bar.workspaces) do
		if workspace.focused then
			if workspace.id ~= ctx.state.activeWorkspace then
				ctx.state.previousWorkspace = ctx.state.activeWorkspace
				ctx.state.activeWorkspace = workspace.id
			end
			break
		end
	end
	local m = metrics(ctx, bar.style, ctx.data.settings or {})
	local pills, cells, span = workspaceStrip(ctx, bar, m)
	local capsule = m.capsule and m.indicator ~= "pills"
	local capsulePad = if capsule then 1 else 0
	if not m.vertical and bar.workspacesRoom and span and span + 2 * capsulePad > bar.workspacesRoom then
		m.tight = true
		pills, cells = workspaceStrip(ctx, bar, m)
	end
	if look.workspaceGroup then
		local custom = look.workspaceGroup(ctx, pills, cells, bar.style, m)
		if custom then
			return if m.vertical then custom else ui.row({ scroll = true, custom })
		end
	end
	if capsule then
		pills.radius = look.radius(6 * m.scale)
		pills.fill = "foreground/0.06"
		pills[if m.vertical then "w" else "h"] = m.across
		pills.pad = capsulePad
	end
	pills.scroll = not m.vertical
	return line(m.vertical, pills)
end

function popout(ctx: Context)
	local item = findItem(ctx.data.bar, ctx.state.picker)
	if not item or item.count < 2 then
		return ui.column({})
	end
	local custom = ctx.data.bar.style.textColor ~= nil
	local width = look.panelWidth("workspaces")
	local rows = { scroll = true, gap = 2 }
	for _, window in ipairs(item.windows) do
		local title = window.title ~= "" and window.title or item.name
		local reserved = (window.focused and 22 or 0) + (window.hidden and 130 or 0)
		local row = {
			w = width,
			pad = 8,
			gap = 6,
			radius = look.radius(7),
			hover = look.hover,
			look.text({
				text = title,
				color = (window.focused or custom) and "foreground" or "secondaryForeground",
				size = 13,
				maxWidth = width - 16 - reserved,
				lines = 255,
			}),
			ui.box({ grow = 1, h = 1 }),
		}
		if look.pickerRow then
			look.pickerRow(row, window, item)
		end
		if window.focused then
			row[#row + 1] = look.glyph({ name = "checkmark.circle.fill", color = "accent" })
		end
		if window.hidden then
			row[#row + 1] = hiddenBadge()
		end
		row.key = window.id
		row.onClick = "window focus " .. window.id
		row.help = window.hidden and "Unhide and focus " .. title or "Focus " .. title
		rows[#rows + 1] = ui.row(row)
	end
	local header = {
		w = width,
		gap = 8,
		look.text({ text = item.name, size = 14, weight = "semibold", maxWidth = width - 60 }),
		ui.box({ grow = 1, h = 1 }),
		look.button("xmark", ui.popout, { help = "Close" }),
	}
	if look.pickerHeader then
		look.pickerHeader(header, item)
	end
	return look.panel(ctx, { ui.row(header), look.list(rows) })
end
