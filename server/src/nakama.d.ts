// Minimal type declarations for the parts of the Nakama JavaScript runtime we use.
// (Kept in-repo instead of pulling heroiclabs/nakama-common from GitHub, to keep builds simple.)
// Reference: https://heroiclabs.com/docs/nakama/server-framework/typescript-runtime/
declare namespace nkruntime {
  interface Context {
    env: { [key: string]: string };
    userId?: string;
    username?: string;
    node: string;
  }
  interface Logger {
    info(format: string, ...params: any[]): void;
    warn(format: string, ...params: any[]): void;
    error(format: string, ...params: any[]): void;
  }
  interface StorageReadRequest { collection: string; key: string; userId: string; }
  interface StorageObject { collection: string; key: string; userId: string; value: { [key: string]: any }; version: string; }
  interface StorageWriteRequest { collection: string; key: string; userId: string; value: { [key: string]: any };
    version?: string; permissionRead?: number; permissionWrite?: number; }
  interface Nakama {
    storageRead(keys: StorageReadRequest[]): StorageObject[];
    storageWrite(objects: StorageWriteRequest[]): any[];
    storageList(userId: string | void, collection: string, limit?: number, cursor?: string): { objects?: StorageObject[]; cursor?: string };
    uuidv4(): string;
  }
  interface AuthenticateDeviceRequest {
    account?: { id?: string; vars?: { [key: string]: string } };
    create?: boolean;
    username?: string;
  }
  type RpcFunction = (ctx: Context, logger: Logger, nk: Nakama, payload: string) => string | void;
  type BeforeHookFunction<T> = (ctx: Context, logger: Logger, nk: Nakama, data: T) => T | void;
  interface Initializer {
    registerRpc(id: string, fn: RpcFunction): void;
    registerBeforeAuthenticateDevice(fn: BeforeHookFunction<AuthenticateDeviceRequest>): void;
  }
  type InitModule = (ctx: Context, logger: Logger, nk: Nakama, initializer: Initializer) => void;
}

// ---- Added by Agent B (social features). Interfaces merge with the ones above.
declare namespace nkruntime {
  // Fields a client may send to Nakama's own "update account" API (blocked for most fields, see social/profile.ts).
  interface UserUpdateAccount {
    username?: string | null; displayName?: string | null; avatarUrl?: string | null;
    langTag?: string | null; location?: string | null; timezone?: string | null;
  }
  interface Nakama {
    accountUpdateId(userId: string, username?: string | null, displayName?: string | null, timezone?: string | null,
      location?: string | null, langTag?: string | null, avatarUrl?: string | null, metadata?: { [key: string]: any } | null): void;
  }
  interface Initializer {
    registerBeforeUpdateAccount(fn: BeforeHookFunction<UserUpdateAccount>): void;
  }
  interface StorageDeleteRequest { collection: string; key: string; userId: string; version?: string; }
  interface Nakama {
    storageDelete(keys: StorageDeleteRequest[]): void;
    // recorded = keep a small "this id was deleted" record in Nakama's own tables.
    accountDeleteId(userId: string, recorded?: boolean): void;
  }
  interface Initializer {
    registerBeforeDeleteAccount(fn: BeforeHookFunction<any>): void;
  }
  // Lead: match tickets (T-35).
  interface Nakama {
    hmacSha256Hash(input: string, key: string): ArrayBuffer;
    base64UrlEncode(input: string | ArrayBuffer, padding?: boolean): string;
  }
  // Wallet (B-15): only server code can change it; Nakama keeps a ledger row for every change.
  interface WalletLedgerItem { id: string; userId: string; createTime: number; updateTime: number;
    changeset: { [currency: string]: number }; metadata: { [key: string]: any }; }
  interface Nakama {
    walletUpdate(userId: string, changeset: { [currency: string]: number }, metadata?: { [key: string]: any },
      updateLedger?: boolean): { updated: { [currency: string]: number }; previous: { [currency: string]: number } };
    walletLedgerList(userId: string, limit?: number, cursor?: string): { items: WalletLedgerItem[]; cursor?: string };
    usersGetId(userIds: string[]): { userId: string; [key: string]: any }[];     // only those who exist
    accountGetId(userId: string): { wallet: { [currency: string]: number } | string; [key: string]: any };
  }
}

// Lead: switch off Nakama's built-in client APIs that would skip our block/privacy/safety checks (T-40).
declare namespace nkruntime {
  type RtBeforeHookFunction = (ctx: Context, logger: Logger, nk: Nakama, envelope: any) => any;
  interface Initializer {
    registerBeforeWriteStorageObjects(fn: BeforeHookFunction<any>): void;
    registerBeforeDeleteStorageObjects(fn: BeforeHookFunction<any>): void;
    registerBeforeAddFriends(fn: BeforeHookFunction<any>): void;
    registerBeforeCreateGroup(fn: BeforeHookFunction<any>): void;
    registerBeforeJoinGroup(fn: BeforeHookFunction<any>): void;
    registerBeforeAddGroupUsers(fn: BeforeHookFunction<any>): void;
    registerRtBefore(id: string, fn: RtBeforeHookFunction): void;
  }
}

// Agent B (B-27): Google sign-in and linking.
declare namespace nkruntime {
  interface AuthenticateGoogleRequest {
    account?: { token?: string; vars?: { [key: string]: string } };
    create?: boolean;
    username?: string;
  }
  interface Initializer {
    registerBeforeAuthenticateGoogle(fn: BeforeHookFunction<AuthenticateGoogleRequest>): void;
  }
  interface Nakama {
    linkGoogle(userId: string, token: string): void;
  }
}

// Lead (ECO-003/004, D-1186): Google Play receipt checks and refund notifications.
declare namespace nkruntime {
  interface ValidatedPurchase { userId?: string; productId?: string; transactionId?: string; store?: number;
    purchaseTime?: number; createTime?: number; updateTime?: number; refundTime?: number; providerResponse?: string;
    environment?: number; seenBefore?: boolean; }
  interface ValidatePurchaseResponse { validatedPurchases: ValidatedPurchase[]; }
  interface Nakama {
    purchaseValidateGoogle(userId: string, receipt: string, persist?: boolean): ValidatePurchaseResponse;
  }
  type PurchaseNotificationGoogleFunction = (ctx: Context, logger: Logger, nk: Nakama, purchase: ValidatedPurchase, providerPayload: string) => void;
  interface Initializer {
    registerPurchaseNotificationGoogle(fn: PurchaseNotificationGoogleFunction): void;
  }
}

// ---- Added by the Lead for voice calls (PHN-004, server/src/voice.ts): authoritative matches.
declare namespace nkruntime {
  interface Presence { userId: string; sessionId: string; username: string; node: string; }
  interface MatchMessage { sender: Presence; opCode: number; data: any; reliable: boolean; receiveTimeMs: number; }
  interface MatchDispatcher {
    broadcastMessage(opCode: number, data: any, presences?: Presence[] | null, sender?: Presence | null, reliable?: boolean): void;
    matchKick(presences: Presence[]): void;
  }
  interface Nakama {
    matchCreate(module: string, params?: { [key: string]: any }): string;
  }
  interface MatchHandler {
    matchInit: any; matchJoinAttempt: any; matchJoin: any; matchLeave: any; matchLoop: any; matchTerminate: any; matchSignal: any;
  }
  interface Initializer {
    registerMatch(name: string, handler: MatchHandler): void;
  }
}
