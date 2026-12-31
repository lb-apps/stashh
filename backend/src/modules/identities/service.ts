import { v5 as uuidv5 } from "uuid";
import type { AuthUserAdmin } from "./auth-user-admin.js";
import type { ChannelIdentityRepository } from "./repository.js";
import type { ChannelProfile, ChannelProvider, ResolvedChannelIdentity } from "./types.js";

/**
 * Fixed namespace for channel-identity user ids. Changing it would orphan every
 * existing channel user, so it is a constant, not configuration.
 */
const CHANNEL_USER_NAMESPACE = "cd80b7e3-801a-49f7-ba0f-66160dd1526a";

/** The Stashh user id for a channel identity: stable, derivable, collision-free (UUIDv5). */
export function channelUserId(provider: ChannelProvider, externalId: string): string {
  return uuidv5(`${provider}:${externalId}`, CHANNEL_USER_NAMESPACE);
}

/** The files kept for a user outside the database, which the auth.users cascades do not reach. */
export interface UserFiles {
  clear(userId: string): Promise<void>;
}

/**
 * Maps people who reach Stashh through a messaging channel to Stashh users.
 *
 * Every step is idempotent, so concurrent or retried calls for the same identity
 * converge on one user without locks:
 *   1. the user id is derived (UUIDv5), not generated;
 *   2. Auth user creation with that id treats "already exists" as success;
 *   3. the mapping insert ignores duplicates.
 * A crash between steps leaves nothing orphaned — the next call completes the rest.
 */
export class ChannelIdentityService {
  constructor(
    private readonly identities: ChannelIdentityRepository,
    private readonly authAdmin: AuthUserAdmin,
    private readonly reservedEmailDomain: string,
    private readonly files: UserFiles,
  ) {}

  /** Resolves (or creates) the user, then records `profile` when the channel sent one. */
  async resolve(provider: ChannelProvider, externalId: string, profile?: ChannelProfile): Promise<ResolvedChannelIdentity> {
    const resolved = await this.resolveUser(provider, externalId);
    if (profile) await this.identities.saveProfile(provider, externalId, profile);
    return resolved;
  }

  /**
   * Refreshes the profile of an existing identity only — never creates one, so a refresh
   * racing an erase cannot bring the person back. False when there is no such identity.
   */
  updateProfile(provider: ChannelProvider, externalId: string, profile: ChannelProfile): Promise<boolean> {
    return this.identities.saveProfile(provider, externalId, profile);
  }

  /** External ids whose profile is missing or older than `syncedBefore`, for the channel to refresh. */
  listProfileStale(provider: ChannelProvider, page: { syncedBefore: Date; after?: string; limit: number }): Promise<string[]> {
    return this.identities.listProfileStale(provider, page);
  }

  private async resolveUser(provider: ChannelProvider, externalId: string): Promise<ResolvedChannelIdentity> {
    const existing = await this.identities.find(provider, externalId);
    if (existing) return { ...existing, created: false };

    const userId = channelUserId(provider, externalId);
    const outcome = await this.authAdmin.createUser({
      id: userId,
      email: `${provider}-${externalId}@${this.reservedEmailDomain}`,
      appMetadata: { channel: provider },
    });
    await this.identities.insert({ provider, externalId, userId });

    return { provider, externalId, userId, created: outcome === "created" };
  }

  /**
   * Erases a channel user and all of their data (identity, recognitions, saved places,
   * lists) via the auth.users cascades, their files first: an erase that fails there is retried
   * with the user still in place. Returns the user id either way, so the channel can
   * also erase what it keeps under that id elsewhere; `erased` is false when nothing existed.
   */
  async erase(provider: ChannelProvider, externalId: string): Promise<{ userId: string; erased: boolean }> {
    const userId = (await this.identities.find(provider, externalId))?.userId ?? channelUserId(provider, externalId);
    await this.files.clear(userId);
    return { userId, erased: (await this.authAdmin.deleteUser(userId)) === "deleted" };
  }
}
