import AppKit
import ApplicationServices
import Foundation

private let bundleID = "org.keepassxc.keepassxc"

private enum VaultStatus: String {
    case unlocked, locked, closed, notInstalled, untrusted, blocked, multipleInstances, unavailable
}

private struct VaultReading {
    let status: VaultStatus
    var pid: pid_t? = nil
    var lockAction: AXUIElement? = nil
}

private func attribute<T>(_ element: AXUIElement, _ key: String) -> T? {
    var value: CFTypeRef?
    guard AXUIElementCopyAttributeValue(element, key as CFString, &value) == .success else { return nil }
    return value as? T
}

private func hasUnblockedWindows(_ application: AXUIElement) -> Bool {
    guard let windows: [AXUIElement] = attribute(application, kAXWindowsAttribute), !windows.isEmpty else {
        return false
    }
    return windows.allSatisfy { window in
        // Some Qt windows omit AXModal. A standard window with no sheet can
        // still be inspected if the menu's independent control is enabled.
        guard (attribute(window, kAXSubroleAttribute) as String?) == (kAXStandardWindowSubrole as String) else {
            return false
        }
        var modal: CFTypeRef?
        switch AXUIElementCopyAttributeValue(window, kAXModalAttribute as CFString, &modal) {
        case .success:
            guard modal as? Bool == false else { return false }
        case .attributeUnsupported, .noValue:
            break
        default:
            return false
        }
        guard let children: [AXUIElement] = attribute(window, kAXChildrenAttribute) else { return false }
        return children.allSatisfy { child in
            guard let role: String = attribute(child, kAXRoleAttribute) else { return false }
            return role != kAXSheetRole as String
        }
    }
}

private func readVault() -> VaultReading {
    let apps = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
    guard let app = apps.first else {
        let isInstalled = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) != nil
        return VaultReading(status: isInstalled ? .closed : .notInstalled)
    }
    guard apps.count == 1 else { return VaultReading(status: .multipleInstances) }
    guard AXIsProcessTrusted() else { return VaultReading(status: .untrusted) }
    guard hasAXTimeout else { return VaultReading(status: .unavailable) }
    let pid = app.processIdentifier
    let application = AXUIElementCreateApplication(pid)
    guard let menuBar: AXUIElement = attribute(application, kAXMenuBarAttribute),
          let menus: [AXUIElement] = attribute(menuBar, kAXChildrenAttribute)
    else { return VaultReading(status: .unavailable) }

    let databaseMenus = menus
        .filter { menu in
            let title: String? = attribute(menu, kAXTitleAttribute)
            return title == "Database" || title == "File"
        }
    guard databaseMenus.count == 1 else { return VaultReading(status: .unavailable) }
    let items = databaseMenus
        .flatMap { attribute($0, kAXChildrenAttribute) as [AXUIElement]? ?? [] }
        .flatMap { attribute($0, kAXChildrenAttribute) as [AXUIElement]? ?? [] }
        .compactMap { item -> (title: String, element: AXUIElement)? in
            guard let title: String = attribute(item, kAXTitleAttribute) else { return nil }
            return (title, item)
        }
    let lockActions = items.filter { $0.title == "Lock All Databases" }
    let openActions = items.filter { $0.title == "Open Database…" || $0.title == "Open Database..." }
    guard lockActions.count == 1, openActions.count == 1,
          let canLock: Bool = attribute(lockActions[0].element, kAXEnabledAttribute),
          let canOpen: Bool = attribute(openActions[0].element, kAXEnabledAttribute)
    else { return VaultReading(status: .unavailable) }

    // Qt disables other Database actions along with Lock All during a modal.
    // Require the independent Open Database action and an unblocked window set.
    guard canOpen, hasUnblockedWindows(application) else {
        return VaultReading(status: .blocked, pid: pid)
    }
    return VaultReading(
        status: canLock ? .unlocked : .locked,
        pid: pid,
        lockAction: canLock ? lockActions[0].element : nil
    )
}

private final class Provider {
    private let queue = DispatchQueue(label: "keepassxc-provider")
    private var lastStatus: VaultStatus?
    private var isLockPending = false

    func run() {
        let timer = DispatchSource.makeTimerSource(queue: queue)
        timer.schedule(deadline: .now(), repeating: .seconds(2), leeway: .milliseconds(100))
        timer.setEventHandler { self.publishStatus() }
        timer.activate()
        defer { timer.cancel() }

        while let line = readLine() {
            guard let frame = try? JSONSerialization.jsonObject(with: Data(line.utf8)) as? [Any],
                  frame.count == 4, frame[0] as? String == "action",
                  let requestID = frame[1] as? String
            else { continue }
            let action = frame[2] as? String
            queue.async {
                if action == "lock" {
                    self.lockDatabases(requestID)
                } else {
                    self.emit(["result", requestID, false, "Unsupported KeePassXC action"])
                }
            }
        }
    }

    @discardableResult
    private func publishStatus() -> VaultReading {
        let reading = readVault()
        if reading.status != lastStatus {
            lastStatus = reading.status
            emit(["state", "vault", reading.status.rawValue])
        }
        return reading
    }

    private func lockDatabases(_ requestID: String) {
        guard !isLockPending else {
            emit(["result", requestID, false, "A lock request is already running"])
            return
        }
        let reading = publishStatus()
        guard let pid = reading.pid, let lockAction = reading.lockAction
        else {
            emit(["result", requestID, false, "No unlocked database could be confirmed"])
            return
        }

        // Press the command in the inspected app without opening its menu,
        // activating its window, or going through KeePassXC's instance socket.
        let result = AXUIElementPerformAction(lockAction, kAXPressAction as CFString)
        guard result == .success || result == .cannotComplete else {
            publishStatus()
            emit(["result", requestID, false, "KeePassXC did not accept the lock action"])
            return
        }
        // A timeout can mean the command opened a modal. Observe the outcome
        // without resending the action or interacting with the dialog.
        isLockPending = true
        confirmLock(requestID, pid: pid, deadline: .now() + .seconds(30))
    }

    private func confirmLock(_ requestID: String, pid: pid_t, deadline: DispatchTime) {
        let reading = publishStatus()
        if reading.pid == pid, reading.status == .locked {
            isLockPending = false
            emit(["result", requestID, true, VaultStatus.locked.rawValue])
            return
        }
        if .now() >= deadline || reading.status == .closed || reading.status == .multipleInstances
            || (reading.pid != nil && reading.pid != pid) {
            isLockPending = false
            emit(["result", requestID, false, "Could not confirm that KeePassXC locked all databases"])
            return
        }
        queue.asyncAfter(deadline: .now() + .milliseconds(500)) {
            self.confirmLock(requestID, pid: pid, deadline: deadline)
        }
    }

    private func emit(_ frame: [Any]) {
        guard let json = try? JSONSerialization.data(withJSONObject: frame) else { return }
        FileHandle.standardOutput.write(json + Data([0x0a]))
    }
}

// Setting the system-wide element applies the timeout to every AX element
// used by this process, including menus, windows and menu items.
private let hasAXTimeout = AXUIElementSetMessagingTimeout(AXUIElementCreateSystemWide(), 0.2) == .success

if CommandLine.arguments.dropFirst().elementsEqual(["--status"]) {
    print(readVault().status.rawValue)
} else {
    Provider().run()
}
