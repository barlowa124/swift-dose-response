import Foundation

/// Four-parameter logistic model:
///
///     response(dose) = bottom + (top - bottom) / (1 + (ec50 / dose)^hill)
///
/// As dose approaches zero the response approaches `bottom`; as dose grows
/// without bound it approaches `top`. `ec50` is the dose giving the midpoint
/// response, and `hill` is the slope coefficient. Inhibition curves have
/// `top < bottom`; activation curves have `top > bottom`. The same formula
/// covers both because the asymptote difference carries the sign.
public struct FourPLModel: Sendable {
    public var bottom: Double
    public var top: Double
    public var ec50: Double
    public var hill: Double

    public init(bottom: Double, top: Double, ec50: Double, hill: Double) {
        self.bottom = bottom
        self.top = top
        self.ec50 = ec50
        self.hill = hill
    }

    /// Response at `dose`. Non-positive doses evaluate to the lower-dose
    /// asymptote, matching the model's limit as dose approaches zero.
    public func evaluate(_ dose: Double) -> Double {
        guard dose > 0, ec50 > 0 else { return bottom }
        let ratio = pow(ec50 / dose, hill)
        return bottom + (top - bottom) / (1.0 + ratio)
    }

    /// Midpoint response, reached exactly at `dose == ec50`.
    public var midpoint: Double { bottom + (top - bottom) / 2.0 }

    /// IC50 equals EC50 for this symmetric parameterization. For asymmetric
    /// curves the two differ and a separate interpolation is required.
    public var ic50: Double { ec50 }
}
