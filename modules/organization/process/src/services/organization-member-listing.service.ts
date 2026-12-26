/**
 * The member listing step's page: a page of organizations' active members, each recorded as one
 * `member_listed` fact, so a peer fills its member copy from organization's log.
 * Spec: modules/organization/specs/organization-service.feature
 */
import type { EventingCommandSender } from "@langwatch/eventing";
import { nowInstant } from "@langwatch/time";
import { z } from "zod";

import type { RecordMemberListedCommandData } from "../eventing/organization-lifecycle.events.ts";
import type {
  OrganizationActiveMemberRow,
  OrganizationRepository,
} from "../repositories/organization.repository.ts";

// The released step resumes from one string. Complete pages keep their plain organization id.
const MEMBER_CURSOR_PREFIX = "!member-v1:";
const memberCursor = z.object({ afterId: z.string().min(1), afterUserId: z.string().min(1) });

function resumeFrom(cursor: string | null) {
  if (!cursor?.startsWith(MEMBER_CURSOR_PREFIX)) return { afterId: cursor };
  return memberCursor.parse(JSON.parse(cursor.slice(MEMBER_CURSOR_PREFIX.length)));
}

export type OrganizationMemberListingInput = {
  afterOrganizationId: string | null;
  limit: number;
  dryRun: boolean;
  signal?: AbortSignal;
  onProgress?: (page: { afterOrganizationId: string }) => Promise<void>;
};

export type OrganizationMemberListingSenders = Readonly<{
  recordMemberListed: Pick<EventingCommandSender<RecordMemberListedCommandData>, "sendBatch">;
}>;

export type OrganizationMemberListingPage = {
  lastOrganizationId: string | null;
  organizations: number;
  /** Facts sent; a dry run counts the ones a run would send, by the same rule. */
  listed: number;
};

type Dependencies = Readonly<{
  organizations: Pick<OrganizationRepository, "findActiveMemberPage">;
}>;

/**
 * Lists active memberships, each keyed on its organization and user, so a rerun records nothing
 * new. The sender arrives once organization_lifecycle registers.
 */
export class OrganizationMemberListingService {
  #senders: OrganizationMemberListingSenders | undefined;

  private constructor(private readonly deps: Dependencies) {}

  static create(deps: Dependencies): OrganizationMemberListingService {
    return new OrganizationMemberListingService(deps);
  }

  connect(senders: OrganizationMemberListingSenders): void {
    this.#senders = senders;
  }

  /** One page after `afterOrganizationId`; throws, so the step retries the page. */
  async listPage({
    afterOrganizationId,
    limit,
    dryRun,
    signal,
    onProgress,
  }: OrganizationMemberListingInput): Promise<OrganizationMemberListingPage> {
    // Taken before the read, so a membership change saved meanwhile is the newer fact.
    const occurredAt = nowInstant().epochMilliseconds;
    const page = await this.deps.organizations.findActiveMemberPage({
      ...resumeFrom(afterOrganizationId),
      limit,
    });
    let listed = 0;
    let previous: OrganizationActiveMemberRow | undefined;
    for await (const members of page.memberBatches) {
      signal?.throwIfAborted();
      listed += members.length;
      if (dryRun) continue;
      const senders = this.#senders;
      if (!senders) throw new Error("organization_lifecycle is not registered in this process");
      // Saving also waits for room in this step's queue. A large organization can outlive a run.
      if (previous && onProgress) {
        const position = { afterId: previous.organizationId, afterUserId: previous.userId };
        await onProgress({ afterOrganizationId: MEMBER_CURSOR_PREFIX + JSON.stringify(position) });
        signal?.throwIfAborted();
      }
      await senders.recordMemberListed.sendBatch(
        members.map(({ organizationId, userId, joinedAt }) => ({
          tenantId: organizationId,
          organizationId,
          userId,
          joinedAt: joinedAt.epochMilliseconds,
          backfilled: true as const,
          occurredAt,
        })),
      );
      previous = members.at(-1);
    }
    return {
      lastOrganizationId: page.lastOrganizationId,
      organizations: page.organizations,
      listed,
    };
  }
}
