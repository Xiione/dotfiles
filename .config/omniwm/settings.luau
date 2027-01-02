--!strict
local settings: OmniWMSettings = {
    appRules = {
        {
            assignToWorkspace = "1",
            bundleId = "com.github.williamhCode.neogurt",
            id = "F8BA9DF7-A08E-4B82-A75A-DE11EFEBF615",
        },
        {
            assignToWorkspace = "1",
            bundleId = "net.kovidgoyal.kitty",
            id = "22312A07-1FDD-4854-9F37-F98D9D67768E",
        },
        {
            axRole = "AXWindow",
            axSubrole = "AXStandardWindow",
            bundleId = "company.thebrowser.Browser",
            id = "544B5DBF-84D1-4ACC-9147-44A93184ED17",
            layout = "float",
        },
        {
            bundleId = "org.keepassxc.keepassxc",
            id = "C475ED39-419C-4A85-9DD9-D665BF43FA64",
            layout = "float",
        },
        {
            assignToWorkspace = "3",
            bundleId = "com.apple.iCal",
            id = "1974D011-A04A-48AE-BED5-4A9FF953843B",
            layout = "tile",
        },
        {
            assignToWorkspace = "3",
            bundleId = "com.apple.reminders",
            id = "F916F4C9-CE81-4494-BB7A-5A15620F2B0B",
            layout = "tile",
        },
        {
            assignToWorkspace = "3",
            bundleId = "com.apple.MobileSMS",
            id = "9547C967-7564-4C38-9FFB-2CE16DF31DA4",
        },
        {
            assignToWorkspace = "3",
            bundleId = "md.obsidian",
            id = "6A134C16-32C6-405F-AF80-7F8B06772E8E",
            layout = "tile",
        },
        {
            assignToWorkspace = "4",
            bundleId = "com.hnc.Discord",
            id = "B9FD25D2-1044-4796-A977-AEAD1977E03A",
            layout = "tile",
        },
        {
            assignToWorkspace = "4",
            bundleId = "org.jeffvli.feishin",
            id = "4390AA5F-1960-41BF-942B-F7337E6B6585",
            layout = "tile",
        },
        {
            assignToWorkspace = "4",
            bundleId = "org.nicotine_plus.Nicotine",
            id = "D00B2184-510D-4B0C-98D7-89E854E5B289",
            layout = "tile",
        },
        {
            axRole = "AXWindow",
            axSubrole = "AXDialog",
            bundleId = "org.nicotine_plus.Nicotine",
            id = "419D43F6-C353-4170-8FD2-E175A510B50E",
            layout = "float",
        },
        {
            axRole = "AXWindow",
            axSubrole = "AXStandardWindow",
            bundleId = "org.keepassxc.keepassxc",
            id = "EC40A903-4A80-4F79-86CF-B5E59F4236B8",
            layout = "tile",
        },
        {
            assignToWorkspace = "3",
            axRole = "AXWindow",
            axSubrole = "AXStandardWindow",
            bundleId = "org.keepassxc.keepassxc",
            id = "9459C5D8-AEC9-47C0-98B7-3A9422F767DC",
            layout = "tile",
        },
        {
            bundleId = "dev.moergolayerviz.local",
            id = "E91ECE23-733D-4E21-911D-7ECB84F4F31C",
            layout = "float",
        },
        {
            bundleId = "com.apple.iCal",
            id = "69FAF5D3-9D47-4514-A507-DE8B6BD8D051",
            layout = "float",
            titleRegex = "^$",
        },
        {
            bundleId = "app.zen-browser.zen",
            id = "B8CC4BA6-E046-4DF1-B0EE-D33E01B22D15",
            layout = "float",
            titleRegex = "(^| — )Little Zen$",
        },
    },
    appTheming = {
        custom = {},
        ghostty = {
            enabled = false,
        },
        kitty = {
            enabled = false,
        },
        neovim = {
            enabled = false,
        },
        terminalColors = "palette",
    },
    appearance = {
        tabRailAppIcons = true,
    },
    borders = {
        color = {
            alpha = 0,
            blue = 0.4156862497329712,
            green = 0.33725491166114807,
            red = 0.29803919792175293,
        },
        enabled = false,
        glow = {
            color = {
                alpha = 1,
                blue = 0.4156862745098039,
                green = 0.33725490196078434,
                red = 0.2980392156862745,
            },
            enabled = true,
            opacity = 0.6,
            radius = 8,
        },
        width = 1,
    },
    clipboard = {
        historyEnabled = false,
        ignoredTypes = {},
        maxItemBytes = 8388608,
        maxItems = 200,
        maxTotalBytes = 67108864,
    },
    commandPalette = {
        disabledModes = {},
        openExpanded = false,
        searchedModes = {
            "windows",
            "applications",
            "commands",
            "files",
        },
        unifiedSearch = false,
    },
    dwindle = {
        defaultSplitRatio = 1,
        moveToRootStable = true,
        singleWindowFit = "fill",
        smartSplit = false,
        splitWidthMultiplier = 1,
        useGlobalGaps = true,
    },
    focus = {
        clickFocusWithoutScrolling = false,
        crossesMonitorAtEdge = true,
        edgeNavigationEnabled = true,
        edgeNavigationInterval = 1.5,
        followsMouse = false,
        followsMouseOnlyFullyVisible = false,
        followsWindowToMonitor = true,
        lockModifier = "off",
        moveCrossesMonitorAtEdge = true,
        moveMouseToFocusedWindow = false,
        parkingEdgeMasksEnabled = true,
        raiseOnMouseFocus = false,
    },
    gaps = {
        fullscreenUsesOuterGaps = false,
        outer = {
            bottom = 0,
            left = 0,
            right = 0,
            top = 2,
        },
        size = 0,
    },
    general = {
        animationSpeed = 1,
        animationsEnabled = true,
        defaultLayoutType = "niri",
        focusBorderFadeIn = false,
        focusBorderFadeInDuration = 0.12,
        hotkeysEnabled = true,
        hyperKeyModifiers = "Control+Option+Shift+Command",
        ipcEnabled = true,
        pausePalettePasteDuringSecureInput = true,
        preventSleepEnabled = false,
        restoreReopenedAppWindows = false,
        showSecureInputExplanation = true,
        slideWorkspaceSwitches = false,
        systemHyperTrigger = "None",
        updateChecksEnabled = true,
        workspaceAutoBackAndForth = false,
        workspaceSwitchWrapAround = true,
    },
    gestures = {
        dwindleGroupDragAcrossDisplays = "group",
        fingerCount = 3,
        invertDirection = true,
        mouseWheelSensitivity = 1,
        overviewGestureEnabled = true,
        overviewGestureFingerCount = 4,
        scrollEnabled = true,
        scrollModifierKey = "optionShift",
        scrollSensitivity = 5,
        trackpadScrollStyle = "snap",
        windowGestureSensitivity = 1,
        windowMoveEnabled = false,
        windowMoveFingerCount = 4,
        windowMoveSensitivity = 2,
        windowResizeEnabled = false,
        windowResizeFingerCount = 4,
        workspaceSwipeAxis = "horizontal",
        workspaceSwipeEdgeBehavior = "cycle",
        workspaceSwipeEnabled = false,
        workspaceSwipeFingerCount = 4,
        workspaceSwipeSensitivity = 1,
    },
    hiddenBar = {
        enabled = false,
        hiddenBundleIDs = {
            "com.utmapp.UTM",
            "org.videolan.vlc",
            "com.windscribe.client",
            "io.tailscale.ipn.macos",
            "com.apple.ScriptMonitor",
            "us.zoom.xos",
            "com.if.Amphetamine",
            "me.mhaeuser.BatteryToolkit",
            "pro.betterdisplay.BetterDisplay",
            "com.openai.codex",
            "com.cisco.secureclient.gui",
            "com.openai.sky.CUAService",
            "com.hnc.Discord",
            "com.docker.docker",
            "org.jeffvli.feishin",
            "com.google.drivefs",
            "Jellyfin.Server",
            "org.keepassxc.keepassxc",
            "org.libreoffice.script",
            "com.lujjjh.LinearMouse",
            "dev.moergolayerviz.local",
            "app.monitorcontrol.MonitorControl",
            "digital.twisted.noTunes",
            "com.obsproject.obs-studio",
            "io.github.kalakris.RawTouch",
            "app.zen-browser.zen",
        },
        rehideIntervalSeconds = 5,
        nativeMenuBundleIDs = {
        },
    },
    hotkeys = {
        {
            binding = "Unassigned",
            id = "toggleScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.1",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.2",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.3",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.4",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.5",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.6",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.7",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.8",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.9",
        },
        {
            binding = "Unassigned",
            id = "toggleScratchpad.10",
        },
        {
            binding = "Unassigned",
            id = "assignFocusedWindowToScratchpad.10",
        },
        {
            binding = "Control+1",
            id = "switchWorkspace.0",
        },
        {
            binding = "Control+Option+1",
            id = "moveToWorkspace.0",
        },
        {
            binding = "Control+2",
            id = "switchWorkspace.1",
        },
        {
            binding = "Control+Option+2",
            id = "moveToWorkspace.1",
        },
        {
            binding = "Control+3",
            id = "switchWorkspace.2",
        },
        {
            binding = "Control+Option+3",
            id = "moveToWorkspace.2",
        },
        {
            binding = "Control+4",
            id = "switchWorkspace.3",
        },
        {
            binding = "Control+Option+4",
            id = "moveToWorkspace.3",
        },
        {
            binding = "Control+5",
            id = "switchWorkspace.4",
        },
        {
            binding = "Control+Option+5",
            id = "moveToWorkspace.4",
        },
        {
            binding = "Control+6",
            id = "switchWorkspace.5",
        },
        {
            binding = "Control+Option+6",
            id = "moveToWorkspace.5",
        },
        {
            binding = "Control+7",
            id = "switchWorkspace.6",
        },
        {
            binding = "Control+Option+7",
            id = "moveToWorkspace.6",
        },
        {
            binding = "Control+8",
            id = "switchWorkspace.7",
        },
        {
            binding = "Control+Option+8",
            id = "moveToWorkspace.7",
        },
        {
            binding = "Control+9",
            id = "switchWorkspace.8",
        },
        {
            binding = "Control+Option+9",
            id = "moveToWorkspace.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.1",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.2",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.3",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.4",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.5",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.6",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.7",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.8",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspaceSlot.9",
        },
        {
            binding = "Unassigned",
            id = "moveToWorkspaceSlot.9",
        },
        {
            binding = "Option+Tab",
            id = "workspaceBackAndForth",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.next",
        },
        {
            binding = "Unassigned",
            id = "switchWorkspace.previous",
        },
        {
            binding = "Option+H",
            id = "focus.left",
        },
        {
            binding = "Option+J",
            id = "focus.down",
        },
        {
            binding = "Option+K",
            id = "focus.up",
        },
        {
            binding = "Option+L",
            id = "focus.right",
        },
        {
            binding = "Unassigned",
            id = "focusPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusDownOrLeft",
        },
        {
            binding = "Unassigned",
            id = "focusUpOrRight",
        },
        {
            binding = "Unassigned",
            id = "focusWindowTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowDownOrTop",
        },
        {
            binding = "Unassigned",
            id = "focusWindowUpOrBottom",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "focusWindowOrWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "centerColumn",
        },
        {
            binding = "Unassigned",
            id = "centerVisibleColumns",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceUp",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.0",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToWorkspace.8",
        },
        {
            binding = "Control+Option+H",
            id = "move.left",
        },
        {
            binding = "Control+Option+J",
            id = "move.down",
        },
        {
            binding = "Control+Option+K",
            id = "move.up",
        },
        {
            binding = "Control+Option+L",
            id = "move.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUp",
        },
        {
            binding = "Unassigned",
            id = "moveWindowDownOrToWorkspaceDown",
        },
        {
            binding = "Unassigned",
            id = "moveWindowUpOrToWorkspaceUp",
        },
        {
            binding = "Control+Option+Shift+J",
            id = "consumeWindowIntoColumn",
        },
        {
            binding = "Control+Option+Shift+K",
            id = "expelWindowFromColumn",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorNext",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorPrevious",
        },
        {
            binding = "Unassigned",
            id = "focusMonitorLast",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWorkspaceToMonitor.down",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.left",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.right",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.up",
        },
        {
            binding = "Unassigned",
            id = "moveWindowToMonitor.down",
        },
        {
            binding = "Option+Return",
            id = "toggleFullscreen",
        },
        {
            binding = "Control+Option+Return",
            id = "toggleNativeFullscreen",
        },
        {
            binding = "Control+Option+Shift+H",
            id = "moveColumn.left",
        },
        {
            binding = "Control+Option+Shift+L",
            id = "moveColumn.right",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.up",
        },
        {
            binding = "Unassigned",
            id = "moveColumn.down",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToFirst",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToLast",
        },
        {
            binding = "Option+T",
            id = "toggleColumnTabbed",
        },
        {
            binding = "Option+Semicolon",
            id = "focusColumnFirst",
        },
        {
            binding = "Option+G",
            id = "focusColumnLast",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.0",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.1",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.2",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.3",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.4",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.5",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.6",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.7",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.8",
        },
        {
            binding = "Unassigned",
            id = "focusWindowInColumn.9",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.1",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.2",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.3",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.4",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.5",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.6",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.7",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.8",
        },
        {
            binding = "Unassigned",
            id = "moveColumnToIndex.9",
        },
        {
            binding = "Option+Equal",
            id = "cycleSizeForward",
        },
        {
            binding = "Option+Minus",
            id = "cycleSizeBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowPrimarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanForward",
        },
        {
            binding = "Unassigned",
            id = "cycleWindowSecondarySpanBackward",
        },
        {
            binding = "Unassigned",
            id = "toggleContainerFullPrimarySpan",
        },
        {
            binding = "Unassigned",
            id = "expandContainerToAvailablePrimarySpan",
        },
        {
            binding = "Unassigned",
            id = "resetWindowSecondarySpan",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeContainerPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowPrimarySpan.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeWindowSecondarySpan.grow",
        },
        {
            binding = "Option+Shift+B",
            id = "balanceSizes",
        },
        {
            binding = "Unassigned",
            id = "moveToRoot",
        },
        {
            binding = "Unassigned",
            id = "toggleSplit",
        },
        {
            binding = "Unassigned",
            id = "swapSplit",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.0",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.1",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.2",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.3",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.4",
        },
        {
            binding = "Unassigned",
            id = "setVisibleContainers.5",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeGrow.vertical",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.horizontal",
        },
        {
            binding = "Unassigned",
            id = "resizeShrink.vertical",
        },
        {
            binding = "Unassigned",
            id = "resizeFocusedWindow.grow",
        },
        {
            binding = "Unassigned",
            id = "resizeFocusedWindow.shrink",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.left",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.right",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.up",
        },
        {
            binding = "Unassigned",
            id = "resizeInDirection.down",
        },
        {
            binding = "Unassigned",
            id = "preselect.left",
        },
        {
            binding = "Unassigned",
            id = "preselect.right",
        },
        {
            binding = "Unassigned",
            id = "preselect.up",
        },
        {
            binding = "Unassigned",
            id = "preselect.down",
        },
        {
            binding = "Unassigned",
            id = "preselectClear",
        },
        {
            binding = "Unassigned",
            id = "volumeUp",
        },
        {
            binding = "Unassigned",
            id = "volumeDown",
        },
        {
            binding = "Unassigned",
            id = "volumeMute",
        },
        {
            binding = "Unassigned",
            id = "mediaPlayPause",
        },
        {
            binding = "Unassigned",
            id = "mediaNext",
        },
        {
            binding = "Unassigned",
            id = "mediaPrevious",
        },
        {
            binding = "Unassigned",
            id = "toggleShortcutPause",
        },
        {
            binding = "Unassigned",
            id = "beginPrefix",
        },
        {
            binding = "Unassigned",
            id = "toggleWindowMode",
        },
        {
            binding = "Unassigned",
            id = "exitKeyboardMode",
        },
        {
            binding = "Unassigned",
            id = "openShellApp.example",
        },
        {
            binding = "Unassigned",
            id = "newShellAppWindow.example",
        },
        {
            binding = "Option+Command+Z",
            id = "undo",
        },
        {
            binding = "Option+Shift+Command+Z",
            id = "redo",
        },
        {
            binding = "Default",
            id = "palette.mode.windows",
        },
        {
            binding = "Default",
            id = "palette.mode.menu",
        },
        {
            binding = "Default",
            id = "palette.mode.clipboard",
        },
        {
            binding = "Default",
            id = "palette.mode.commands",
        },
        {
            binding = "Default",
            id = "palette.mode.applications",
        },
        {
            binding = "Default",
            id = "palette.mode.files",
        },
        {
            binding = "Default",
            id = "palette.topHit.1",
        },
        {
            binding = "Default",
            id = "palette.topHit.2",
        },
        {
            binding = "Default",
            id = "palette.topHit.3",
        },
        {
            binding = "Default",
            id = "palette.nextGroup",
        },
        {
            binding = "Default",
            id = "palette.previousGroup",
        },
        {
            binding = "Default",
            id = "palette.nextResult",
        },
        {
            binding = "Default",
            id = "palette.previousResult",
        },
        {
            binding = "Default",
            id = "palette.togglePreview",
        },
        {
            binding = "Default",
            id = "palette.quickLook",
        },
        {
            binding = "Default",
            id = "palette.reveal",
        },
        {
            binding = "Default",
            id = "palette.alternate",
        },
        {
            binding = "Default",
            id = "palette.setMark",
        },
        {
            binding = "Default",
            id = "palette.removeMark",
        },
        {
            binding = "Default",
            id = "overview.nextDisplay",
        },
        {
            binding = "Default",
            id = "overview.previousDisplay",
        },
        {
            binding = "Default",
            id = "overview.nextSelection",
        },
        {
            binding = "Default",
            id = "overview.previousSelection",
        },
        {
            binding = "Default",
            id = "overview.closeSelection",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.windows",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.menu",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.clipboard",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.commands",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.applications",
        },
        {
            binding = "Unassigned",
            id = "openCommandPalette.files",
        },
        {
            binding = "Control+Option+R",
            id = "raiseAllFloatingWindows",
        },
        {
            binding = "Unassigned",
            id = "toggleFloatingFocus",
        },
        {
            binding = "Control+Option+Shift+R",
            id = "rescueOffscreenWindows",
        },
        {
            binding = "Control+Option+Delete",
            id = "toggleFocusedWindowFloating",
        },
        {
            binding = "Unassigned",
            id = "closeFocusedWindow",
        },
        {
            binding = "Unassigned",
            id = "openMenuAnywhere",
        },
        {
            binding = "Unassigned",
            id = "openSettings",
        },
        {
            binding = "Unassigned",
            id = "setWindowMark",
        },
        {
            binding = "Unassigned",
            id = "removeWindowMark",
        },
        {
            binding = "Unassigned",
            id = "toggleWorkspaceBarVisibility",
        },
        {
            binding = "Unassigned",
            id = "toggleHiddenBarPanel",
        },
        {
            binding = "Option+Right Bracket",
            id = "toggleQuakeTerminal",
        },
        {
            binding = "Unassigned",
            id = "toggleWorkspaceLayout",
        },
        {
            binding = "Unassigned",
            id = "toggleOverview",
        },
        {
            binding = "Unassigned",
            id = "toggleSystemStats",
        },
    },
    island = {
        enabled = false,
    },
    keyboardModes = {},
    launcher = {
        appFolders = {},
        cliFolders = {},
        entries = {},
        shell = "system",
        shellExecutable = "",
        terminal = "terminal",
    },
    monitorBarOverrides = {},
    monitorDwindleOverrides = {},
    monitorGapOverrides = {},
    monitorNiriOverrides = {},
    monitorOrientationOverrides = {},
    mouseWarp = {
        constrainToArrangement = false,
        crossingAlignment = "proportional",
        enabled = true,
        margin = 1,
    },
    niri = {
        allowOverscroll = false,
        alwaysCenterSingleColumn = true,
        centerFocusedColumn = "never",
        containerPrimarySpanPresets = {
            0.35,
            0.5,
            0.65,
            1,
        },
        defaultContainerPrimarySpan = 0.5,
        edgeGaps = true,
        edgePeekPercent = 0,
        fitToVisibleContainerCount = false,
        infiniteLoop = false,
        keepExistingWindowWidth = false,
        keepSizeOnUnstack = false,
        keepSizesOnDisplayMove = false,
        keepSizesOnSettingsChange = false,
        keepStripEndsOnScreen = false,
        moveWindowStacksIntoColumn = true,
        overscrollVisibleStripPercent = 5,
        resizeStepPercent = 5,
        shrinkToFit = false,
        singleWindowFit = "fill",
        visibleContainerCount = 2,
    },
    overview = {
        backdrop = {
            alpha = 1,
            blue = 0,
            green = 0,
            red = 0,
        },
        enabled = true,
        invertScrollDirection = false,
        matchFocusBorder = true,
        mouseScrollSpeed = 1,
        windowBorders = {
            hovered = {
                alpha = 1,
                blue = 0.9137254901960784,
                green = 0.8705882352941177,
                red = 0.8470588235294118,
            },
            normal = {
                alpha = 0.5,
                blue = 0.35,
                green = 0.3,
                red = 0.3,
            },
            selected = {
                alpha = 1,
                blue = 0.5490196078431373,
                green = 0.7450980392156863,
                red = 0.6392156862745098,
            },
        },
        zoom = 1,
    },
    quakeTerminal = {
        animationDuration = 0,
        autoHide = false,
        backgroundBlurRadius = 0,
        backgroundEffect = "glassRegular",
        enabled = true,
        heightPercent = 50,
        kitty = {
            opacity = 0.9500000000000001,
            placement = {
                heightPercent = 50,
                position = "top",
                widthPercent = 100,
            },
        },
        monitorMode = "focusedWindow",
        opacity = 0.75,
        position = "center",
        provider = "kitty",
        widthPercent = 50,
    },
    routing = {
        arrangements = {
            {
                id = "62C8222E-2A52-4609-8403-E486E5FCBB6E",
                monitors = {
                    {
                        gridColumn = 1,
                        gridRow = 0,
                        monitorDisplayId = 1,
                        monitorName = "Built-in Retina Display",
                    },
                    {
                        gridColumn = 0,
                        gridRow = 0,
                        monitorName = "Sidecar Display (AirPlay)",
                    },
                },
            },
            {
                id = "669090CD-5B6C-4928-B32F-DA7B475A2E3D",
                monitors = {
                    {
                        gridColumn = 0,
                        gridRow = 0,
                        monitorDisplayUUID = "FFD863FA-01BB-4414-BFD7-73C03C1C3A59",
                        monitorName = "R240HY",
                    },
                    {
                        gridColumn = 0,
                        gridRow = 1,
                        monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                        monitorName = "Built-in Retina Display",
                    },
                },
            },
            {
                id = "D67AFA4B-CD5E-4D27-A58E-621E32941729",
                monitors = {
                    {
                        gridColumn = 0,
                        gridRow = 1,
                        monitorDisplayUUID = "B032447F-061A-401D-9E73-D4C5505DCE7B",
                        monitorName = "Sidecar Display (AirPlay)",
                    },
                    {
                        gridColumn = 1,
                        gridRow = 0,
                        monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                        monitorName = "Built-in Retina Display",
                    },
                },
            },
        },
        mode = "custom",
    },
    scratchpads = {
        labels = {},
    },
    shellPermissions = {
        programs = {
            {
                command = {
                    "keepassxc-provider",
                },
                denied = false,
                name = "keepassxc",
                sha256 = "72c5971ea098044ee8221e2315a4147650dd2754b5634a3b3d7a8ed499059ff7",
                source = "/Users/hamilton/dotfiles/.config/omniwm/shell/nord/widgets/keepassxc",
            },
        },
        services = {
            lyrics = true,
            weather = true,
        },
        widgets = {},
    },
    statusBar = {
        enabled = true,
        showAppNames = false,
        showIcon = true,
        showLayout = false,
        showWorkspaceName = false,
        useWorkspaceId = false,
    },
    statusMenu = {
        hiddenControls = {
            "hiddenBarEnabled",
            "preventSleepEnabled",
        },
        hiddenMenuItems = {
            "advanced",
            "community",
            "diagnostics",
            "helpLinks",
            "hiddenIcons",
            "openShellFolder",
            "reportBug",
            "sponsors",
        },
        showControlHelp = true,
        showControls = true,
        showMenuItems = true,
    },
    windowSwitcher = {
        commandTab = "allWorkspaces",
        enabled = true,
        optionTab = "disabled",
        order = "lastUsed",
        scope = "allWorkspaces",
        showFooter = false,
    },
    workspaceBar = {
        accentColor = {
            alpha = 1,
            blue = 0.6745098233222961,
            green = 0.5058823823928833,
            red = 0.36862748861312866,
        },
        autoHide = false,
        autoHideHideDelayMilliseconds = 0,
        autoHideRevealDelayMilliseconds = 0,
        backgroundOpacity = 0.02,
        deduplicateAppIcons = false,
        edgeReveal = true,
        enabled = true,
        excludedBundleIDs = {},
        fullWidth = false,
        fullWidthIgnoresDock = false,
        fullWidthNotchMode = "rightOfNotch",
        height = 28,
        hideEmptyWorkspaces = true,
        hideInNativeFullscreen = false,
        hoverPreviewsEnabled = true,
        iconOverrides = {},
        inactiveIconOpacity = 0.5,
        notchActiveZoneWidth = 180,
        notchMode = "off",
        notificationBadgeRefreshIntervalSeconds = 5,
        notificationBadges = "off",
        position = "overlappingMenuBar",
        reserveLayoutSpace = false,
        revealHoldMilliseconds = 200,
        revealModifier = "off",
        showAccentHighlights = true,
        showFloatingWindows = false,
        showItemBackgrounds = false,
        showLabels = true,
        solidBlackBackground = false,
        systemStatsButton = false,
        textColor = {
            alpha = 1,
            blue = 0.9137254953384399,
            green = 0.8705881834030151,
            red = 0.8470587730407715,
        },
        transparentBackground = true,
        windowLevel = "normal",
        xOffset = -410,
        yOffset = 2,
    },
    workspaces = {
        {
            id = "AD36F001-C57E-41A5-AC1D-DF5249D007F0",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "1",
        },
        {
            id = "454CECD4-5E9D-4ED1-95D7-979D48817F5F",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "2",
        },
        {
            id = "BEB842B5-E894-4791-9FD1-397C3CDD3538",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "3",
        },
        {
            id = "248AA883-2261-4D45-943C-79C0E46A232B",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "4",
        },
        {
            id = "8B8C45D6-CE9E-41D9-BD50-BE4989D5E3DE",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "5",
        },
        {
            id = "F3B9368C-4FBE-4EB2-BA67-571E94E3D081",
            layoutType = "default",
            monitorAssignment = {
                type = "main",
            },
            name = "6",
        },
        {
            id = "5E83B317-6070-475F-AEEE-2715F992C0FF",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "7",
        },
        {
            id = "DABB40B3-FD4D-4185-A54C-5A0255DCC4A7",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "8",
        },
        {
            id = "64705B51-562F-43D3-80A6-C54EDA76208E",
            layoutType = "default",
            monitorAssignment = {
                type = "secondary",
            },
            name = "9",
        },
    },
}
return settings
