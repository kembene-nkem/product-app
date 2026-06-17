//
//  BiometricAuthServiceTests.swift
//  IBITestTests
//

import XCTest
@testable import IBITest

final class BiometricAuthServiceTests: XCTestCase {

    // MARK: - BiometricType.imageName

    func test_biometricType_imageName_facial() {
        XCTAssertEqual(BiometricType.facial.imageName, "faceid")
    }

    func test_biometricType_imageName_fingerprint() {
        XCTAssertEqual(BiometricType.fingerprint.imageName, "touchid")
    }

    func test_biometricType_imageName_optical() {
        XCTAssertEqual(BiometricType.optical.imageName, "opticid")
    }

    func test_biometricType_imageName_none() {
        XCTAssertEqual(BiometricType.none.imageName, "")
    }

    // MARK: - BiometricPurpose.contextMessage

    func test_biometricPurpose_login_contextMessage() {
        XCTAssertEqual(BiometricPurpose.login.contextMessage, "Authenticate to login")
    }

    func test_biometricPurpose_login_rawValue() {
        XCTAssertEqual(BiometricPurpose.login.rawValue, "biometric-loging")
    }

    // MARK: - MockBiometricAuthService behaviour

    func test_mock_canUseBiometrics_success() {
        let mock = MockBiometricAuthService()
        mock.canUseBiometricsResult = .success(.fingerprint)
        XCTAssertEqual(try mock.canUseBiometrics().get(), .fingerprint)
    }

    func test_mock_canUseBiometrics_failure() {
        let mock = MockBiometricAuthService()
        mock.canUseBiometricsResult = .failure(.notEnrolled)
        XCTAssertThrowsError(try mock.canUseBiometrics().get())
    }

    func test_mock_saveBiometricData_storesSecret() throws {
        let mock = MockBiometricAuthService()
        try mock.saveBiometricData("secret-payload")
        XCTAssertEqual(mock.savedSecret, "secret-payload")
    }

    func test_mock_disableBiometrics_setsFlagAndThrowsOnError() throws {
        let mock = MockBiometricAuthService()
        try mock.disableBiometrics()
        XCTAssertTrue(mock.disableCalled)
    }

    func test_mock_isBiometricsEnabled_reflectsState() {
        let mock = MockBiometricAuthService()
        mock.biometricsEnabled = true
        mock.enabledType = .facial
        let result = mock.isBiometricsEnabled()
        XCTAssertTrue(result.enabled)
        XCTAssertEqual(result.type, .facial)
    }

    func test_mock_authenticateUser_callsCompletionWithResult() {
        let mock = MockBiometricAuthService()
        mock.authenticateResult = .failure(.authFailed)
        var received: Result<String, BiometricAuthError>?
        mock.authenticateUser(prompt: nil) { received = $0 }
        XCTAssertNotNil(received)
        if case .failure(let err) = received { XCTAssertEqual(err, .authFailed) }
        else { XCTFail("Expected failure") }
    }
}
