# Utility features for Unturtle: what actually helps, what is feasible

Researched Mon 2 Nov 2026 on macOS 27.2 (SDK 27.2). Scope was widened mid-task: section 1 is the main deliverable and covers any platform; section 2 is cut to the APIs the top-10 features need. Anything not confirmed is marked `UNVERIFIED`.

How to read the evidence labels: **[vendor]** is the product's own page (it tells us the feature exists, not that it works). **[study]** is a published paper or review. **[user]** is a user review or issue. **[probe]** is something I ran on this Mac in a sandboxed test app. **[header]** is the macOS 27.2 SDK header.

Caveat on user voice: I did not find Reddit or Hacker News threads for these apps (searches returned none), and the App Store listings for SitApp and Pandan have almost no reviews. The "what users say" evidence below is therefore thin (a handful of Setapp, App Store and GitHub-issue items). The top-10 and uninstall-5 lists are my **synthesis**, not counted frequencies. Treat the ordering as a judgement, and the frequency claim as `UNVERIFIED`.

---

## 1. What helps, and what is worth building

### 1.1 What the research says (the part that should steer the roadmap)

| Finding | Source | What it means for Unturtle |
|---|---|---|
| Computer prompts to break up sitting cut objectively measured sitting by about 12.5 min per workday (95% CI -18.1 to -6.8) and added about 1,030 steps per day. 18 studies, 1,164 office workers. Effects are small and short-term; long-term evidence is weak. | [study] Systematic review and meta-analysis, PMC12164069 | Prompts work a little. Expect minutes per day, not a transformation. Do not oversell. |
| Sit-stand desks cut workplace sitting by about 84 to 116 min per day (low-quality evidence). Walking strategies showed no significant effect (one study). Information alone did not work. Multi-component interventions reduced sitting and prolonged-sitting bouts short and medium term. Health effects "still unproven". | [study] Cochrane CD010912 (Shrestha et al., 2018) | A sit-stand mode is the single largest evidenced lever, but only for people who own a desk. Combine prompts with something physical, not information. |
| More frequent breaks in sedentary time were associated with smaller waist circumference, independent of total sitting. n=168, cross-sectional, so association only. | [study] Healy et al., Diabetes Care 31(4):661-666, 2008 | Supports "break up long sits" as the right unit, which justifies tracking the longest unbroken sit. Not proof of cause. |
| Apple Watch stand nudge raised the chance of standing by up to 49.5% (over 60% for people over 75); users who regularly close rings responded almost 3x more. Observational (regression discontinuity), 160,000+ people. | [study] Science Advances 2023, via NeurIPS 2022 listing | A timely nudge based on actual sitting time, not a fixed clock, is the best-evidenced product pattern. |
| Apple's Stand Hour is credited at about 97.5 steps or 100 kJ in the hour. It is undetermined whether more Stand Hours lowers disease risk. | [study] Lyons et al., JMIR Formative Research 2024 | Even Apple's metric is a proxy. A camera "was away at least N min" proxy is comparable. |
| Fitbit's hourly reminder asks for 250 steps at the 50-minute mark. No controlled study found. | [user] Android Central review | Product pattern only; no evidence. |
| 20-20-20: a small before/after study (n=29) found symptoms fell during two weeks of reminders and the benefit was not maintained a week after they stopped. A separate small trial (n=30, tablet reading) found 20-second breaks not therapeutic and suggested longer or differently timed breaks. | [study] Aston 2022; Johnson and Rosenfield (via Review of Optometry) | Evidence is mixed and thin. Cheap to include, wrong to promise. |
| Upright GO 2 pilots: upright time rose from 68.9% to 78.5% during vibration training (residents, pilot); neck posture improved sitting and standing in Parkinson's (n=25, lab); no result found for the Columbia low-back-pain trial; whether gains persist with the device off is unclear. Vendor claims ("92%", "clinically validated") not backed by any source I found. | [study] PMC12292650; PubMed 34656009; ClinicalTrials NCT03769246 | Real-time feedback shifts posture while it is on. Retention is unproven. Do not claim lasting correction. |
| Multi-week trials on habituation or alert fatigue for posture feedback: none found. One adjacent number is already in SOURCES.md: reminder acceptance fell 30% per extra reminder (clinicians). | [study] Ancker 2017 (SOURCES.md #3) | Fewer, better-timed prompts beat more prompts. Habituation is a real risk, with no direct posture evidence. `UNVERIFIED` for posture. |
| Laptops produce more neck flexion than desktops; a low screen forces flexion; raising the screen toward eye level reduces it. Evidence for an exact ideal height is weak and conflicting; no study on viewing distance found. A neutral monitor angle versus severe tilt was associated with about 3x neck-discomfort odds (n=169, association). | [study] CDC-hosted laptop posture study; Work journal studies (Kothiyal; Straker 2000) | A camera-too-low hint is defensible for laptops. Specific numbers are not. |
| Sitting on a sofa or bed gave significantly more neck flexion than a low table (n=20). | [study] Work 2019 (WOR-192942) | Supports a "this setup differs from your baseline" cue, nothing stronger. |

### 1.2 What the competitors actually ship

All from official pages unless noted.

| App | Concrete features | Notes on what users say |
|---|---|---|
| **Stretchly** (hovancik/stretchly README) | Mini breaks (default 20 s every 10 min) and long breaks (5 min every 30 min); postpone/skip; strict mode; **pause menu: 30 min, 1 h, 2 h, 5 h, "Until morning", "Indefinitely"**; natural breaks (pause after idle, default 5 min); pauses while Do Not Disturb is on; app exclusions (pause while listed apps run); breaks on all screens or one chosen screen; global shortcuts; CLI; Alfred and Raycast. README lists **no** statistics, meeting detection or weekly schedule. | [user] GitHub issue #1366: break pop-ups during Zoom/Teams calls; the app-based pause did not work in strict mode and the user's workaround kept Stretchly permanently paused because Teams stays open as a chat app. Fixed by #1438. |
| **LookAway** (lookaway.com docs) | Office Hours (when reminders may appear); Planned Breaks (lunch, walk); **Smart Pause** on meetings and calls (camera or mic activity; per-mic and per-app exclusions), video playback (frontmost only or also background), Deep Focus Apps (three modes: foreground and fullscreen, foreground, when open), fullscreen gaming, screen recording and sharing (OBS, QuickTime, Zoom share); break delay after activity ends (1, 2, 5 min); Stats (app usage, Screen Score); Automations (run a Shortcut or AppleScript); Focus Filters; iPhone/iPad sync; Apple Calendar pausing (v1.13, via AlternativeTo news). | Smart Pause is the most developed of any app surveyed. An older release note called screen-share detection beta and said it missed QuickTime recordings; current docs list QuickTime. |
| **Time Out (Dejal)** | Normal, micro and custom breaks; fixed times or around calendar events; limit to hours and days; menu bar pause; natural breaks (time away resets the timer); rules to postpone or skip for specific apps, calendar events, **Focus**, or fullscreen apps; meeting scripts for FaceTime, Teams, Zoom; per-display themes; Break Actions (AppleScript, shell, Automator); optional activity statistics. No Shortcuts mentioned. | No complaints found. |
| **BreakTimer** (README) | Break length and frequency; notification or fullscreen; **working hours**; custom messages; idle-aware countdown restart. Nothing else listed. | None found. |
| **Pandan** (App Store) | Menu bar timer of active Mac use; activity detection (mouse and keyboard; pauses when idle); optional gentle reminders; session history; "continue last session" within 10 min; global shortcut; **Shortcuts action "Get Total Duration Today"**; option to shake the menu bar icon as the only notification; strong accessibility support (VoiceOver, Voice Control, Reduced Motion). Free, macOS 26+. | [user] Four App Store reviews: reminder "fades away without needing to be dismissed" ("I don't have to click it shut"); someone uses it for 20-20-20 alerts and calls it the best on Mac; someone with ADHD calls the always-visible timer "a game changer". |
| **Workrave** (workrave.org/about) | Microbreaks (about 30 s every 3 min), rest breaks (about 10 min every 45 min), **daily limit**, statistics (breaks taken, ignored, postponed; usage by day, week, month), exercises during rest breaks, warning that moves out of the way and can enforce a break if ignored. | Forced breaks are configurable. The forced-break behaviour is the likeliest source of meeting-time irritation, but I found no confirming report (`UNVERIFIED`). |
| **Dorso / Posturr** (tldev/dorso README) | Camera (Vision) or AirPods motion; progressive screen blur; **five sensitivity levels**; **dead zone (five levels)**; recalibrate from the menu bar; **multi-display** blur; "blur when away"; **"pause on the go"** (pauses when the laptop display is the only screen); analytics dashboard mentioned but not described; Compatibility mode because the default blur uses a private CoreGraphics API. | README says it needs adequate light and a clear view of upper body or face. No Hacker News or issue evidence found on false positives (`UNVERIFIED`). |
| **SlouchSniper** (Setapp page) | Camera after calibration; dims screen when leaning forward or slumping; less-frequent notification mode; slider for slouch alert delay; **Posture History** graph "to show when your form tends to decline during the day"; on-device. | [user] Setapp, 40 ratings (85%): "stopped working after a little while and it's a bit buggy"; "started picking up a picture in my background, thinking that that was me slouching"; "had to bend really far down for it to even recognize I am moving"; "Even as-is, it works great". |
| **SitApp** (App Store, Capterra, Product Hunt) | Camera, about 3-minute setup, learns your posture; visual or voice alerts; **daily streaks and weekly trends**; free up to 60 min per day, Pro about $3.99/month. Mac App Store listing needs Apple silicon. | Review volume near zero (0 on Capterra, 2 on Product Hunt). |
| **Nekoze**, **Posture Pal**, **Upright GO** | SOURCES.md lists them (Nekoze camera, last update 2022; Posture Pal AirPods motion, no camera; Upright GO 2 wearable, about $99.95). A search for Nekoze and Posture Pal returned nothing usable. | Features and reviews `UNVERIFIED` beyond the SOURCES.md one-liners. For Upright, see the pilot studies in 1.1. |

Wearables, for the wider view: Apple Watch stand reminder (see 1.1) fires about 10 minutes before the hour if you have not stood; Fitbit's version asks for 250 steps. Both are tied to **actual inactivity**, not a fixed clock, which is the pattern Unturtle can copy because the camera knows when you left.

### 1.3 Ranked: the 10 features most often cited as making these apps worth keeping

Synthesis of 1.2, ordered by how many apps ship it and how directly users or docs call it out. Not counted frequencies.

1. **Smart pausing for meetings, calls, screen share and fullscreen video** (LookAway's lead feature; Time Out rules; the Stretchly call-pop-up issue shows what happens without it).
2. **A quick pause menu with durations and "until tomorrow/morning"** (Stretchly, Time Out, menu-bar pause everywhere).
3. **Idle and "natural break" handling**: time away counts as a break and resets the clock (Stretchly, Time Out, BreakTimer, Pandan).
4. **Gentle, self-dismissing prompts** instead of modal ones (Pandan reviewer; Workrave's warning that moves aside).
5. **Sensitivity, dead-zone and delay controls** (Dorso's two controls; SlouchSniper's delay slider).
6. **Time-of-day insight**: "when you decline during the day" (SlouchSniper history; SitApp weekly trends; Workrave stats).
7. **Work hours / schedules** (BreakTimer, LookAway Office Hours, Time Out hours and days).
8. **Menu bar visibility of status/time** (Pandan's whole premise; Stretchly tray).
9. **Fast, low-friction calibration and recalibrate** (Dorso menu bar recalibrate; SitApp 3-minute setup).
10. **Multi-display awareness and camera/setup robustness** (Dorso multi-display and "pause on the go"; SlouchSniper's background-picture false positive).

Runners-up: automation hooks (Time Out Break Actions, LookAway Automations, Pandan Shortcut), eye-rest reminders (Pandan reviewer), daily limit (Workrave).

### 1.4 Ranked: the 5 most common reasons people stop using them

Evidence is thin, so this is partly inference. Each reason carries its evidence.

1. **Interruptions at the wrong moment** (calls, presenting, flow). Evidence: Stretchly #1366; Workrave enforced breaks; LookAway built Smart Pause to answer it.
2. **False or confusing detections** (camera apps). Evidence: SlouchSniper reviews (background picture, "stopped working", needs an exaggerated bend). The "stop trusting it" failure.
3. **Too many reminders; habituation**. Evidence: Ancker 30% drop per extra reminder (SOURCES.md); Aston benefit vanished when reminders stopped. `UNVERIFIED` as a posture-app uninstall driver.
4. **Forced or hard-to-dismiss breaks** (strict modes, fullscreen takeovers). Evidence: Stretchly strict-mode issue; Workrave enforcement.
5. **Resource or reliability cost** (large install, buggy, stops working). Evidence: PCLinuxOS review of Stretchly (about 180 MB); SlouchSniper "a bit buggy". Weakest of the five.

### 1.5 Candidate features: impact against build cost

Build cost is for Unturtle as it stands (Session already produces away/unsure states, a ladder, a Break panel, `HistoryStore`, `UserDefaults` settings). Impact is my judgement from 1.1 to 1.4; the "evidence" column says how much supports it.

| # | Candidate | Real-world impact | Evidence | Cost | Verdict |
|---|---|---|---|---|---|
| 1 | **Meeting/call-aware pausing** (mic input running + call app frontmost; keeps manual toggle) | High: stops the top uninstall reason | [user]/[vendor] strong; no trial | S-M | **Build.** Reverses DECISIONS #6 (manual only); needs a new decision. |
| 2 | **Pause menu** (30 min, 1 h, until tomorrow, in menu bar and popover) | High | [vendor] every competitor | S | **Build first.** |
| 3 | **Stand/move prompts based on sitting time**, not a fixed clock | High: the best-evidenced pattern | [study] Science Advances; prompts meta-analysis | M | **Build.** Reuse the Break ladder, trigger on "seated N min". |
| 4 | **Sitting time and longest unbroken sit** (camera knows when you are away) | Medium-high; is the data behind #3 and #6 | [study] Healy (association) | M | **Build** (needs an "away" ledger in `HistoryStore`; the camera must be on for it to count). |
| 5 | **Idle/away resets the sit clock** (natural break) | Medium-high | [vendor] 4 apps | S | **Build** with #3; it falls out of the away state. |
| 6 | **"When in the day you slouch" and weekly trend** | Medium | [vendor] SlouchSniper, SitApp | M | **Build, simple**: hour-of-day histogram plus 7-day view. No score (guardrail 8). |
| 7 | **Camera picker incl. Continuity Camera** | Medium: prerequisite for correct detection on desks with a monitor webcam | [header] | S | **Build.** |
| 8 | **Sit-stand desk mode** (second baseline for standing) | High for desk owners, zero for others | [study] Cochrane sit-stand 84-116 min/day | M | **Build later**, gated on a "I have a standing desk" setting. Calibration exists; need a second baseline and a switch. |
| 9 | **Workstation setup check** (camera or screen too low, too close, poor light) as a one-time hint during calibration | Medium, once | [study] weak and conflicting | M | **Narrow version only:** a single calibration-time hint (face too small = close; face box low = camera low; luminance low = dim). Not a continuous feature. |
| 10 | **Eye rest (20-20-20) tied to Leaning in** | Low-medium | [study] mixed, thin | S | **Optional**, cheap: after N min of Leaning in, a plain "look 20 feet away for 20 seconds". Do not claim eye-health outcomes. |
| 11 | **Shortcuts/App Intents** (pause N min, start break, get today's stats) | Medium for power users, low for most | [vendor] Pandan, LookAway | S-M | **Build one or two intents** (pause, today's stats). |
| 12 | **Work hours/schedule** | Medium | [vendor] 3 apps | S-M | Build the minimal form: weekday start and end; outside it the camera stays off. Privacy-positive. |
| 13 | **Focus-mode awareness** | Low-medium | [vendor] Time Out, LookAway | M | Only via Focus Filter (see 2.6); skip the authorization route. |
| 14 | **End-of-day summary notification** | Low | none | S-M | **Over-engineering for now.** Adds a permission prompt and a second surface (decision 2 chose no Notification Center). The Today window already shows it. |
| 15 | **Goals and streaks** | Low, and risky | SitApp ships it; no outcome evidence | M | **Over-engineering.** Streaks reward guilt and clash with the "no posture score" rule. |
| 16 | **Habit coaching over weeks (tightening lines)** | Unknown | none; no multi-week posture-feedback trial found | L | **Over-engineering** until there is a dataset. The existing Loosening plus Ladder is already adaptive. |
| 17 | **Adaptive break timing** | Already the product's core | SOURCES.md safe claim | n/a | Exists; improve through #3, not new machinery. |

**Suggested build order by impact per cost:** 2, 5, 1, 7, 3, 4, 6, 12, 11, 9, then 8. Hold 10. Defer 13 to a Focus Filter. Cut 14, 15, 16.

---

## 2. macOS feasibility under App Sandbox (camera entitlement only, no network)

Only the APIs the top features need. **[probe]** means I built a tiny app bundle signed ad hoc with exactly `app-sandbox` and `device.camera`, ran it, and confirmed the container `~/Library/Containers/test.sbxprobe` was created. The probe ran on this Mac (macOS 27.2) with the camera idle and a Teams and Zoom virtual audio device installed. The probe's parent process was a terminal-launched shell, which matters for TCC results (noted per row).

| Feature | API | Sandbox OK? | Extra entitlement / prompt | Cost | Pitfalls |
|---|---|---|---|---|---|
| **Mic in use by any app** | CoreAudio `kAudioDevicePropertyDeviceIsRunningSomewhere` (`'gone'`) per input device, plus a property listener | **Yes** [probe]: returned 0 with no error for every device | None; no mic prompt because Unturtle never opens the mic | S | Check only devices with input streams (the speakers read 1 while audio plays). Virtual devices (Zoom, Teams) appear as input devices [probe], so they can be a call signal. Bluetooth headsets and aggregate devices need care. Not tested while a call was live. |
| **Camera in use by another app** | CoreMediaIO `kCMIODevicePropertyDeviceIsRunningSomewhere` | **Yes** [probe]: all four devices returned 0, no error | None | S | The header says "running in at least one process", which includes Unturtle itself [header]. Whether "someone else too" is distinguishable: **no direct way**; no per-process list exists in public API. Workaround: read the property only while Unturtle's own capture is stopped, or rely on mic and frontmost app. Not tested with the camera live (`UNVERIFIED`). |
| **Screen sharing / recording active** | No public signal. The purple menu bar indicator is system-drawn; `CGSessionCopyCurrentDictionary` returns session info (callable [probe]) but no sharing key I could identify; ScreenCaptureKit lets an app capture, not observe others (`SCContentSharingPicker` is for the app's own capture) | Nothing to call | Reading other apps' window names needs Screen Recording permission (`CGPreflightScreenCaptureAccess`, [header]); that is an invasive prompt for a posture app | n/a | Not feasible cleanly. Proxy: call app frontmost plus mic running. `CGWindowListCreateImage` is marked "use ScreenCaptureKit instead" [header]. The probe's window-name counts are not trustworthy because the parent process may hold Screen Recording permission. |
| **Call app frontmost; fullscreen video / presenting** | `NSWorkspace.shared.frontmostApplication?.bundleIdentifier` (works [probe]); notification `didActivateApplicationNotification`; `IOPMCopyAssertionsByProcess` for `PreventUserIdleDisplaySleep` | **Yes** [probe]: IOPM call returned success sandboxed with a full per-pid list | None | S-M | The IOPM list gives a pid and an assertion name (for example `Caffeinator`, `VoiceOver.isSpeaking` appeared), not a bundle id, so map pid to app via `NSRunningApplication`. Plenty of non-video apps hold the assertion (VoiceOver's `isSpeaking` does; relevant for this project's user). Treat it as "possibly presenting", never as proof. Bundle-id lists for Zoom, Teams, Meet and FaceTime need maintenance. Meet runs in a browser: only mic signals reveal it. |
| **Focus mode on** | (a) `INFocusStatusCenter.default.focusStatus.isFocused` (macOS 12+, `authorizationStatus`, `requestAuthorization`); (b) a `SetFocusFilterIntent` (App Intents, macOS 13+) the user adds in System Settings > Focus | (a) callable sandboxed; status reads **0 (notDetermined)** [probe]. (b) is system-delivered, `SetFocusFilterIntent` exists in the SDK [header] | (a) Apple documents a first-use permission prompt; whether a `com.apple.developer.focus-status` entitlement is required on macOS: **`UNVERIFIED`** (the Apple page 404'd; I did not run `requestAuthorization`). (b) no entitlement known | (a) S, (b) M | Prefer (b): no authorization prompt, no entitlement, and it is what LookAway offers (Focus Filters). Forum report says (a) cannot be observed with KVO; polling needed. |
| **User idle time** | `CGEventSource.secondsSinceLastEventType(.combinedSessionState, ...)` | **Yes** [probe]: returned live seconds | None (no Input Monitoring prompt for this call) | S | Idle is not "away from desk" (reading a long page is idle but seated). Combine with the camera's away state, which is the better signal for sitting time. |
| **Low Power Mode / battery** | `ProcessInfo.isLowPowerModeEnabled` (macOS 12+, notification `NSProcessInfoPowerStateDidChange`) [header]; `IOPSCopyPowerSourcesInfo` | LPM property works [probe]; the IOPS snapshot call was left out of the final probe run after a crash I traced to a different line (double release), so IOPS in the sandbox is `UNVERIFIED` | None | S | Only worth it to lower the camera frame rate; not a pause trigger. Dorso's "pause on the go" (laptop screen only) is a different idea and can be done with `NSScreen.screens.count`. |
| **App Intents / Shortcuts** (pause N min, start break, get today's stats) | `AppIntent`, `AppShortcutsProvider`, `AppShortcut` [header, SDK 27.2] | **Yes** in principle: App Intents run inside the app's own sandbox, no extra entitlement (`UNVERIFIED`: I did not build and run one) | None known | S-M | The intent runs in-process only when the app is running or launched by the system; it must talk to the live `AppModel` (a shared singleton). Return plain values (a duration, counts), not a score. Needs the app to be launched once for Shortcuts to index. |
| **Camera choice incl. Continuity Camera** | `AVCaptureDevice.DiscoverySession` with `.builtInWideAngleCamera` (macOS 10.15+) and `.external` (macOS 14+); Continuity Camera has its own device type on macOS 14+ (`UNVERIFIED`: I did not read its header line); `AVCaptureDevice.userPreferredCamera` and `systemPreferredCamera` (macOS 13+) [header] | Yes; the existing camera entitlement covers all camera devices | None | S | Observe `systemPreferredCamera` with KVO and switch the session input [header says this explicitly]. Continuity cameras appear and vanish with the phone. `.externalUnknown` is the pre-14 name and was replaced by `.external` (`UNVERIFIED`: deprecation text not read). Persist the camera's `uniqueID` in `UserDefaults`, not an index. |
| **Local notifications** (daily summary) | `UNUserNotificationCenter` | Yes, sandbox-compatible (`UNVERIFIED`: not probed) | Authorization prompt on first request; no entitlement | S | Only matters if the end-of-day summary is built (ranked over-engineering). Conflicts with decision #2 (no Notification Center). |
| **Native `Settings` scene with tabs; `MenuBarExtra` submenus** | `Settings { TabView ... }`; `SettingsLink` and `@Environment(\.openSettings)` exist [header, macOS 14+]. `MenuBarExtra` with `.menuBarExtraStyle(.menu)` supports `Menu("Pause") { Button("30 min") ... }` | Yes, pure SwiftUI, no sandbox impact | None | S | The current app uses a `Window` scene with id "settings" and `openWindow("settings")`; `Settings` gives the standard Cmd+, and a tabbed look but the current `MenuBarExtra` is the `.window` style (decision 4 popover). Native submenus work in `.menu` style only; in a `.window` popover, build the pause choices as a SwiftUI `Menu` or buttons inside the popover instead (`UNVERIFIED`: not built). |

### Deprecated or changed (macOS 15 to 27)

- `CGWindowListCreateImage` and related capture calls: header says use ScreenCaptureKit [header]. Window-name reads for other apps need Screen Recording permission (`CGPreflightScreenCaptureAccess`) [header].
- `AVCaptureDevice.userPreferredCamera` / `systemPreferredCamera` (macOS 13) are the supported way to follow the system's camera choice, including Continuity Camera [header].
- `.external` device type is the macOS 14 name; older `.externalUnknown` should not be used on the 14+ target (`UNVERIFIED`).
- `INFocusStatusCenter` is macOS 12+ and has no newer replacement in the SDK; the Focus Filter intent is the macOS 13+ route [header].
- Existing note in `docs/research/macos-apis.md` section 9 covers `AVPlayerItemVideoOutput` deprecation in the macOS 27 SDK; not repeated here.

### Verdict table

| Feature | Sandbox OK? | Entitlement / prompt | Cost |
|---|---|---|---|
| Mic in use (CoreAudio) | Yes [probe] | None | S |
| Camera in use by others (CMIO) | Yes [probe]; "someone else" not distinguishable from self | None | S |
| Screen sharing detection | No public signal | Screen Recording prompt if forced (not recommended) | n/a |
| Call app frontmost + IOPM assertions | Yes [probe] | None | S-M |
| Focus mode | Filter route yes [header]; `INFocusStatusCenter` entitlement `UNVERIFIED` | Authorization prompt (route a) | S to M |
| Idle time | Yes [probe] | None | S |
| Low Power Mode | Yes [probe]; IOPS `UNVERIFIED` | None | S |
| App Intents / Shortcuts | Yes (`UNVERIFIED`, not built) | None known | S-M |
| Camera picker + Continuity | Yes | None (covered by camera entitlement) | S |
| `UNUserNotificationCenter` | Yes (`UNVERIFIED`, not probed) | Authorization prompt | S |
| `Settings` scene / menu submenus | Yes | None | S |

None of the top-10 features requires a new entitlement. The only one that might is `INFocusStatusCenter`, and the Focus Filter route avoids it.

---

## Sources

Project files read: `5_Mac_App/CLAUDE.md`, `5_Mac_App/DECISIONS.md`, `5_Mac_App/Unturtle/System/SystemEvents.swift`, `5_Mac_App/Unturtle/UI/Windows/SettingsWindow.swift`, `5_Mac_App/Unturtle/UI/Windows/TodayWindow.swift` (headers only), `/Users/pranav/Documents/coding_projects/indux_demos/unturtle/SOURCES.md`, `5_Mac_App/docs/research/macos-apis.md` (headings).

Products and docs:
- LookAway docs: https://lookaway.com/docs and https://lookaway.com/docs/high-engagement ; v1.11 and v1.13 notes: https://alternativeto.net/news/2025/3/lookaway-launches-version-1-11-with-new-automations-focus-filters-and-more , https://alternativeto.net/news/2025/6/lookaway-1-13-adds-apple-calendar-sync-smarter-break-reminders-and-redesigned-settings
- Stretchly README: https://github.com/hovancik/stretchly ; issue #1366: https://github.com/hovancik/stretchly/issues/1366 ; issue #1434: https://goodfirstissue.org/hovancik/stretchly/issues/1434
- Time Out (Dejal): https://www.dejal.com/timeout/
- BreakTimer README: https://github.com/tom-james-watson/breaktimer-app
- Workrave: https://workrave.org/about
- Dorso README: https://github.com/tldev/dorso ; Korben write-up (private CoreGraphics blur API): https://korben.info/en/dorso-mac-app-blurs-screen-when-you-slouch.html
- SlouchSniper on Setapp: https://setapp.com/apps/slouchsniper
- SitApp: https://apps.apple.com/us/app/sitapp-posture-reminder/id6768987893?mt=12 , https://www.capterra.com/p/10049908/SitApp/ , https://www.producthunt.com/products/sitapp/launches/sitapp-desktop-ai-posture-coach
- Pandan: https://apps.apple.com/us/app/pandan-break-reminder/id1569600264?mt=12
- PCLinuxOS review of Stretchly: https://pclosmag.com/html/Issues/202011/page03.html
- Android Central on stand/move alerts: https://androidcentral.com/wearables/stand-alerts-will-save-your-life-but-most-watch-brands-get-them-wrong

Research:
- Computer-prompt meta-analysis: https://pmc.ncbi.nlm.nih.gov/articles/PMC12164069
- Cochrane CD010912: https://www.cochrane.org/CD010912/workplace-interventions-reducing-sitting-at-work
- Healy et al. 2008, Diabetes Care 31(4):661-666 (abstract via https://espace.curtin.edu.au/handle/20.500.11937/10528)
- Apple stand nudge, Science Advances 2023: https://neurips.cc/virtual/2022/61772 ; Stand Hour algorithm: https://preprints.jmir.org/preprint/53806
- 20-20-20: https://research.aston.ac.uk/en/publications/the-effects-of-breaks-on-digital-eye-strain-dry-eye-and-binocular/ ; https://www.reviewofoptometry.com/news/article/202020-still-not-enough-to-alleviate-eye-strain
- Upright GO pilots: https://www.ncbi.nlm.nih.gov/pmc/articles/PMC12292650/ ; https://pubmed.ncbi.nlm.nih.gov/34656009/ ; https://clinicaltrials.gov/study/NCT03769246
- Monitor/laptop posture: https://stacks.cdc.gov/view/cdc/187805/cdc_187805_DS1.pdf ; https://journals.sagepub.com/doi/10.3233/WOR-192942 ; https://content.iospress.com/articles/work/wor00801
- Posture feedback and habituation (none found): https://arxiv.org/pdf/1810.00189 and the UHasselt records were returned but are short or design papers.

Apple (primary):
- INFocusStatusCenter: https://developer.apple.com/documentation/intents/infocusstatuscenter.md ; requestAuthorization: https://developer.apple.com/documentation/intents/infocusstatuscenter/requestauthorization(completionhandler:).md (the `com.apple.developer.focus-status` page 404'd)
- macOS 27.2 SDK headers on this Mac (`xcrun --show-sdk-path`): `CoreAudio.framework/Headers/AudioHardware.h`, `CoreMediaIO.framework/Headers/CMIOHardwareDevice.h`, `IOKit.framework/Headers/pwr_mgt/IOPMLib.h`, `Intents.framework/Headers/INFocusStatusCenter.h`, `Foundation.framework/Headers/NSProcessInfo.h`, `AVFoundation.framework/Headers/AVCaptureDevice.h`, `CoreGraphics.framework/Headers/CGWindow.h`, AppIntents and SwiftUI `.swiftinterface` files.

Probe: a throwaway Swift app bundle, ad-hoc signed with exactly the project's two entitlements, kept in the session scratchpad (not in the repo). It ran the CoreAudio, CoreMediaIO, IOPM, CGEventSource, NSWorkspace, `ProcessInfo`, `CGSessionCopyCurrentDictionary` and `INFocusStatusCenter.authorizationStatus` calls. Camera and mic were idle during the run, so "running somewhere = 1" cases are untested.
