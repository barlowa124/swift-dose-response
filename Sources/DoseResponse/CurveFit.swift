import Foundation

/// Least-squares four-parameter logistic fit by Nelder-Mead simplex search.
///
/// The optimizer works on `(bottom, top, log10EC50, hill)`. Three restarts
/// at different hill slopes keep the fit from stalling on a poor initial
/// simplex, and the lowest-SSE result wins.
public enum CurveFit {

    /// Fit a 4PL model to `points`. Requires at least 4 points with
    /// positive doses.
    public static func fitFourPL(_ points: [DoseResponsePoint]) throws -> FitResult {
        guard points.count >= 4 else { throw FitError.tooFewPoints(points.count) }
        for (i, p) in points.enumerated() where p.dose <= 0 {
            throw FitError.nonPositiveDose(i)
        }

        let doses = points.map(\.dose)
        let responses = points.map(\.response)
        let meanY = responses.reduce(0, +) / Double(responses.count)
        let totalSS = responses.reduce(0.0) { $0 + ($1 - meanY) * ($1 - meanY) }

        func sse(_ params: [Double]) -> Double {
            let model = FourPLModel(
                bottom: params[0], top: params[1],
                ec50: pow(10.0, params[2]), hill: params[3])
            var sum = 0.0
            for (d, y) in zip(doses, responses) {
                let r = y - model.evaluate(d)
                sum += r * r
            }
            return sum
        }

        let sortedDoses = doses.sorted()
        let ec50Guess = sortedDoses[sortedDoses.count / 2]
        let bottomGuess = responses.min() ?? 0
        let topGuess = responses.max() ?? 1
        let logEC50 = log10(ec50Guess)

        var best: (params: [Double], sse: Double, iters: Int, converged: Bool)?
        for hill0 in [0.7, 1.4, 3.0] {
            let x0 = [bottomGuess, topGuess, logEC50, hill0]
            let result = nelderMead(objective: sse, start: x0)
            if best == nil || result.sse < best!.sse {
                best = result
            }
        }
        guard let fit = best else { throw FitError.nonFiniteParameters }
        guard fit.params.allSatisfy(\.isFinite) else { throw FitError.nonFiniteParameters }

        let model = FourPLModel(
            bottom: fit.params[0], top: fit.params[1],
            ec50: pow(10.0, fit.params[2]), hill: fit.params[3])

        var sseVal = 0.0
        for (d, y) in zip(doses, responses) {
            let r = y - model.evaluate(d)
            sseVal += r * r
        }
        let n = Double(points.count)
        let r2 = totalSS > 0 ? 1.0 - sseVal / totalSS : 0.0

        return FitResult(
            model: model, sse: sseVal,
            rmse: sqrt(sseVal / n),
            rSquared: r2,
            pointCount: points.count,
            iterations: fit.iters,
            converged: fit.converged)
    }

    /// Classic Nelder-Mead with reflection, expansion, contraction, and
    /// shrink steps. Minimizes `objective` over R^n.
    static func nelderMead(
        objective: ([Double]) -> Double,
        start: [Double],
        maxIterations: Int = 2000,
        tolerance: Double = 1e-10
    ) -> (params: [Double], sse: Double, iters: Int, converged: Bool) {
        let n = start.count
        var simplex = [start]
        for i in 0..<n {
            var vertex = start
            vertex[i] += abs(start[i]) * 0.05 + 0.01
            simplex.append(vertex)
        }
        var values = simplex.map(objective)
        var iterations = 0
        var converged = false

        while iterations < maxIterations {
            iterations += 1
            let order = values.indices.sorted { values[$0] < values[$1] }
            simplex = order.map { simplex[$0] }
            values = order.map { values[$0] }

            // Convergence: spread of function values across the simplex.
            if values[n] - values[0] < tolerance * max(1.0, abs(values[0])) {
                converged = true
                break
            }

            let centroid = (0..<n).map { j in
                (0..<n).reduce(0.0) { $0 + simplex[$1][j] } / Double(n)
            }
            let worst = simplex[n]

            func combine(_ a: [Double], _ b: [Double], alpha: Double, beta: Double) -> [Double] {
                zip(a, b).map { alpha * $0 + beta * $1 }
            }

            let reflected = combine(centroid, worst, alpha: 2.0, beta: -1.0)
            let fReflected = objective(reflected)

            if fReflected < values[0] {
                let expanded = combine(centroid, reflected, alpha: 2.0, beta: -1.0)
                let fExpanded = objective(expanded)
                if fExpanded < fReflected {
                    simplex[n] = expanded; values[n] = fExpanded
                } else {
                    simplex[n] = reflected; values[n] = fReflected
                }
            } else if fReflected < values[n - 1] {
                simplex[n] = reflected; values[n] = fReflected
            } else {
                let contracted: [Double]
                let fContracted: Double
                if fReflected < values[n] {
                    contracted = combine(centroid, reflected, alpha: 0.5, beta: 0.5)
                    fContracted = objective(contracted)
                    if fContracted <= fReflected {
                        simplex[n] = contracted; values[n] = fContracted
                        continue
                    }
                } else {
                    contracted = combine(centroid, worst, alpha: 0.5, beta: 0.5)
                    fContracted = objective(contracted)
                    if fContracted < values[n] {
                        simplex[n] = contracted; values[n] = fContracted
                        continue
                    }
                }
                // Shrink toward the best vertex.
                for i in 1...n {
                    simplex[i] = combine(simplex[0], simplex[i], alpha: 0.5, beta: 0.5)
                    values[i] = objective(simplex[i])
                }
            }
        }

        let bestIndex = values.indices.min(by: { values[$0] < values[$1] }) ?? 0
        return (simplex[bestIndex], values[bestIndex], iterations, converged)
    }
}
