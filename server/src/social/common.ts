// Shared helpers for Agent B's social features (profiles, connections, vouches …).
// Everything is compiled into one ES5 file with the rest of server/src, so names here are global:
// every helper starts with "soc" to never clash with main.ts / safety.ts.
// Reused from safety.ts: requireUser, parseJson, isBlocked. SYSTEM_USER comes from main.ts.

const SOC = "social";                 // per-user social objects (profile, privacy, presence, limits, …): server-read only
const SOC_UUID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/;
const SOC_DAY_MS = 24 * 60 * 60 * 1000;
const SOC_RECENT_MS = 7 * SOC_DAY_MS;      // CON-007 / D-106: "recently played" (and "people I played with") lasts 7 days

// A refusal with a gRPC code (3 invalid argument, 5 not found, 7 permission denied, 8 limit reached). Nakama turns it
// into a clean message and the right HTTP status (checked with Nakama 3.42); toString() keeps tests readable.
function socError(message: string, code: number): any {
  const shown = socT(message);   // B-30: in the player's language when known (English otherwise)
  return { message: shown, code: code, toString: function () { return shown; } };
}

// B-0: the account gate (Lead, account.ts, D-46). Anything that shows another person or lets players contact each
// other needs a confirmed adult who accepted the current terms.
function socRequireReady(nk: nkruntime.Nakama, userId: string): void {
  if (!accountReady(nk, userId)) {
    throw socError("Confirm your age and accept the terms first.", 7);
  }
}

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
    throw socError("Unknown player.", 3);
  }
  return id;
}

// A plain JavaScript copy of a stored value. Nakama hands stored values to JavaScript as wrapped Go objects:
// assigning an array into one stores a COPY, so a later `obj.items.push(x)` is silently lost. Always edit a
// plain copy (found with a local Nakama 3.42; the tests' fake now behaves the same way).
function socPlain(value: any): { [key: string]: any } {
  return value ? JSON.parse(JSON.stringify(value)) : {};
}

// Reads one of a user's social objects (a plain copy, safe to edit). Returns {} if missing.
function socRead(nk: nkruntime.Nakama, userId: string, key: string): { [key: string]: any } {
  const found = nk.storageRead([{ collection: SOC, key: key, userId: userId }]);
  return found.length > 0 ? socPlain(found[0].value) : {};
}

function socWrite(nk: nkruntime.Nakama, userId: string, key: string, value: { [key: string]: any }): void {
  // permissionRead 0: clients can't read these directly; they only see what the RPCs choose to show.
  nk.storageWrite([{ collection: SOC, key: key, userId: userId, value: value, permissionRead: 0, permissionWrite: 0 }]);
}

interface SocEdit {
  userId: string;
  key: string;
  collection?: string;                              // default "social"
  edit: (value: { [key: string]: any }) => void;   // changes the object in place
}

// Changes several users' social objects together, safely when two requests touch the same object at the
// same time: all objects are written in ONE storage call (all or nothing) with the versions we read, so a
// concurrent change makes the write fail; then we read again and retry (at most 4 times).
function socUpdate(nk: nkruntime.Nakama, edits: SocEdit[]): void {
  for (let attempt = 0; attempt < 4; attempt++) {
    const found = nk.storageRead(edits.map(function (e) { return { collection: e.collection || SOC, key: e.key, userId: e.userId }; }));
    const writes: nkruntime.StorageWriteRequest[] = [];
    for (let i = 0; i < edits.length; i++) {
      const e = edits[i];
      let current: nkruntime.StorageObject | null = null;
      for (let j = 0; j < found.length; j++) {
        if (found[j].userId === e.userId && found[j].key === e.key && found[j].collection === (e.collection || SOC)) {
          current = found[j];
        }
      }
      const value = socPlain(current ? current.value : null);
      e.edit(value);
      writes.push({ collection: e.collection || SOC, key: e.key, userId: e.userId, value: value, version: current ? current.version : "*",
        permissionRead: 0, permissionWrite: 0 });
    }
    try {
      nk.storageWrite(writes);
      return;
    } catch (err) {
      // Someone changed one of these objects meanwhile: read again and retry.
    }
  }
  throw socError("Busy right now. Try again.", 8);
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
    throw socError(message, 8);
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

// True if a and b were in a finished match together in the last 7 days. Written by recently played (B-3):
// social/<user>/recent = {items: [{user, at, ...}]}.
function socPlayedTogether(nk: nkruntime.Nakama, a: string, b: string): boolean {
  const items = socRead(nk, a, "recent").items;
  if (!socIsArray(items)) {
    return false;
  }
  for (let i = 0; i < items.length; i++) {
    if (items[i] && items[i].user === b && socNow() - Number(items[i].at || 0) < SOC_RECENT_MS) {
      return true;
    }
  }
  return false;
}
