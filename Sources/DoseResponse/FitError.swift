import Foundation

public enum FitError: Error, CustomStringConvertible, Equatable {
    case tooFewPoints(Int)
    case nonPositiveDose(Int)
    case nonFiniteParameters

    public var description: String {
        switch self {
        case .tooFewPoints(let n): return "need at least 4 points to fit 4 parameters, got \(n)"
        case .nonPositiveDose(let i): return "point \(i) has a non-positive dose"
        case .nonFiniteParameters: return "optimizer produced non-finite parameters"
        }
    }
}

/// Result of a four-parameter logistic fit.
public struct FitResult: Sendable {
    public var model: FourPLModel
    public var sse: Double
    public var rmse: Double
    public var rSquared: Double
    public var pointCount: Int
    public var iterations: Int
    public var converged: Bool
}
