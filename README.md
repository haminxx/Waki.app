# Waki — Ambient Capture & Synthesis Note App

A frictionless, multimodal capture tool for iOS 18+. Hardware triggers (Action
Button, Camera Control) capture audio/video instantly; the media is processed by
a cloud STT + LLM pipeline and returned as structured notes (text/checklists)
paired with a looping, muted "video GIF" for visual context.

> **Platform requirement:** This is a native iOS app. It can only be **built and
> run on macOS with Xcode 16+**, and the headline features (Action Button,
> Camera Control, Dynamic Island / Live Activities, Locked Camera Capture) only
> work on a **physical iPhone running iOS 18+** — they do **not** work in the
> Simulator. The source in this repo was authored cross-platform; you generate
> the Xcode project and build on a Mac.

---

## 1. Architecture

- **UI:** SwiftUI, MVVM
- **Persistence:** SwiftData (`MemoNote`), stored in an App Group container
- **Capture:** `AVAudioRecorder` (audio) + `AVCaptureSession` (video+audio)
- **Hardware triggers:** App Intents (`LiveActivityIntent`) for the Action
  Button, `.onCameraCaptureEvent` for Camera Control / shutter
- **Ambient feedback:** ActivityKit Live Activity in the Dynamic Island
- **Pipeline:** provider-agnostic `TranscriptionService` + `SummarizationService`
  protocols (default: OpenAI Whisper + `gpt-4o-mini`)

```
Action Button ─(LiveActivityIntent)─▶ CaptureCommandBridge ─▶ CaptureCoordinator ─┐
Camera Control ─(.onCameraCaptureEvent)─▶ CameraSession ──────────────────────────┤
                                                                                   ▼
                              MediaProcessor (compress → muted looping mp4 + audio)
                                                                                   │
                                       TranscriptionService (Whisper)              │
                                                  │ transcript                     │
                                       SummarizationService (gpt-4o-mini)          │
                                                  │ note / checklist JSON          │
                                                  ▼                                │
                                       SwiftData  MemoNote  ◀──── media path ──────┘
                                                  │
                                          FeedView (LazyVGrid)
```

### Targets

| Target | Type | Purpose |
| --- | --- | --- |
| `Waki` | App | Main app: feed, camera, pipeline, intents |
| `WakiWidget` | App Extension | Live Activity / Dynamic Island UI |
| `WakiCameraCapture` | App Extension | Locked Camera Capture (Camera Control launch) |

`Shared/` is compiled into both `Waki` and `WakiWidget` (the Live Activity
attributes + intents must exist in both).

---

## 2. Build & run (on a Mac)

### Prerequisites

- macOS with **Xcode 16 or newer**
- [XcodeGen](https://github.com/yonyz/XcodeGen): `brew install xcodegen`
- A physical iPhone on iOS 18+ for the hardware features

### Steps

```bash
# 1. (optional) add your API key for the cloud pipeline
cp Config/Secrets.xcconfig.example Config/Secrets.xcconfig
#    then edit Config/Secrets.xcconfig and paste your OpenAI key

# 2. generate the Xcode project
xcodegen generate

# 3. open it
open Waki.xcodeproj
```

In Xcode:

1. Select the **Waki** target → *Signing & Capabilities* → choose your Team.
   Repeat for **WakiWidget** and **WakiCameraCapture** (they must share the same
   team).
2. Confirm all three targets have the **App Groups** capability with
   `group.com.waki.Waki` (already in the `.entitlements` files — you may need to
   register the group on your account).
3. The bundle IDs default to `com.waki.*`. Change the prefix in `project.yml`
   (`options.bundleIdPrefix` and each `PRODUCT_BUNDLE_IDENTIFIER`) plus the App
   Group ID in the three `.entitlements` files and `AppGroup.swift` if you want
   your own.
4. Build & run on a **real device**.

### Wiring the hardware triggers (on device)

- **Action Button:** Settings → Action Button → swipe to *Shortcut* → pick the
  **"Start Waki Recording"** shortcut (exposed via App Shortcuts).
- **Camera Control:** Settings → Camera → Camera Control → choose Waki (requires
  iPhone 16+ and the Locked Camera Capture extension installed).

---

## 3. Cloud pipeline & keys

The pipeline is provider-agnostic. The default implementation calls OpenAI:

- **STT:** `POST /v1/audio/transcriptions` (`whisper-1`)
- **Synthesis:** `POST /v1/chat/completions` (`gpt-4o-mini`)

Keys are read at runtime from the app's Info.plist, which is populated from
`Config/Secrets.xcconfig` at build time. If no key is present, the pipeline
**degrades gracefully**: it saves the raw transcript (or an empty note) instead
of failing.

> ⚠️ Keys embedded in the app binary are extractable. This is fine for a
> personal prototype. For production, proxy requests through your own backend
> and never ship the key in the app.

To swap providers, implement `TranscriptionService` / `SummarizationService`
and register them in `PipelineCoordinator`.

---

## 4. Project layout

```
Waki/
  App/            WakiApp entry point, Info.plist, entitlements
  Models/         SwiftData models (MemoNote, NoteKind, ChecklistItem)
  ViewModels/     FeedViewModel, CameraViewModel
  Views/          Feed/, Camera/, Preferences/, Components/
  Capture/        AudioRecorder, CameraSession, CaptureCoordinator
  Pipeline/       MediaProcessor, STT/LLM services + OpenAI providers
  Intents/        App Shortcuts provider
  Activities/     LiveActivityManager
  Services/       NotificationManager, UserPreferences
  Persistence/    ModelContainer setup
  Utilities/      Theme, Animations
  Resources/      Assets.xcassets
Shared/           RecordingActivityAttributes, intents, CaptureCommandBridge,
                  RecordingActivityBootstrap (cold-start Island)
WakiWidget/       Live Activity / Dynamic Island UI
WakiCameraCapture/ Locked Camera Capture extension
WakiNotificationService/ Rich push attachment downloader
Config/           xcconfig (Shared + Secrets)
```

---

## 5. How the headline flows work

### Action Button → Dynamic Island → note

1. In **Settings → Action Button**, choose **Shortcut → Hold to Record with Waki**.
2. **Press** the Action Button to start recording (Island expands with live STT +
   Reminder / Task / Request + **Save**).
3. **Press again** (or tap **Save** on the Island) to stop — Waki saves the audio
   and summarizes it in the same step.
4. Tap / long-press the **minimized Island** to expand your **notes list**:
   summarized text on the left, **▶** on the right to play the voice memo.

> iOS does not expose continuous Action Button finger-down / finger-up to apps.
> Press = begin hold, press again = release / save. The Island **Save** control
> does the same.

### Camera Control → Camera tab → record now

1. In **Settings → Camera → Camera Control**, choose **Waki** (iPhone 16+).
2. Press Camera Control: Waki opens on the **Camera** tab and **starts recording immediately**.
3. Speak while recording. Stop to save a muted looping `.mp4` + AI summary.
4. If speech mentions a time, a rich notification is scheduled with that looping clip.

Lock Screen launches still hand off into the same Camera tab + auto-record path.

### Time mentioned → rich notification

If the transcript/summary contains a parseable time (“at 3pm”, “tomorrow at
noon”), Waki schedules a **time-sensitive local notification** for that moment
with the looping video attached (expanded notification shows the clip). Toggle
**Rich Media Alerts** under Settings.

---

## 6. Status / known limitations

- Authored cross-platform; **build on macOS with Xcode 16+**. Expect a first-pass
  device build to surface provisioning details (especially Locked Camera Capture).
- Live Activities, Action Button, Camera Control, and Locked Camera Capture need
  a physical iPhone on iOS 18+.
- Notification “video loops” use the muted mp4 attachment; iOS banners show a
  poster frame and play the clip when expanded (true GIF looping in banners is
  not supported by the system).
- DX/AX "Walkie-Talkie" mode from the PRD is intentionally **out of scope**.
