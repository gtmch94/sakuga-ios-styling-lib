import XCTest

final class SakugaButtonDemoUITests: XCTestCase {
  func testRaisedTabs() {
    let app = XCUIApplication()
    app.launchArguments = ["tabs"]
    app.launch()
    XCTAssertTrue(app.buttons["Files"].waitForExistence(timeout: 8))
    for title in ["Team", "Home", "Files"] {
      app.buttons[title].tap()
      XCTAssertTrue(app.buttons[title].isSelected)
      XCTAssertTrue(app.staticTexts[title].exists)
    }
  }

  func testSwipeDeckCycle() {
    let app = XCUIApplication()
    app.launchArguments = ["swipe-deck"]
    app.launch()
    let first = app.staticTexts["Impact Frame"]
    XCTAssertTrue(first.waitForExistence(timeout: 8))
    first.swipeRight()
    XCTAssertTrue(app.staticTexts["Impact Frame →"].waitForExistence(timeout: 3))
    app.staticTexts["Yutapon Cubes"].swipeLeft()
    XCTAssertTrue(app.staticTexts["Yutapon Cubes ←"].waitForExistence(timeout: 3))
    XCTAssertTrue(app.staticTexts["Kutsuna Bolt"].exists)
  }

  func testCheckboxChecksAndUnchecks() {
    let app = XCUIApplication()
    app.launchArguments = ["--show-checkbox"]
    app.launch()

    let checkbox = app.buttons["Accept the mission"]
    XCTAssertTrue(checkbox.waitForExistence(timeout: 10), app.debugDescription)
    XCTAssertEqual(checkbox.value as? String, "Unchecked")
    checkbox.tap()
    XCTAssertEqual(checkbox.value as? String, "Checked")
    Thread.sleep(forTimeInterval: 0.3)
    let checked = XCTAttachment(screenshot: app.screenshot())
    checked.name = "SakugaCheckbox-checked"
    checked.lifetime = .keepAlways
    add(checked)

    checkbox.tap()
    XCTAssertEqual(checkbox.value as? String, "Unchecked")
    let unchecked = XCTAttachment(screenshot: app.screenshot())
    unchecked.name = "SakugaCheckbox-unchecked"
    unchecked.lifetime = .keepAlways
    add(unchecked)
  }

  func testToggleFlipsAndShowsReferenceArtwork() {
    let app = XCUIApplication()
    app.launchArguments = ["--show-toggle"]
    app.launch()
    let toggle = app.buttons["Enable effects"]
    XCTAssertTrue(toggle.waitForExistence(timeout: 10), app.debugDescription)
    XCTAssertEqual(toggle.value as? String, "On")
    let idle = XCTAttachment(screenshot: app.screenshot())
    idle.name = "SakugaToggle-idle"
    idle.lifetime = .keepAlways
    add(idle)
    toggle.tap()
    XCTAssertEqual(toggle.value as? String, "Off")
    let flipped = XCTAttachment(screenshot: app.screenshot())
    flipped.name = "SakugaToggle-flipped"
    flipped.lifetime = .keepAlways
    add(flipped)
  }

  func testConfirmButtonRunsAction() {
    let app = XCUIApplication()
    app.launch()

    let confirmButton = app.buttons["Confirm"]
    XCTAssertTrue(confirmButton.waitForExistence(timeout: 10))
    confirmButton.tap()

    let screenshot = XCTAttachment(screenshot: app.screenshot())
    screenshot.name = "SakugaButton-immediate-post-tap"
    screenshot.lifetime = .keepAlways
    add(screenshot)

    let updatedCounter = app.staticTexts.matching(
      NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", "BUTTON ACTIVATIONS", "1")
    ).firstMatch
    XCTAssertTrue(updatedCounter.waitForExistence(timeout: 5), app.debugDescription)
  }

  func testEmbeddedButtonCallback() {
    let app = XCUIApplication()
    app.launchArguments = ["--embedded"]
    app.launch()
    let confirm = app.buttons["Confirm"]
    XCTAssertTrue(confirm.waitForExistence(timeout: 12))
    confirm.tap()
    XCTAssertTrue(app.staticTexts["Tapped"].waitForExistence(timeout: 4))
  }

  func testStepper() {
    let app = XCUIApplication()
    app.launchArguments = ["stepper"]
    app.launch()
    XCTAssertTrue(app.buttons["Increase"].waitForExistence(timeout: 8))
    app.buttons["Increase"].tap()
    // The stepper renders its brackets and digits as separate Text views.
    XCTAssertTrue(app.staticTexts["05"].waitForExistence(timeout: 4), app.debugDescription)
    XCTAssertEqual(app.buttons["Increase"].value as? String, "5")
  }

  func testGalleryNavigation() {
    let app = XCUIApplication()
    app.launch()
    let next = app.buttons["Next"]
    XCTAssertTrue(next.waitForExistence(timeout: 8))
    checkPages(1...21, app: app)
  }
  func testMenuAndGesturePages() {
    let app = XCUIApplication()
    app.launchArguments = ["select"]
    app.launch()
    XCTAssertTrue(app.buttons["Next"].waitForExistence(timeout: 8))
    checkPages(22...30, app: app)
    XCTAssertTrue(app.buttons["Confirm"].exists)
  }
  private func checkPages(_ pages: ClosedRange<Int>, app: XCUIApplication) {
    let next = app.buttons["Next"]
    for index in pages {
      XCTAssertTrue(
        app.staticTexts["\(index) / 30"].exists
          || app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "\(index) / 30"))
            .firstMatch.exists,
        "Page \(index)")
      switch index {
      case 1: app.buttons["Confirm"].tap()
      case 2:
        app.buttons["Enable effects"].tap()
        app.buttons["Enable effects"].tap()
      case 3: app.buttons["Accept the mission"].tap()
      case 4, 7, 21: app.buttons["Files"].tap()
      case 5:
        let center = app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.55))
        center.withOffset(CGVector(dx: -62, dy: 0)).press(
          forDuration: 0.08, thenDragTo: center.withOffset(CGVector(dx: 95, dy: 0)),
          withVelocity: .fast, thenHoldForDuration: 0)
      case 8: Thread.sleep(forTimeInterval: 1)
      case 9, 29: app.buttons["5 stars"].tap()
      case 10: app.buttons["Save"].tap()
      case 11: app.buttons["Tap for help"].tap()
      case 12:
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Tool trace'")).firstMatch.tap()
      case 13: app.buttons["New project"].tap()
      case 16: app.buttons["Overdrive"].tap()
      case 17:
        app.buttons["Open dialog"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 3))
        app.buttons["Cancel"].tap()
      case 20: app.buttons["Actions"].tap()
      case 22:
        app.buttons["sakuga.menu.trigger"].tap()
        XCTAssertTrue(app.buttons["Files"].waitForExistence(timeout: 3))
        app.buttons["Files"].tap()
        XCTAssertEqual(app.buttons["sakuga.menu.trigger"].label, "Files")
      case 23:
        let first = app.staticTexts["01 · Keyframes"]
        first.press(forDuration: 0.15, thenDragTo: app.staticTexts["03 · Compositing"])
        XCTAssertGreaterThan(first.frame.midY, app.staticTexts["02 · In-betweens"].frame.midY)
      case 24: app.buttons["Increase"].tap()
      case 25: app.buttons["Next state"].tap()
      case 26:
        app.buttons["Hold to confirm"].press(forDuration: 1.12)
        XCTAssertTrue(app.staticTexts["Confirmed · 1"].waitForExistence(timeout: 2))
      case 27: app.buttons["+ Incoming"].tap()
      case 28:
        let start = app.staticTexts["Feed · 0"].coordinate(
          withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.08, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 125)))
        XCTAssertTrue(app.staticTexts["Feed · 1"].waitForExistence(timeout: 3))
      case 30: app.staticTexts["Impact Frame"].swipeRight()
      default: break
      }
      if [1, 2, 3, 4, 5, 7, 9, 10, 11, 12, 13, 16, 20, 21, 24, 25, 26, 27, 29, 30].contains(index) {
        Thread.sleep(forTimeInterval: 1.1)
      }
      next.tap()
    }
  }
}
