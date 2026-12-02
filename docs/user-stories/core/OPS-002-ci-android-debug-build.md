# OPS-002 — CI: Android debug build

| Epic | Owner | Stage | Priority | Status | Depends on | Decisions |
|---|---|---|---|---|---|---|
| 01 Platform & DevOps | Lead | 0 | P0 | ✅ Built | OPS-001 | T-11, D-21, D-23, D-26 |

## Story
As **the owner**, I want **every PR to `main` to produce an installable APK**, so that **I can test each change on my phone without a computer**.

## Why it matters
The owner works only from an Android phone. An APK per PR is how every change is seen and approved.

## Detailed flow
1. A PR to `main` triggers the GitHub Actions workflow.
2. CI installs the pinned Godot version (cached, `tools/ci/install_godot.sh`), imports the project and runs the tests.
3. CI exports an arm64 debug APK signed with the shared debug key.
4. `tools/ci/verify_apk.sh` checks the APK (arch, signature, size).
5. The APK is attached as a workflow artifact the owner downloads on the phone.

## Acceptance criteria
- **AC1:** Every PR to `main` that touches code builds an APK; docs-only PRs skip the build (T-41).
- **AC2:** APK is arm64-only and signed with the shared debug key, so it installs over the previous build.
- **AC3:** The artifact is downloadable from the phone.
- **AC4:** A failed export fails the workflow visibly.
- **AC5:** Downloads (Godot, templates) are cached to keep the private repo inside the free minutes (D-21).

## Edge cases
| Case | Handling |
|---|---|
| Godot download host down | Retry with backoff (`tools/ci/retry.sh`); cache used when present |
| APK over size budget | Verify step warns; owner decides |

## Safety, privacy & owner rules
- Debug key is not a release key; no store uploads from this workflow.
- No secrets printed in logs.

## Tech notes
- `.github/workflows/*.yml`, `tools/ci/install_godot.sh`, `verify_apk.sh`, `write_build_info.sh` (build info in the app).

## Telemetry
Build time and minutes used per PR (Actions usage page).

## Test plan
- The workflow itself; `verify_apk.sh` asserts arm64 + signature.

## Out of scope
Release bundles for Google Play (OPS-003).

## Status
✅ Built — #1
