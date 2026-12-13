local look = require("../lib/look")
local KEEPASSXC_GLYPH = ":kee_pass_x_c:"
local APP_FONT = "sketchybar-app-font"
local LOCK_BADGE = "#EBCB8B"

return {
	views = {
		bar = function(ctx: Context)
			local instance = assert(ctx.instance)
			local provider = assert(instance.provider)
			local vault = if provider.status == "running" then provider.state.vault else nil
			if vault == nil or vault == "notInstalled" then
				return ui.box({ w = 0, h = 0 })
			end
			local isUnlocked = vault == "unlocked"
			local isLocked = vault == "locked"
			local isClosed = vault == "clock.fill"
			local help = "KeePassXC"
			local size = look.px(ctx, "symbol")
			local glyph = look.text({
				text = KEEPASSXC_GLYPH,
				font = APP_FONT,
				size = size,
				dx = 3,
				color = if isUnlocked then "#FFFFFF" else "secondaryForeground",
			})
			local icon = ui.stack({
				w = size + 5,
				h = size,
				glyph,
				if not isUnlocked and not isClosed
					then ui.stack({
						w = 10,
						h = 10,
						align = "bottomTrailing",
						look.glyph({ name = "circle.fill", size = 11, color = "#000000" }),
						look.glyph({
							name = if isLocked then "lock.fill" else "clock.fill",
							size = 8,
							color = LOCK_BADGE,
						}),
					})
					else nil,
			})
			local props = {
				help = if isUnlocked then instance.state.lockError or help else help,
				icon,
			}
			if isUnlocked and not instance.state.lockPending then
				props.onClick = function()
					instance.state.lockError = nil
					local request, err = omniwm.provider.send("lock", {}, nil, function(result)
						instance.state.lockPending = nil
						instance.state.lockError = if result.ok then nil else result.error
					end)
					instance.state.lockPending = request ~= nil
					if not request then
						instance.state.lockError = err
					end
				end
			elseif isLocked or isClosed then
				-- OmniShell's app-opening command resolves the app by bundle ID.
				props.onClick = "notifications open org.keepassxc.keepassxc"
			end
			return look.bar(ctx, props)
		end,
	},
}
