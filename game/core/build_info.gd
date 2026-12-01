extends RefCounted
## Build identity shown on the boot screen and (later) attached to error reports.
## CI overwrites this file at build time (tools/ci/write_build_info.sh).
## The values below are what you see when running from the editor.

const VERSION := "0.1.0-local"
const BUILD_NUMBER := 0
const COMMIT := "local"
const BUILT_AT := "not built by CI"
const CHANNEL := "dev"
