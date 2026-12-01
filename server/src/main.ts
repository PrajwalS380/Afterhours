// AFTERHOURS server-side logic running inside Nakama (OPS-005).
// Nakama finds registered functions by name, so every function here is a top-level named function.

const MODULE_VERSION = "0.1.0";

function InitModule(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, initializer: nkruntime.Initializer): void {
  initializer.registerRpc("healthcheck", rpcHealthcheck);
  initializer.registerRpc("dev_game_server", rpcDevGameServer);
  initializer.registerBeforeAuthenticateDevice(beforeAuthenticateDevice);
  logger.info("AFTERHOURS module %s loaded (device sign-in allowed: %s)", MODULE_VERSION, String(deviceAuthAllowed(ctx)));
}

// Health check used by the app's Connect screen and by deploy checks.
function rpcHealthcheck(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  return JSON.stringify({ ok: true, module: MODULE_VERSION, node: ctx.node });
}

// Stage 0 only (D-27): tells a signed-in dev client where the single always-running game server is.
// Replaced by the match allocator (OPS-008) in Stage 1, which hands out a fresh token per match.
function rpcDevGameServer(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  if (!ctx.userId) {
    throw Error("Sign in first.");
  }
  const host = ctx.env["GAME_SERVER_PUBLIC_HOST"];
  const port = parseInt(ctx.env["GAME_SERVER_PORT"] || "7777", 10);
  const token = ctx.env["GAME_SERVER_TOKEN"];
  if (!host || !token) {
    logger.error("dev_game_server: GAME_SERVER_PUBLIC_HOST or GAME_SERVER_TOKEN not set");
    throw Error("Game server not configured.");
  }
  return JSON.stringify({ host: host, port: port, token: token });
}

// Device-ID sign-in is for dev builds only (D-27). Production uses Google sign-in (ACC-002, Stage 2).
function beforeAuthenticateDevice(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama,
                                  data: nkruntime.AuthenticateDeviceRequest): nkruntime.AuthenticateDeviceRequest {
  if (!deviceAuthAllowed(ctx)) {
    logger.warn("Rejected device sign-in: AH_ALLOW_DEVICE_AUTH is not true on this server.");
    throw Error("Device sign-in is disabled on this server.");
  }
  return data;
}

function deviceAuthAllowed(ctx: nkruntime.Context): boolean {
  return ctx.env["AH_ALLOW_DEVICE_AUTH"] === "true";
}
