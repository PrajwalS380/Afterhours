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
