import Foundation

/// One dose-response observation: compound concentration and measured response.
public struct DoseResponsePoint: Sendable {
    public var dose: Double
    public var response: Double

    public init(dose: Double, response: Double) {
        self.dose = dose
        self.response = response
    }
}
