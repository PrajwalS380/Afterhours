// Delete account (Agent B task B-5: ACC-009). Decision D-109 (what is removed, what is kept and for how long).
//
//   account_delete {confirm: "DELETE"} → {ok}
//   Nakama's own DELETE /v2/account runs the same cleanup first (before-delete-account hook).
//
// What happens, in order (safe to run again if something fails halfway):
//   1. The player is removed from other people's social data: connections, waiting requests, "recently played",
//      Chemistry, other people's "who I vouched for", chats (both sides), teammates' match histories. Vouches they gave stay counted on the receivers' badges but
//      become anonymous. (A reporter's 24-hour anti-spam log in safety.ts storage counts as report data: kept.)
//   2. Their username is released (still held 30 days against impersonation, no longer linked to them).
//   3. All their own social objects are deleted (profile, privacy, status, connections, requests, recently played,
//      vouches, Chemistry, limits …), plus their own block / mute / report-log lists.
//   4. Reports BY or ABOUT them are kept, as the law asks (D-109: IT Rules 2021, Rule 3(1)(h), 180 days). A small
//      tombstone {deletedAt, purgeAfter} records when that period ends; moderation tools purge them later (B-11).
//   5. The Nakama account itself is deleted; the app is signed out.

const DELETE_CONFIRM = "DELETE";
const DELETED_ACCOUNTS = "deleted_accounts";            // system-owned tombstones (no personal data besides the id)
const REPORT_RETENTION_MS = 180 * SOC_DAY_MS;            // D-109: IT Rules 2021, Rule 3(1)(h)
const SAFETY_KEYS = ["blocks", "mutes", "report_log"];  // the player's own lists in safety.ts storage

function rpcAccountDelete(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, payload: string): string {
  const me = socMe(ctx, nk);
  if (String(parseJson(payload).confirm || "") !== DELETE_CONFIRM) {
    throw socError("To delete your account, confirm with DELETE.", 3);
  }
  socDeleteSocialData(nk, me);
  // 5. The account itself.
  nk.accountDeleteId(me, false);
  logger.info("account_delete: one account deleted");
  return JSON.stringify({ ok: true });
}

// Nakama's own "delete my account" API (DELETE /v2/account) would skip all of the above: run the same cleanup
// first, then let Nakama delete the account.
function beforeDeleteAccountSocial(ctx: nkruntime.Context, logger: nkruntime.Logger, nk: nkruntime.Nakama, data: any): any {
  if (ctx.userId) {
    socDeleteSocialData(nk, ctx.userId);
    logger.info("account_delete (Nakama API): social data removed first");
  }
  return data;
}

// Steps 1–4 (everything except deleting the Nakama account itself).
function socDeleteSocialData(nk: nkruntime.Nakama, me: string): void {
  const now = socNow();
  socRemoveFromOthers(nk, me);
  socAfterpartyForget(nk, me);   // B-19: short-lived rooms
  socDiscoveryForget(nk, me);    // B-20: discovery lists
  socGrievancesForget(nk, me);   // B-23: keep complaint records, drop the link to the player
  socBetaForget(nk, me);         // B-26: unused personal invite codes stop working
  socTrustFlagsForget(nk, me);   // B-29: the moderators' list forgets this player
  socCallsForget(nk, me);        // B-34: any live call ends

  // 2. Release the username without keeping the link to this player.
  const name = String(socRead(nk, me, "profile").username || "");
  if (name !== "") {
    const released: nkruntime.StorageWriteRequest[] = [{ collection: USERNAMES, key: name.toLowerCase(), userId: SYSTEM_USER,
      value: { userId: "deleted", releasedAt: now }, permissionRead: 0, permissionWrite: 0 }];
    if (socNameKey(name) !== name.toLowerCase()) {   // DR-005: the look-alike key too
      released.push({ collection: USERNAMES, key: socNameKey(name), userId: SYSTEM_USER,
        value: { userId: "deleted", releasedAt: now }, permissionRead: 0, permissionWrite: 0 });
    }
    nk.storageWrite(released);
  }
  socPartnerForget(nk, null, me);   // DR-078: a clean split for the partner first
  socMentorsForget(nk, me);         // DR-036: mentorships end
  socHousesForget(nk, me);          // DR-089: the House name is released
  socLegendForget(nk, me);          // DR-048: carry-over records
  socLegacyForget(nk, me);          // DR-090: retirement and Iron records
  socCatchupForget(nk, me);         // DR-035: out of the (hashed) device index
  socWorldHomeForget(nk, me);       // DR-011: free my World slot
  socWorldForget(nk, me);           // SYS-W14: no player id left in World events
  socTimesForget(nk, me);           // DR-012: nor in Times editions
  socHistoryForget(nk, me);         // DR-024: history records are anonymised
  socCharactersForget(nk, me);      // SYS-W5: every World character and ledger
  mysForget(nk, me);             // SYS-M5/M6: case groups and boards keep no link to the player
  // DR-002 / DR-006: first-launch data and the character record (owned by the player).
  nk.storageDelete([{ collection: INTRO, key: INTRO_KEY, userId: me }, { collection: APPEARANCE, key: "current", userId: me },
    { collection: APPEARANCE, key: "render", userId: me }, { collection: TUTORIAL, key: "state", userId: me }]);

  // 3. Every social object of this player, whatever its key (also ones added by later tasks).
  const mine: nkruntime.StorageDeleteRequest[] = [];
  let cursor: string | undefined = undefined;
  for (let page = 0; page < 50; page++) {
    const listed: { objects?: nkruntime.StorageObject[]; cursor?: string } = nk.storageList(me, SOC, 100, cursor);
    const objects = listed.objects || [];
    for (let i = 0; i < objects.length; i++) {
      mine.push({ collection: SOC, key: objects[i].key, userId: me });
    }
    cursor = listed.cursor;
    if (!cursor || objects.length === 0) {
      break;
    }
  }
  for (let i = 0; i < SAFETY_KEYS.length; i++) {
    mine.push({ collection: SAFETY, key: SAFETY_KEYS[i], userId: me });
  }
  nk.storageDelete(mine);

  // 4. Tombstone for the legal retention period of reports (no name, no other data).
  nk.storageWrite([{ collection: DELETED_ACCOUNTS, key: me, userId: SYSTEM_USER,
    value: { deletedAt: now, purgeAfter: now + REPORT_RETENTION_MS }, permissionRead: 0, permissionWrite: 0 }]);
}

// Removes `me` from other players' social objects (step 1). Only objects that exist are touched.
function socRemoveFromOthers(nk: nkruntime.Nakama, me: string): void {
  // Notifications I caused: everyone I could have notified is in one of my lists (requests are remembered longer
  // than the 30 days notifications live; removed connections were already scrubbed at removal).
  const contacts: string[] = [];
  const addContact = function (id: any) {
    const s = String(id || "");
    if (s !== "" && contacts.indexOf(s) < 0) {
      contacts.push(s);
    }
  };
  (socRead(nk, me, "connections").ids || []).forEach(addContact);
  socItems(socRead(nk, me, "requests_in")).forEach(function (r: any) { addContact(r.from); });
  socItems(socRead(nk, me, "requests_out")).forEach(function (r: any) { addContact(r.to); });
  socItems(socRead(nk, me, "recent")).forEach(function (r: any) { addContact(r.user); });
  for (const id in (socRead(nk, me, "threads").items || {})) { addContact(id); }
  for (const id in (socRead(nk, me, "chemistry").pairs || {})) { addContact(id); }
  for (let i = 0; i < contacts.length; i++) {
    socScrubNotifications(nk, contacts[i], me);
    socRevealForget(nk, me, contacts[i]);   // B-13
    socDatesForget(nk, me, contacts[i]);    // B-14
    socMemoryForget(nk, me, contacts[i]);   // B-21
    socEditIfExists(nk, contacts[i], "party_invites", function (v) {   // B-9: invites I sent
      v.items = socItems(v).filter(function (it: any) { return it.from !== me; });
    });
  }
  socLeaveParty(nk, me);   // B-9
  wldCrewBankForget(nk, me);   // DR-018: before leaving, scrub me from the crew banks
  socCrewForget(nk, me);   // B-16: leave the crew, take my messages out of its chat
  for (let i = 0; i < contacts.length; i++) {
    socEditIfExists(nk, contacts[i], "crew_invites", function (v) {   // crew invites I sent
      v.items = socItems(v).filter(function (it: any) { return it.from !== me; });
    });
  }
  const threads = socRead(nk, me, "threads").items || {};
  for (const other in threads) {
    socDeleteChat(nk, me, other);   // chats live only while both accounts exist (B-6)
  }
  const conns = socRead(nk, me, "connections");
  const connIds: string[] = socIsArray(conns.ids) ? conns.ids : [];
  for (let i = 0; i < connIds.length; i++) {
    socEditIfExists(nk, connIds[i], "connections", function (v) {
      v.ids = (socIsArray(v.ids) ? v.ids : []).filter(function (id: string) { return id !== me; });
      if (v.meta) {
        delete v.meta[me];
      }
    });
  }
  const incoming = socItems(socRead(nk, me, "requests_in"));
  for (let i = 0; i < incoming.length; i++) {
    socEditIfExists(nk, String(incoming[i].from), "requests_out", function (v) {
      v.items = socItems(v).filter(function (r: any) { return r.to !== me; });
    });
  }
  const outgoing = socItems(socRead(nk, me, "requests_out"));
  for (let i = 0; i < outgoing.length; i++) {
    socEditIfExists(nk, String(outgoing[i].to), "requests_in", function (v) {
      v.items = socItems(v).filter(function (r: any) { return r.from !== me; });
    });
  }
  const recent = socItems(socRead(nk, me, "recent"));
  for (let i = 0; i < recent.length; i++) {
    socEditIfExists(nk, String(recent[i].user), "recent", function (v) {
      v.items = socItems(v).filter(function (it: any) { return it.user !== me; });
    });
  }
  const pairs = socRead(nk, me, "chemistry").pairs || {};
  for (const other in pairs) {
    socEditIfExists(nk, other, "chemistry", function (v) {
      if (v.pairs) {
        delete v.pairs[me];
      }
    });
  }
  // Teammates' match histories (B-8) forget me: my own history lists the same matches and teammates.
  const history: any[] = socRead(nk, me, "progress").history || [];
  const mates: string[] = [];
  for (let i = 0; i < history.length; i++) {
    const ids: string[] = socIsArray(history[i].teammates) ? history[i].teammates : [];
    for (let j = 0; j < ids.length; j++) {
      if (mates.indexOf(ids[j]) < 0) {
        mates.push(ids[j]);
      }
    }
  }
  for (let i = 0; i < mates.length; i++) {
    socEditIfExists(nk, mates[i], "progress", function (v) {
      v.history = (socIsArray(v.history) ? v.history : []).map(function (h: any) {
        h.teammates = (socIsArray(h.teammates) ? h.teammates : []).filter(function (id: string) { return id !== me; });
        return h;
      });
    });
  }
  // People who vouched for me: their own "who I vouched for" record forgets me.
  const by = socRead(nk, me, "vouches").by || {};
  const givers: string[] = [];
  for (const cat in by) {
    const ids: string[] = socIsArray(by[cat]) ? by[cat] : [];
    for (let i = 0; i < ids.length; i++) {
      if (givers.indexOf(ids[i]) < 0) {
        givers.push(ids[i]);
      }
    }
  }
  for (let i = 0; i < givers.length; i++) {
    socEditIfExists(nk, givers[i], "vouches_given", function (v) {
      v.items = socItems(v).filter(function (it: any) { return it.to !== me; });
      v.ever = (socIsArray(v.ever) ? v.ever : []).filter(function (id: string) { return id !== me; });
    });
  }
  // Vouches I gave stay on the receiver's badge, but nothing points back to me any more.
  const ever: string[] = socRead(nk, me, "vouches_given").ever || [];
  const anon = "deleted-" + nk.uuidv4();
  for (let i = 0; i < ever.length; i++) {
    socEditIfExists(nk, ever[i], "vouches", function (v) {
      const by = v.by || {};
      for (const cat in by) {
        by[cat] = (socIsArray(by[cat]) ? by[cat] : []).map(function (id: string) { return id === me ? anon : id; });
      }
      v.by = by;
    });
  }
}

// Edits another player's object only if it exists (a partner may already have deleted their account),
// with the same conditional-write retry as socUpdate.
function socEditIfExists(nk: nkruntime.Nakama, userId: string, key: string, edit: (v: { [key: string]: any }) => void): void {
  if (!SOC_UUID.test(userId)) {
    return;
  }
  socEditIfExistsIn(nk, SOC, userId, key, edit);
}

// The same for any collection (e.g. a crew chat owned by the system user).
function socEditIfExistsIn(nk: nkruntime.Nakama, collection: string, userId: string, key: string,
                           edit: (v: { [key: string]: any }) => void): void {
  for (let attempt = 0; attempt < 4; attempt++) {
    const found = nk.storageRead([{ collection: collection, key: key, userId: userId }]);
    if (found.length === 0) {
      return;
    }
    const value = socPlain(found[0].value);
    edit(value);
    try {
      nk.storageWrite([{ collection: collection, key: key, userId: userId, value: value, version: found[0].version,
        permissionRead: 0, permissionWrite: 0 }]);
      return;
    } catch (e) {
      // changed meanwhile: read again
    }
  }
  throw socError("Busy right now. Try again.", 8);
}
