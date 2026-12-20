---
name: dagensbar-testflight-release
description: Create, upload, and verify a Dagens Bar iOS TestFlight build. Use for an authorized TestFlight release from the dagensbar repository; do not use for App Store production submission.
---

# Dagens Bar TestFlight Release

Use this skill in `/Users/thoger/Documents/GitHub/dagensbar` when the user asks to release or push a new iOS build to TestFlight (for example: "release til TestFlight"). This is not an App Store production-release workflow.

## Commands

Run from the `dagensbar` repository root:

```bash
# Release a new TestFlight build (requires clean git tree and non-empty release notes)
.agents/skills/dagensbar-testflight-release/scripts/release.sh --release --notes "Kort beskrivelse af ændringer siden sidste build"

# Or read multi-line release notes from a file
.agents/skills/dagensbar-testflight-release/scripts/release.sh --release --notes-file path/to/notes.txt

# Preview selected version, build number, and release-note status without changing files or uploading
.agents/skills/dagensbar-testflight-release/scripts/release.sh --dry-run --notes "..."

# Read-only status of App Store Connect builds and internal beta groups
.agents/skills/dagensbar-testflight-release/scripts/release.sh --status
```

Release notes (`--notes`, `--notes-file`, or `ASC_RELEASE_NOTES`) are **mandatory** for `--release`; the script fails fast in `Build setup` before archiving if notes are missing, empty, or over 4,000 characters. Always draft concise Danish TestFlight release notes ("What to Test") summarizing user-facing changes since the previous TestFlight build before running `--release`.

Use `--allow-dirty` only when the user explicitly authorizes releasing from a dirty checkout. Never discard unrelated working-tree changes.

## What the script does

1. Resolves the App Store Connect App ID automatically from bundle ID `dk.dagensbar.app` (or uses `ASC_APP_ID` if set).
2. Checks the latest approved App Store version (if any) and raises `MARKETING_VERSION` only if the local version is not already higher. For pre-release v1.0.0 builds, keeps the local version.
3. Picks `CURRENT_PROJECT_VERSION` = `max(local, App Store Connect) + 1` and passes it directly to `xcodebuild archive` — `ios/project.yml` stays clean and untouched.
4. Regenerates `ios/DagensBar.xcodeproj` via XcodeGen and signs the `iphoneos` Release archive with the Apple Distribution identity and App Store provisioning profile. Checks the exported IPA signature and its Sign in with Apple and production push entitlements before upload. Uploads once via `xcrun altool`, waits for `VALID`, writes and verifies TestFlight `betaBuildLocalizations` (`whatsNew`) for the app's primary locale (`da` by default, overrideable via `--notes-locale` / `ASC_NOTES_LOCALE`), and confirms internal `Testing`-group availability (skipping redundant `POST` when `hasAccessToAllBuilds` is already enabled).
5. Prints a per-phase timing report (`Build setup`, `Archive`, `Export`, `Signature check`, `Apple upload`, `Apple verification`, `Release notes`, `Testing group verification`, and `Total`).

## Reporting & safety rules

- Before running `--release`, state the intended scope and the release notes clearly.
- Report archive/signature, upload, App Store Connect processing, release notes (`whatsNew`), and `Testing`-group membership separately. Do not claim on-device testing, tester installation, or App Store production release.
- If signing, export, upload, or App Store Connect processing fails, stop and report the exact failed gate in plain language. **Never retry an upload automatically** — inspect `--status` first so a duplicate upload does not mask an already-succeeded submission.
- After a successful upload, include the printed timing block verbatim, followed by this concise status format:

```text
Status:
- **TestFlight er uploadet** (v<version> build <build>)
- Tilgængelig for den interne Testing-gruppe.

**Main**
- **Pushede** commit `<sha>` til `origin/main`; den lokale `main` matcher remote.
```

Only include the `Main` section when you actually pushed a commit and verified that local `main` matches `origin/main`.

## Overrides (optional env vars)

`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_PATH`, `ASC_APP_ID`, `ASC_BUNDLE_ID`, `ASC_TEAM_ID`, `ASC_BETA_GROUP`, `ASC_DISTRIBUTION_PROFILE` (defaults to `Dagens Bar App Store Universal Links`, the manually managed App Store profile installed in Xcode), `ASC_RELEASE_NOTES`, and `ASC_NOTES_LOCALE` (defaults to the app's App Store Connect `primaryLocale`, currently `da`). Private `.p8` keys always stay outside the repository (`~/.appstoreconnect/private_keys/`).
