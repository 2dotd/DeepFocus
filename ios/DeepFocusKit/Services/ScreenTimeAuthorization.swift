import FamilyControls
import Foundation

/// Reports whether DeepFocus may use the Screen Time API.
public protocol ScreenTimeAuthorizing: AnyObject {
    var isAuthorized: Bool { get }
}

public final class ScreenTimeAuthorization: ScreenTimeAuthorizing {
    private let center: AuthorizationCenter

    public init(center: AuthorizationCenter = .shared) {
        self.center = center
    }

    public var status: AuthorizationStatus { center.authorizationStatus }

    public var isAuthorized: Bool { status == .approved }

    /// Shows the system Screen Time prompt (individual = the user's own device).
    public func request() async throws {
        try await center.requestAuthorization(for: .individual)
    }
}
