import DoseResponse
import Foundation

// dosefit <file.csv> — fit a four-parameter logistic curve to dose,response rows.

let args = CommandLine.arguments
guard args.count == 2 else {
    FileHandle.standardError.write("usage: dosefit <file.csv>\n".data(using: .utf8)!)
    exit(2)
}

do {
    let url = URL(fileURLWithPath: args[1])
    let points = try DoseResponseCSV.load(url)
    let result = try CurveFit.fitFourPL(points)
    let m = result.model
    print("points      \(result.pointCount)")
    print("bottom      \(String(format: "%.4f", m.bottom))")
    print("top         \(String(format: "%.4f", m.top))")
    print("ec50        \(String(format: "%.6g", m.ec50))")
    print("hill        \(String(format: "%.4f", m.hill))")
    print("ic50        \(String(format: "%.6g", m.ic50))")
    print("rmse        \(String(format: "%.4f", result.rmse))")
    print("r-squared   \(String(format: "%.5f", result.rSquared))")
    print("iterations  \(result.iterations) converged=\(result.converged)")
} catch {
    FileHandle.standardError.write("error: \(error)\n".data(using: .utf8)!)
    exit(1)
}
