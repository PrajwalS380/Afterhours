// Shared helpers for Agent B's social features (profiles, connections, vouches …).
// Everything is compiled into one ES5 file with the rest of server/src, so names here are global:
// every helper starts with "soc" to never clash with main.ts / safety.ts.
// Reused from safety.ts: requireUser, parseJson, isBlocked. SYSTEM_USER comes from main.ts.

const SOC = "social";                 // per-user social objects (profile, privacy, presence, limits, …): server-read only
const SOC_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const SOC_DAY_MS = 24 * 60 * 60 * 1000;

function socNow(): number {
  return Date.now();
}

function socIsArray(v: any): boolean {
  return Object.prototype.toString.call(v) === "[object Array]";
}

// A player id from the request (field `field`), or "" if missing. Throws on garbage.
function socUserIdFrom(req: { [key: string]: any }, field: string): string {
  const v = req[field];
  if (v === undefined || v === null || v === "") {
    return "";
  }
  const id = String(v);
  if (!SOC_UUID.test(id)) {
    throw Error("Unknown player.");
  }
  return id;
}

// Reads one of a user's social objects. Returns {} if missing.
function socRead(nk: nkruntime.Nakama, userId: string, key: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: SOC, key: key, userId: userId }]);
  return found.length > 0 && found[0].value ? found[0].value : {};
}

function socWrite(nk: nkruntime.Nakama, userId: string, key: string, value: { [key: string]: any }): void {
  // permissionRead 0: clients can't read these directly; they only see what the RPCs choose to show.
  nk.storageWrite([{ collection: SOC, key: key, userId: userId, value: value, permissionRead: 0, permissionWrite: 0 }]);
}

// Sliding-window rate limit per user and action. Throws `message` when more than `max` calls happened in
// the last `windowMs`. Otherwise records this call. One storage object holds all of a user's limits.
function socRateLimit(nk: nkruntime.Nakama, userId: string, action: string, max: number, windowMs: number, message: string): void {
  const now = socNow();
  const limits = socRead(nk, userId, "limits");
  const recent: number[] = (socIsArray(limits[action]) ? limits[action] : []).filter(function (t: number) {
    return now - Number(t) < windowMs;
  });
  if (recent.length >= max) {
    throw Error(message);
  }
  recent.push(now);
  limits[action] = recent;
  socWrite(nk, userId, "limits", limits);
}

// ---------------------------------------------------------------- relationships (filled by later tasks)

// True if a and b are mutual connections. The list is written by connections (B-2):
// social/<user>/connections = {ids: [...]}.
function socAreConnected(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const ids = socRead(nk, a, "connections").ids;
  return socIsArray(ids) && ids.indexOf(b) >= 0;
}

// True if a and b were in a finished match together. The list is written by recently played (B-3):
// social/<user>/recent = {items: [{user, ...}]}.
function socPlayedTogether(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const items = socRead(nk, a, "recent").items;
  if (!socIsArray(items)) {
    return false;
  }
  for (let i = 0; i < items.length; i++) {
    if (items[i] && items[i].user === b) {
      return true;
    }
  }
  return false;
}
