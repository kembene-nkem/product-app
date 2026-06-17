//
//  FormManagerTests.swift
//  IBITestTests
//

import XCTest
@testable import IBITest

final class FormManagerTests: XCTestCase {

    private var manager: FormManager!

    override func setUp() {
        super.setUp()
        manager = FormManager()
    }

    // MARK: - setValue / getValue

    func test_setValue_storesAndRetrieves() {
        manager.setValue("hello", for: "name")
        XCTAssertEqual(manager.getValue(fieldName: "name"), "hello")
    }

    func test_getValue_returnsNil_forUnknownField() {
        XCTAssertNil(manager.getValue(fieldName: "missing"))
    }

    func test_getValueOrThrow_returnsValue_whenPresent() throws {
        manager.setValue("abc", for: "key")
        XCTAssertEqual(try manager.getValueOrThrow(fieldName: "key"), "abc")
    }

    // MARK: - usingDefaultValues

    func test_usingDefaultValues_setsInitialValues() {
        manager.usingDefaultValues(values: ["email": "test@test.com"])
        XCTAssertEqual(manager.getValue(fieldName: "email"), "test@test.com")
    }

    func test_usingDefaultValues_doesNotOverrideExisting() {
        manager.setValue("existing@test.com", for: "email")
        manager.usingDefaultValues(values: ["email": "default@test.com"])
        XCTAssertEqual(manager.getValue(fieldName: "email"), "existing@test.com")
    }

    // MARK: - required validator

    func test_validateField_required_emptyString_returnsError() {
        manager.register([.required()], for: "name")
        manager.setValue("", for: "name")
        let errors = manager.validateField("name")
        XCTAssertFalse(errors.isEmpty)
    }

    func test_validateField_required_whitespaceOnly_returnsError() {
        manager.register([.required()], for: "name")
        manager.setValue("   ", for: "name")
        let errors = manager.validateField("name")
        XCTAssertFalse(errors.isEmpty)
    }

    func test_validateField_required_nonEmpty_returnsNoError() {
        manager.register([.required()], for: "name")
        manager.setValue("Alice", for: "name")
        XCTAssertTrue(manager.validateField("name").isEmpty)
    }

    // MARK: - minLength validator

    func test_validateField_minLength_tooShort_returnsError() {
        manager.register([.minLength(8)], for: "password")
        manager.setValue("abc", for: "password")
        XCTAssertFalse(manager.validateField("password").isEmpty)
    }

    func test_validateField_minLength_exactLength_passes() {
        manager.register([.minLength(4)], for: "password")
        manager.setValue("abcd", for: "password")
        XCTAssertTrue(manager.validateField("password").isEmpty)
    }

    func test_validateField_minLength_customMessage() {
        manager.register([.minLength(5, message: "Too short!")], for: "pin")
        manager.setValue("ab", for: "pin")
        let errors = manager.validateField("pin")
        XCTAssertEqual(errors.first, "Too short!")
    }

    // MARK: - email validator

    func test_validateField_email_validAddress_passes() {
        manager.register([.email()], for: "email")
        manager.setValue("user@example.com", for: "email")
        XCTAssertTrue(manager.validateField("email").isEmpty)
    }

    func test_validateField_email_invalidAddress_returnsError() {
        manager.register([.email()], for: "email")
        manager.setValue("not-an-email", for: "email")
        XCTAssertFalse(manager.validateField("email").isEmpty)
    }

    func test_validateField_email_missingTLD_returnsError() {
        manager.register([.email()], for: "email")
        manager.setValue("user@example", for: "email")
        XCTAssertFalse(manager.validateField("email").isEmpty)
    }

    // MARK: - Multiple validators chained

    func test_validateField_multipleValidators_allMustPass() {
        manager.register([.required(), .minLength(8), .email()], for: "email")
        manager.setValue("ab", for: "email")
        let errors = manager.validateField("email")
        XCTAssertEqual(errors.count, 2) // minLength + email (required passes because "ab" is non-empty)
    }

    // MARK: - isValid

    func test_isValid_allFieldsPass_returnsTrue() {
        manager.register([.required()], for: "name")
        manager.register([.email()], for: "email")
        manager.setValue("Alice", for: "name")
        manager.setValue("alice@example.com", for: "email")
        XCTAssertTrue(manager.isValid())
    }

    func test_isValid_oneFieldFails_returnsFalse() {
        manager.register([.required()], for: "name")
        manager.register([.email()], for: "email")
        manager.setValue("Alice", for: "name")
        manager.setValue("not-valid", for: "email")
        XCTAssertFalse(manager.isValid())
    }

    func test_isValid_updatesValidProperty() {
        manager.register([.required()], for: "name")
        manager.setValue("", for: "name")
        manager.isValid()
        XCTAssertFalse(manager.valid)

        manager.setValue("Alice", for: "name")
        manager.isValid()
        XCTAssertTrue(manager.valid)
    }

    // MARK: - clearErrors

    func test_clearErrors_removesErrorsForField() {
        manager.register([.required()], for: "name")
        manager.setValue("", for: "name")
        manager.validateField("name")
        XCTAssertFalse(manager.fieldErrors["name"]!.isEmpty)

        manager.clearErrors(for: "name")
        XCTAssertTrue(manager.fieldErrors["name"]!.isEmpty)
    }

    // MARK: - fieldErrors published

    func test_validateField_populatesFieldErrors() {
        manager.register([.required()], for: "bio")
        manager.setValue("", for: "bio")
        manager.validateField("bio")
        XCTAssertFalse(manager.fieldErrors["bio"]?.isEmpty ?? true)
    }
}
