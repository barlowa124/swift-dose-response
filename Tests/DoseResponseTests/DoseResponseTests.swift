import XCTest
@testable import DoseResponse

final class FourPLModelTests: XCTestCase {

    func testApproachesBottomAtLowDose() {
        let model = FourPLModel(bottom: 5, top: 95, ec50: 1, hill: 1.5)
        XCTAssertEqual(model.evaluate(1e-6), 5, accuracy: 0.5)
        XCTAssertEqual(model.evaluate(0), 5, accuracy: 1e-9)
    }

    func testApproachesTopAtHighDose() {
        let model = FourPLModel(bottom: 5, top: 95, ec50: 1, hill: 1.5)
        XCTAssertEqual(model.evaluate(1e6), 95, accuracy: 0.5)
    }

    func testMidpointAtEc50() {
        let model = FourPLModel(bottom: 10, top: 90, ec50: 2.5, hill: 2.0)
        XCTAssertEqual(model.evaluate(2.5), model.midpoint, accuracy: 1e-9)
        XCTAssertEqual(model.midpoint, 50, accuracy: 1e-9)
    }

    func testInhibitionCurveHasTopBelowBottom() {
        // Inhibition: high response at low dose, low response at high dose.
        let model = FourPLModel(bottom: 90, top: 10, ec50: 1, hill: 1.0)
        XCTAssertGreaterThan(model.evaluate(0.001), model.evaluate(100))
    }
}

final class CurveFitTests: XCTestCase {

    /// Deterministic pseudo-noise so the fixture is reproducible.
    private func noisyCurve(seed: UInt64 = 42) -> [DoseResponsePoint] {
        let model = FourPLModel(bottom: 8, top: 92, ec50: 0.5, hill: 1.6)
        let doses = stride(from: -3.0, through: 1.5, by: 0.5).map { pow(10.0, $0) }
        var state = seed
        return doses.map { dose in
            state = state &* 6364136223846793005 &+ 1442695040888963407
            let u = Double(state >> 33) / Double(UInt32.max)
            let noise = (u - 0.5) * 4.0
            return DoseResponsePoint(dose: dose, response: model.evaluate(dose) + noise)
        }
    }

    func testRecoversParametersOnNoisyData() throws {
        let result = try CurveFit.fitFourPL(noisyCurve())
        XCTAssertEqual(result.model.bottom, 8, accuracy: 4)
        XCTAssertEqual(result.model.top, 92, accuracy: 5)
        XCTAssertEqual(result.model.ec50, 0.5, accuracy: 0.12)
        XCTAssertEqual(result.model.hill, 1.6, accuracy: 0.45)
        XCTAssertGreaterThan(result.rSquared, 0.9)
        XCTAssertTrue(result.converged)
    }

    func testExactRecoveryOnCleanData() throws {
        let model = FourPLModel(bottom: 10, top: 80, ec50: 3.0, hill: 2.2)
        let points = (0..<12).map { i in
            let dose = pow(10.0, -2.0 + Double(i) * 0.35)
            return DoseResponsePoint(dose: dose, response: model.evaluate(dose))
        }
        let result = try CurveFit.fitFourPL(points)
        XCTAssertEqual(result.model.bottom, 10, accuracy: 0.5)
        XCTAssertEqual(result.model.top, 80, accuracy: 0.5)
        XCTAssertEqual(result.model.ec50, 3.0, accuracy: 0.15)
        XCTAssertEqual(result.model.hill, 2.2, accuracy: 0.15)
        XCTAssertLessThan(result.rmse, 1e-4)
    }

    func testRejectsTooFewPoints() {
        let points = [DoseResponsePoint(dose: 1, response: 1)]
        XCTAssertThrowsError(try CurveFit.fitFourPL(points)) { error in
            XCTAssertEqual(error as? FitError, .tooFewPoints(1))
        }
    }

    func testRejectsNonPositiveDose() {
        let points = [
            DoseResponsePoint(dose: 0.1, response: 10),
            DoseResponsePoint(dose: 1, response: 20),
            DoseResponsePoint(dose: 10, response: 30),
            DoseResponsePoint(dose: -1, response: 40),
        ]
        XCTAssertThrowsError(try CurveFit.fitFourPL(points))
    }

    func testFlatDataStillFits() throws {
        let points = (0..<8).map {
            DoseResponsePoint(dose: pow(10.0, Double($0) * 0.5 - 2), response: 50)
        }
        let result = try CurveFit.fitFourPL(points)
        XCTAssertLessThan(result.rmse, 1e-6)
    }
}

final class DoseResponseCSVTests: XCTestCase {

    func testParsesHeaderCommentsAndRows() throws {
        let text = """
        # compound A dose response
        dose,response
        0.001,95.2
        0.01, 94.1
        0.1,88.0 # mid-range

        1.0,52.4
        """
        let points = try DoseResponseCSV.parse(text)
        XCTAssertEqual(points.count, 4)
        XCTAssertEqual(points[0].dose, 0.001)
        XCTAssertEqual(points[3].response, 52.4, accuracy: 1e-9)
    }

    func testSkipsMalformedLines() throws {
        let points = try DoseResponseCSV.parse("dose,response\nnot,a,row\n1,2,3\n0.5,10\n")
        XCTAssertEqual(points.count, 1)
    }
}
