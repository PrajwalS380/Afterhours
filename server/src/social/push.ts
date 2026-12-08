// Push-notification sender through Firebase Cloud Messaging, switched off (Agent B task B-37, HUB-005). Decision D-147.
// Owner setup: docs/ops/push.md. The Android plugin that gets a device token is Lead work for later.
//
//   push_register   {token, platform?: "android"}  → {ok}         this phone can receive pushes (max 5 phones)
//   push_unregister {token}                         → {ok}
//   push_settings   {enabled}                       → {ok, enabled}   opt-in: off until the player turns it on
//   push_get                                        → {enabled, phones, available}
//
// Sending (from socNotify, B-7) happens only when ALL of these are true:
//   • the remote-config flag `push` is on, and the server has the Firebase key (runtime variables AH_FCM_PROJECT and
//     AH_FCM_SERVICE_ACCOUNT: the service-account JSON, never in git);
//   • the player opted in and registered a phone;
//   • the notification isn't silent (do-not-disturb or quiet hours, B-24).
// Pushes never carry message text: a chat is "New message from {name}", other kinds a short fixed line.
// A failed push never breaks anything; dead tokens are removed.

// HTTP requests and JWT signing for Firebase Cloud Messaging (kept here so the shared nakama.d.ts stays the Lead's).
declare namespace nkruntime {
  interface HttpResponse { code: number; headers: { [key: string]: string[] }; body: string; }
  interface Nakama {
    httpRequest(url: string, method: string, headers?: { [key: string]: string }, body?: string, timeout?: number): HttpResponse;
    jwtGenerate(algorithm: string, signingKey: string, claims: { [key: string]: any }): string;
  }
}

const PUSH_MAX_PHONES = 5;
const PUSH_TITLES: { [type: string]: string } = {
  message: "New message from {name}", connection_request: "{name} wants to connect", connection_accepted: "{name} accepted your request",
  date_invite: "{name} invited you on a date", date_accepted: "{name} accepted your date", party_invite: "{name} invited you to a party",
  call_incoming: "{name} is calling", crew_invite: "You're invited to a crew", vouch_received: "Someone vouched for you",
};

function socPushAvailable(nk: nkruntime.Nakama, ctxEnv: { [key: string]: string } | null): boolean {
  const flags = socConfig(nk).flags || {};
  const on = !!flags.push && flags.push.enabled === true && flags.push.kill !== true;
  return on && !!ctxEnv && String(ctxEnv["AH_FCM_PROJECT"] || "") !== "" && String(ctxEnv["AH_FCM_SERVICE_ACCOUNT"] || "") !== "";
}

function rpcPushRegister(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const token = String(parseJson(payload).token || "");
  if (!/^[A-Za-z0-9_:\-\.]{20,4096}$/.test(token)) {
    throw socError("That phone couldn't be registered. Try again.", 3);
  }
  socRateLimit(nk, me, "push_register", 20, SOC_DAY_MS, "Too many tries today. Try again tomorrow.");
  socUpdate(nk, [{ userId: me, key: "push", edit: function (v) {
    const phones: any[] = socIsArray(v.phones) ? v.phones.filter(function (p: any) { return p.token !== token; }) : [];
    phones.push({ token: token, at: socNow() });
    v.phones = phones.slice(-PUSH_MAX_PHONES);
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcPushUnregister(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const token = String(parseJson(payload).token || "");
  socUpdate(nk, [{ userId: me, key: "push", edit: function (v) {
    v.phones = (socIsArray(v.phones) ? v.phones : []).filter(function (p: any) { return p.token !== token; });
  } }]);
  return JSON.stringify({ ok: true });
}

function rpcPushSettings(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const enabled = parseJson(payload).enabled === true;
  socUpdate(nk, [{ userId: me, key: "push", edit: function (v) { v.enabled = enabled; } }]);
  return JSON.stringify({ ok: true, enabled: enabled });
}

function rpcPushGet(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  const v = socRead(nk, me, "push");
  return JSON.stringify({ enabled: v.enabled === true, phones: socIsArray(v.phones) ? v.phones.length : 0,
    available: socPushAvailable(nk, (ctx as any).env || null) });
}

// The short line a push shows ({name} = the sender's username). Never message text.
function socPushTitle(type: string, name: string): string {
  const t = PUSH_TITLES[type];
  return t ? t.replace("{name}", name || "Someone") : "";
}

// A Google OAuth access token for FCM, cached until shortly before it expires.
function socFcmAccessToken(nk: nkruntime.Nakama, env: { [key: string]: string }): string {
  const now = socNow();
  const cached = nk.storageRead([{ collection: "push_sys", key: "token", userId: SYSTEM_USER }]);
  if (cached.length > 0) {
    const c = socPlain(cached[0].value);
    if (Number(c.exp) - 60000 > now && c.token) {
      return String(c.token);
    }
  }
  const sa = JSON.parse(String(env["AH_FCM_SERVICE_ACCOUNT"]));
  const iat = Math.floor(now / 1000);
  const jwt = nk.jwtGenerate("RS256", String(sa.private_key), {
    iss: String(sa.client_email), scope: "https://www.googleapis.com/auth/firebase.messaging",
    aud: "https://oauth2.googleapis.com/token", iat: iat, exp: iat + 3600,
  });
  const res = nk.httpRequest("https://oauth2.googleapis.com/token", "post", { "Content-Type": "application/x-www-form-urlencoded" },
    "grant_type=" + encodeURIComponent("urn:ietf:params:oauth:grant-type:jwt-bearer") + "&assertion=" + encodeURIComponent(jwt), 5000);
  const body = JSON.parse(res.body || "{}");
  if (res.code !== 200 || !body.access_token) {
    throw new Error("token");
  }
  nk.storageWrite([{ collection: "push_sys", key: "token", userId: SYSTEM_USER, permissionRead: 0, permissionWrite: 0,
    value: { token: body.access_token, exp: now + Number(body.expires_in || 3600) * 1000 } }]);
  return String(body.access_token);
}

// Called by socNotify (B-7) after a notification is stored. Best effort: never throws.
function socPushSend(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, env: { [key: string]: string } | null, to: string,
                     type: string, from: string, silent: boolean): number {
  if (silent || !env || !socPushAvailable(nk, env)) {
    return 0;
  }
  const fromName = from !== "" ? String(socRead(nk, from, "profile").username || "") : "";
  return socPushSendText(nk, logger, env, to, type + ":" + from, socPushTitle(type, fromName), silent, type);
}

// Sends a fixed, server-written line (e.g. the DR-012 wake-up). `throttle` = one push a minute per key.
function socPushSendText(nk: nkruntime.Nakama, logger: nkruntime.Logger | null, env: { [key: string]: string } | null, to: string,
                         throttle: string, title: string, silent: boolean, kind?: string): number {
  const type = kind || throttle;
  try {
    if (silent || !env || !socPushAvailable(nk, env)) {
      return 0;
    }
    const v = socRead(nk, to, "push");
    const phones: any[] = socIsArray(v.phones) ? v.phones : [];
    if (v.enabled !== true || phones.length === 0 || title === "") {
      return 0;
    }
    const throttleKey = throttle;                    // one push a minute per sender and kind (a chat burst = one buzz)
    const now = socNow();
    if (now - Number((v.last || {})[throttleKey] || 0) < 60000) {
      return 0;
    }
    const token = socFcmAccessToken(nk, env);
    const url = "https://fcm.googleapis.com/v1/projects/" + encodeURIComponent(String(env["AH_FCM_PROJECT"])) + "/messages:send";
    let sent = 0;
    const dead: string[] = [];
    for (let i = 0; i < phones.length; i++) {
      const res = nk.httpRequest(url, "post", { "Content-Type": "application/json", "Authorization": "Bearer " + token },
        JSON.stringify({ message: { token: phones[i].token, notification: { title: "AFTERHOURS", body: title }, data: { type: type } } }), 5000);
      if (res.code === 200) {
        sent++;
      } else if (res.code === 404 || res.code === 400) {
        dead.push(String(phones[i].token));     // the phone uninstalled the app or the token expired
      }
    }
    socUpdate(nk, [{ userId: to, key: "push", edit: function (x) {
      x.phones = (socIsArray(x.phones) ? x.phones : []).filter(function (p: any) { return dead.indexOf(p.token) < 0; });
      const last = x.last && typeof x.last === "object" ? x.last : {};
      last[throttleKey] = now;
      for (const k in last) {
        if (now - Number(last[k]) > SOC_DAY_MS) {
          delete last[k];
        }
      }
      x.last = last;
    } }]);
    return sent;
  } catch (e) {
    if (logger) {
      logger.warn("push not sent");                // no ids, tokens or text in logs
    }
    return 0;
  }
}
