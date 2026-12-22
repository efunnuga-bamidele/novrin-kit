import ServiceManagement

/// "Open at login" for the running app.
@MainActor public enum LoginItem {
    public static var isOn: Bool { SMAppService.mainApp.status == .enabled }
    /// The user switched it off in System Settings; only they can allow it again there.
    public static var needsApproval: Bool { SMAppService.mainApp.status == .requiresApproval }

    public static func set(_ on: Bool) throws {
        if on { try SMAppService.mainApp.register() } else { try SMAppService.mainApp.unregister() }
    }

    public static func openSettings() { SMAppService.openSystemSettingsLoginItems() }
}
