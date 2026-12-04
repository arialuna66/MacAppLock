import ApplicationServices

enum AccessibilityPermissionStatus: Equatable {
    case granted
    case missing
}

protocol AccessibilityPermissionChecking {
    func status() -> AccessibilityPermissionStatus
}

struct SystemAccessibilityPermissionChecker: AccessibilityPermissionChecking {
    func status() -> AccessibilityPermissionStatus {
        AXIsProcessTrusted() ? .granted : .missing
    }
}
