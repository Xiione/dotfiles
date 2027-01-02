return {
	profile = "nord",
	profiles = {
		default = {
			center = { "active-window" },
			leading = { "apple-menu", "omniwm", "workspaces", "scratchpads" },
			trailing = { "volume", "wifi", "battery-details", "control-center", "system-stats", "clock" },
			hiddenBar = {
				enabled = true,
			},
			island = {
				displays = "notch",
			},
			workspaceBar = {
				autoHide = false,
				fullWidthNotchMode = "leftOfNotch",
				height = 34.0,
				position = "overlappingMenuBar",
				reserveLayoutSpace = true,
				showAccentHighlights = true,
				showFloatingWindows = true,
				solidBlackBackground = true,
				systemStatsButton = true,
				windowLevel = "normal",
			},
		},
		nord = {
			center = { "active-window" },
			leading = { "apple-menu", "workspaces", "scratchpads" },
			trailing = { "keepassxc", "volume", "wifi", "battery-details", "control-center", "system-stats", "clock" },
			hiddenBar = {
				enabled = true,
			},
			island = {
				displays = "notch",
			},
			widgets = {
				["active-window"] = {
					display = "text_only",
					maxWidth = 600.0,
				},
			},
			workspaceBar = {
				autoHide = false,
				fullWidthNotchMode = "leftOfNotch",
				height = 34.0,
				hideInNativeFullscreen = true,
				position = "overlappingMenuBar",
				reserveLayoutSpace = true,
				showAccentHighlights = true,
				showFloatingWindows = true,
				solidBlackBackground = true,
				systemStatsButton = true,
				windowLevel = "popup",
			},
		},
	},
	weather = {
		city = "West Lafayette, IN",
		refresh = 15,
		units = "fahrenheit",
	},
}
