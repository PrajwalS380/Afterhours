extends RefCounted
## Crash/error reporting settings (OPS-010). CI fills SENTRY_DSN from the GitHub variable SENTRY_DSN;
## empty = reporting off. The game server reads the SENTRY_DSN environment variable instead.

const SENTRY_DSN := ""
