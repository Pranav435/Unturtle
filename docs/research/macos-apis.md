# macOS API research (Unturtle)

Checked against MacOSX27.2.sdk (host macOS 27.2). `SDK=$(xcrun --sdk macosx --show-sdk-path)`, `F=$SDK/System/Library/Frameworks`.
Swift snippets in sections 1-9 were type-checked with `swiftc -typecheck -swift-version 6 -target arm64-apple-macos14.0` (no errors, no warnings).
"Verified" = confirmed in an SDK header/swiftinterface. "UNVERIFIED" = not confirmable from headers on this machine.

## 1. VNDetectHumanBodyPoseRequest — VERIFIED (headers)

Source: `$F/Vision.framework/Headers/VNDetectHumanBodyPoseRequest.h`, `VNDetectedPoint.h`, `VNRequest.h`.

- Joint names are `VNHumanBodyPoseObservation.JointName` static members (macOS 11+): `.nose`, `.leftEar`, `.rightEar`, `.leftShoulder`, `.rightShoulder`, `.leftElbow`, `.rightElbow`, `.leftWrist`, `.rightWrist` (also `.neck`, `.leftEye`, `.rightEye`, `.root`, hips/knees/ankles).
- Group names: `.all`, `.face`, `.torso`, `.leftArm`, `.rightArm`, `.leftLeg`, `.rightLeg`.
- Retrieval: `observation.recognizedPoints(.all)` returns `[JointName: VNRecognizedPoint]` (throws). `observation.recognizedPoint(.nose)` returns one point (throws). `availableJointNames` lists what is present.
- `VNRecognizedPoint` has `.location` (CGPoint), `.x`, `.y`, `.confidence`.
- Coordinates: normalized [0,1] to the processed image, origin lower-left (stated for `boundingBox` and `regionOfInterest` in `VNObservation.h:83`, `VNRequest.h:158`; points follow the same space). Flip y for SwiftUI/AppKit-top-left drawing: `1 - y`.
- Confidence: documented range [0.0, 1.0] (`VNDetectedPoint.h`). What a missing/undetected joint gets: UNVERIFIED (headers silent). Treat it as "absent from dict, or confidence 0"; always filter `confidence > threshold` (e.g. 0.3) and use `try?` on `recognizedPoint`.
- Revisions: only `VNDetectHumanBodyPoseRequestRevision1 = 1` (macOS 11+). `VNDetectHumanBodyPoseRequest.currentRevision` / `.defaultRevision` also exist (VNRequest.h:94,97).
- Cost per frame on Apple silicon: UNVERIFIED (not documented in headers). Measure it; 640x480 input at ~10-15 fps is the plan.
- Deprecated: old `VNBodyLandmarkKey*` constants (use JointName); `supportedJointNames(forRevision:)` (use `request.supportedJointNames`, macOS 14+).

```swift
let req = VNDetectHumanBodyPoseRequest()
try VNImageRequestHandler(cvPixelBuffer: pb, orientation: .up).perform([req])
guard let obs = req.results?.first else { return }
let pts = try obs.recognizedPoints(.all)
if let n = pts[.nose], n.confidence > 0.3 { let y = 1 - n.y /* top-left */ }
```

## 2. MenuBarExtra (.window style) — VERIFIED (swiftinterface), behavior notes partly UNVERIFIED

Source: `$F/SwiftUI.framework/Modules/SwiftUI.swiftmodule/arm64e-apple-macos.swiftinterface` (MenuBarExtra macOS 13+, `DismissWindowAction` macOS 14+, `menuBarExtraStyle`).

- Dynamic label: use the `label:` closure initializer; it is a normal view re-rendered on state change.
  `MenuBarExtra { Content() } label: { HStack { Image(systemName: "figure"); Text("\(n)") } }.menuBarExtraStyle(.window)`
  Observe state from an `@Observable`/`@State` held by the `App`. The `isInserted:` binding can hide the item.
- Open another window: `@Environment(\.openWindow) var openWindow` then `openWindow(id: "settings")`, with a `Window("Settings", id: "settings") { ... }` scene. `\.dismissWindow` also exists (macOS 14+).
- LSUIElement apps: opened windows do not come to front on their own. Call `NSApp.activate()` (macOS 14+, no args) right after `openWindow`. `activate(ignoringOtherApps:)` is marked "will be deprecated" (`NSApplication.h:222`).
- Dismiss the window-style popover programmatically: no public SwiftUI API found in the interface. Options (UNVERIFIED, community-known): `NSApp.keyWindow?.close()` / `orderOut(nil)` from the popover content, or the third-party MenuBarExtraAccess package. The popover also dismisses itself on outside click. Plan on `NSApp.keyWindow?.close()` and test it.
- Gotcha (UNVERIFIED but widely reported): a `.window`-style MenuBarExtra content view is created lazily on first click, so do not put app startup logic (camera start, timers) inside its `onAppear`. Put it in the `App`/an app-level model.

## 3. Non-activating floating NSPanel — VERIFIED (API spellings), runtime behavior UNVERIFIED

Source: `$F/AppKit.framework/Headers/NSWindow.h`, `NSPanel.h`; `CoreGraphics/Headers/CGWindowLevel.h`.

- `NSWindowStyleMaskNonactivatingPanel = 1<<7`, "only applicable for NSPanel" (NSWindow.h:51). Pass it in `init(contentRect:styleMask:...)`, not afterwards.
- Levels: `.floating` = 3, `.statusBar` = 25, `.popUpMenu` = 101, `.screenSaver` = 1000; `kCGAssistiveTechHighWindowLevel` = 1500. For fullscreen apps `.floating` plus `.fullScreenAuxiliary` is the standard recipe; if it ends up hidden, raise to `.statusBar` (UNVERIFIED which is needed on macOS 27; test over a real full-screen app).
- `collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]` valid (at most one of fullScreenPrimary/Auxiliary/None). New in macOS 13: `.canJoinAllApplications` ("commonly for floating windows and system overlays", NSWindow.h:~97-118); consider adding it.
- `hidesOnDeactivate` (NSWindow), `becomesKeyOnlyIfNeeded` and `isFloatingPanel` (NSPanel.h:15-16) all exist.
- Overriding `canBecomeKey`/`canBecomeMain` in an NSPanel subclass compiles in Swift 6 mode (tested).
- Buttons receive clicks without activating the app in a non-activating panel (AppKit documents the style as exactly this). UNVERIFIED on this machine. Text fields will not get keyboard focus unless the panel can become key.

```swift
final class OverlayPanel: NSPanel {
  override var canBecomeKey: Bool { false }
  override var canBecomeMain: Bool { false }
  init<V: View>(_ v: V) {
    super.init(contentRect: .init(x: 0, y: 0, width: 300, height: 80),
               styleMask: [.nonactivatingPanel, .borderless], backing: .buffered, defer: false)
    level = .floating; collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
    hidesOnDeactivate = false; becomesKeyOnlyIfNeeded = true; isFloatingPanel = true
    isOpaque = false; backgroundColor = .clear
    contentView = NSHostingView(rootView: v)
  }
}
```
Show with `orderFrontRegardless()` (not `makeKeyAndOrderFront`). Also `NSView.acceptsFirstMouse(for:)` exists (NSView.h:225) if a first click is swallowed.

## 4. AVCaptureSession on Mac cameras — VERIFIED (headers)

Source: `$F/AVFoundation.framework/Headers/AVCaptureSessionPreset.h:84-91`, `AVCaptureVideoDataOutput.h:237-244, 284-294`.

- `AVCaptureSession.Preset.vga640x480` (`AVCaptureSessionPreset640x480`, macOS 10.7+). Support depends on the device, so always `if session.canSetSessionPreset(.vga640x480) { session.sessionPreset = .vga640x480 }`, else fall back to `.medium`/`.high` and downscale yourself (UNVERIFIED which Mac cameras reject it).
- Output: `out.videoSettings = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]`; `out.alwaysDiscardsLateVideoFrames = true` (default is already YES). `availableVideoPixelFormatTypes` lists supported formats.
- `out.setSampleBufferDelegate(delegate, queue: serialQueue)`; the queue must be serial and non-nil (else throws NSInvalidArgumentException).
- Swift 6: delegate callback must be `nonisolated` (tested compiles):
  `nonisolated func captureOutput(_ o: AVCaptureOutput, didOutput sb: CMSampleBuffer, from c: AVCaptureConnection)`.
  `CMSampleBuffer`/`CVPixelBuffer` are not Sendable; run Vision inside the callback on the capture queue and hop to `@MainActor` only with a small Sendable result struct (e.g. numbers).
- Run `session.startRunning()` off the main thread (it blocks).
- `AVCaptureDeviceTypeExternal` needs macOS 14; Continuity Camera needs Info.plist opt-in `NSCameraUseContinuityCameraDeviceType` (AVCaptureDevice.h:659).

## 5. SMAppService.mainApp — VERIFIED (header), sandbox/ad-hoc UNVERIFIED

Source: `$F/ServiceManagement.framework/Headers/SMAppService.h:91,172,201,248,283`. macOS 13+.

```swift
let s = SMAppService.mainApp
try s.register()      // throws; status then .enabled or .requiresApproval
try s.unregister()    // app keeps running; error kSMErrorJobNotFound if already unregistered
switch s.status { case .enabled, .notRegistered, .requiresApproval, .notFound: break @unknown default: break }
SMAppService.openSystemSettingsLoginItems()   // send user there for .requiresApproval
```
- Sandboxed app: supported by design (it replaced SMLoginItemSetEnabled, no helper needed for mainApp). Ad-hoc-signed app: UNVERIFIED. Known caveat: the app should live in /Applications (or a stable path) and be re-registered after moves/updates; unsigned/ad-hoc builds may yield `.notFound` or a "can't be verified" prompt. Test on a built copy in /Applications.

## 6. SecTaskCreateFromSelf / SecTaskCopyValueForEntitlement — VERIFIED

Source: `$F/Security.framework/Headers/SecTask.h:74,94` (public macOS header). Compiles from Swift (tested).

```swift
func hasNetworkClient() -> Bool {
  guard let task = SecTaskCreateFromSelf(nil) else { return false }
  let v = SecTaskCopyValueForEntitlement(task, "com.apple.security.network.client" as CFString, nil)
  return (v as? Bool) == true
}
```
Swift memory-manages the returned CF types (no CFRelease). A nil return means error or entitlement absent. The entitlement is read from the code signature, so an ad-hoc signed build keeps the entitlements applied at signing. Gotcha for a "no network" claim in UI: this only reports the entitlement, not actual sandbox enforcement.

## 7. NSAccessibility announcement — VERIFIED

Source: `$F/AppKit.framework/Headers/NSAccessibilityConstants.h:492,608-623`.

```swift
NSAccessibility.post(element: NSApp as Any, notification: .announcementRequested,
  userInfo: [.announcement: "Sit up straight",
             .priority: NSAccessibilityPriorityLevel.high.rawValue])
```
- Priority enum: low = 10, medium = 50, high = 90; spelled `NSAccessibilityPriorityLevel.high` in Swift. The `.priority` value must be the Int (`.rawValue`), since userInfo is `[NSAccessibility.NotificationUserInfoKey: Any]`.
- Header says post it on the application element (`NSApp`); the priority key is "required".

## 8. Camera sandbox / TCC — partly UNVERIFIED (no header source)

- Entitlement `com.apple.security.device.camera` and Info.plist `NSCameraUsageDescription`: well-known, not in SDK headers. UNVERIFIED here; confirm at https://developer.apple.com/documentation/bundleresources/entitlements/com.apple.security.device.camera. Both are required for a sandboxed app; missing usage string crashes at first capture.
- Auth API verified: `AVCaptureDevice.authorizationStatus(for: .video)` and `requestAccess(for: .video)`; statuses notDetermined/restricted/denied/authorized (AVCaptureDevice.h:2146).
- `tccutil reset Camera <bundle-id>`: the tool exists on this machine (`tccutil reset SERVICE [BUNDLE_ID]`). Service name "Camera" UNVERIFIED by me but standard.
- `x-apple.systempreferences:com.apple.preference.security?Privacy_Camera`: I could not find the string in the System Settings bundle on macOS 27.2 (grep found nothing, may be compiled into binaries). UNVERIFIED on macOS 14+ and on 27.2. Test with `open "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera"`.

## 9. AVPlayerItemVideoOutput — VERIFIED; DEPRECATION IN macOS 27 SDK

Source: `$F/AVFoundation.framework/Headers/AVPlayerItemOutput.h:62,173-236`; `$SDK/usr/lib/swift/AVFoundation.swiftmodule/arm64e-apple-macos.swiftinterface:712-717`.

- `AVPlayerItemVideoOutput(pixelBufferAttributes: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])`; `hasNewPixelBuffer(forItemTime:)`; `copyPixelBuffer(forItemTime:itemTimeForDisplay:)` (inout CMTime); `itemTime(forHostTime: CACurrentMediaTime())` (header explicitly recommends it as the CVDisplayLink replacement). Add with `item.add(output)`.
- DEPRECATED (Swift only, deprecated at macOS 27.0): `init(pixelBufferAttributes: [String: Any]?)` and `copyPixelBuffer(forItemTime:itemTimeForDisplay:)`. Replacements (macOS 26+): `init(pixelBufferAttributes: CVPixelBufferAttributes)` and `pixelBufferAndDisplayTime(forItemTime:) -> (pixelBuffer: CVReadOnlyPixelBuffer?, itemTimeForDisplay: CMTime)`. With deployment target 14 the old calls compile with no warning (deprecation is at 27.0); gate new ones with `if #available(macOS 26, *)`. Recommended: use old API for now behind a small wrapper.
- Timer vs display link: Timer works; also note `NSView/NSWindow/NSScreen.displayLink(target:selector:)` exists on macOS 14+ (CADisplayLink), so a display link is available too. For pose detection at ~10 fps a `Timer`/`Task.sleep` loop is simpler. UNVERIFIED claim that a Timer is "sufficient"; it is a design choice.
- `AVPlayer.seek(to:toleranceBefore:toleranceAfter:)` exists, marked `NS_SWIFT_NONISOLATED` (AVPlayer.h:336), so callable from any context; async completion variant exists (line 363).

## 10. Deprecations and workspace notifications

Deprecated / changed relevant to this app (SDK 27.2):
- `AVPlayerItemVideoOutput.init(pixelBufferAttributes:)` and `copyPixelBuffer(...)`: see section 9.
- `NSApplication.activateIgnoringOtherApps(_:)`: "will be deprecated"; use `NSApp.activate()` (macOS 14+).
- Old Vision `VNBodyLandmarkKey*` constants: deprecated since macOS 11.
- `AVCaptureConnection.videoOrientation`: deprecated macOS 14; use `videoRotationAngle` (AVCaptureSession.h:1101-1111).
- Nothing deprecated found for: VNDetectHumanBodyPoseRequest, MenuBarExtra, NSPanel/non-activating style (only the old `NSNonactivatingPanelMask` alias), SMAppService.mainApp, SecTask, NSAccessibility.post.

NSWorkspace notifications (`$F/AppKit.framework/Headers/NSWorkspace.h:322-330`; use `NSWorkspace.shared.notificationCenter`, NOT `NotificationCenter.default`): VERIFIED
- `NSWorkspace.willSleepNotification`, `.didWakeNotification`, `.screensDidSleepNotification`, `.screensDidWakeNotification`, `.sessionDidBecomeActiveNotification`, `.sessionDidResignActiveNotification` (all compile).
- Session resign = fast user switching, not screen lock. Screen lock is separate.

Screen lock: `DistributedNotificationCenter.default()` with names `com.apple.screenIsLocked` / `com.apple.screenIsUnlocked`. UNVERIFIED: not declared in any SDK header (undocumented, widely used; compiles as `Notification.Name("com.apple.screenIsLocked")`). Treat as best-effort; also stop the camera on `screensDidSleep` and `willSleep`.
