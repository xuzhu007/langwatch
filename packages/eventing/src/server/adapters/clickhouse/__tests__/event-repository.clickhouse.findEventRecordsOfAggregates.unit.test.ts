/**
 * @vitest-environment node
 *
 * Spec: packages/eventing/specs/own-event-store.feature
 */
import {
  createEventingRetentionConfiguration,
  EventingClickHouseEventRepository,
  type EventLogIdIndex,
} from "@langwatch/eventing/server";
import { describe, expect, it, vi } from "vitest";

const retention = createEventingRetentionConfiguration({ defaultRetentionDays: 49 });

function rowOf({ tenantId, aggregateId }: { tenantId: string; aggregateId: string }) {
  return {
    TenantId: tenantId,
    AggregateId: aggregateId,
    EventId: `evt-${tenantId}-${aggregateId}`,
    EventTimestamp: 1_700_000_000_000,
    EventOccurredAt: 1_700_000_000_000,
    EventType: "test.integration.event",
    EventPayload: { note: "kept" },
    EventVersion: "2025-12-14",
    ProcessingTraceparent: "",
    IdempotencyKey: "",
  };
}

function repositoryAnswering(rows: ReturnType<typeof rowOf>[], eventLogIndex?: EventLogIdIndex) {
  const query = vi.fn(async (_request: Record<string, unknown>) => ({
    json: async <Row>(): Promise<Row[]> =>
      rows.flatMap((row): Row[] => [JSON.parse(JSON.stringify(row))]),
  }));
  const resolveClient = vi.fn(async (_tenantId: string) => ({ query, insert: vi.fn() }));
  const repository = EventingClickHouseEventRepository.create({
    resolveClient,
    retention,
    ...(eventLogIndex ? { eventLogIndex } : {}),
  });
  return { repository, query, resolveClient };
}

describe("EventingClickHouseEventRepository.findEventRecordsOfAggregates", () => {
  describe("given a backfill page with one aggregate per tenant", () => {
    const aggregates = Array.from({ length: 2000 }, (_, i) => ({
      tenantId: `user-${i}`,
      aggregateId: `user-${i}`,
    }));
    const request = { aggregates, aggregateType: "user" };

    /** @scenario "A large tenant set reads history within the index query budget" */
    it("bounds simultaneous index reads and uses the earliest time even on the last tenant", async () => {
      let pending = 0;
      let peak = 0;
      const { repository, query } = repositoryAnswering([], {
        reader: {
          targetOf: async () => "shared",
          indexBounds: async ({ tenantId }) => {
            pending++;
            peak = Math.max(peak, pending);
            await Promise.resolve();
            pending--;
            return { n: 1, fromMs: tenantId === "user-1999" ? 100 : 200, toMs: 300 };
          },
        },
        readiness: { isReady: () => true },
      });

      await repository.findEventRecordsOfAggregates(request);

      expect(peak).toBeLessThanOrEqual(16);
      expect(query).toHaveBeenCalledTimes(1);
      expect(query.mock.calls[0]?.[0]).toMatchObject({ query_params: { occurredAtFromMs: 100 } });
    });

    /** @scenario "A large tenant set reads history within the index query budget" */
    it("keeps the full history on a miss without probing the remaining groups", async () => {
      const indexBounds = vi.fn(async ({ tenantId }: { tenantId: string }) => ({
        n: tenantId === "user-20" ? 0 : 1,
        fromMs: 200,
        toMs: 300,
      }));
      const { repository, query } = repositoryAnswering([], {
        reader: { targetOf: async () => "shared", indexBounds },
        readiness: { isReady: () => true },
      });

      await repository.findEventRecordsOfAggregates(request);

      expect(indexBounds.mock.calls.length).toBeLessThan(aggregates.length);
      expect(query).toHaveBeenCalledTimes(1);
      expect(query.mock.calls[0]?.[0]).toMatchObject({ SKIP_COLD_SCAN_CHECK: true });
      expect(query.mock.calls[0]?.[0]?.query_params).not.toHaveProperty("occurredAtFromMs");
    });
  });

  describe("when many aggregates are read in one read", () => {
    /** @scenario "A read of many aggregates asks the event log by tenant set first" */
    it("sends one query filtering the tenant set first and declares that set", async () => {
      const { repository, query, resolveClient } = repositoryAnswering([]);

      await repository.findEventRecordsOfAggregates({
        aggregates: [
          { tenantId: "user-1", aggregateId: "user-1" },
          { tenantId: "user-2", aggregateId: "user-2" },
        ],
        aggregateType: "user",
      });

      expect(query).toHaveBeenCalledTimes(1);
      expect(resolveClient).toHaveBeenCalledWith("user-1");
      const request = query.mock.calls[0]?.[0];
      const where = String(request?.query).replace(/\s+/g, " ");
      expect(where).toContain(
        "WHERE TenantId IN ({tenantIds:Array(String)}) AND AggregateType = {aggregateType:String} AND AggregateId IN ({aggregateIds:Array(String)})",
      );
      expect(request).toMatchObject({
        query_params: {
          tenantIds: ["user-1", "user-2"],
          aggregateType: "user",
          aggregateIds: ["user-1", "user-2"],
        },
        tenantIds: ["user-1", "user-2"],
      });
    });

    it("answers each asked pair's records and drops a pair it was not asked for", async () => {
      const { repository } = repositoryAnswering([
        rowOf({ tenantId: "user-1", aggregateId: "user-1" }),
        rowOf({ tenantId: "user-1", aggregateId: "user-2" }),
        rowOf({ tenantId: "user-2", aggregateId: "user-2" }),
      ]);

      const records = await repository.findEventRecordsOfAggregates({
        aggregates: [
          { tenantId: "user-1", aggregateId: "user-1" },
          { tenantId: "user-2", aggregateId: "user-2" },
        ],
        aggregateType: "user",
      });

      expect(records.map(({ TenantId, AggregateId }) => `${TenantId}/${AggregateId}`)).toEqual([
        "user-1/user-1",
        "user-2/user-2",
      ]);
      expect(records[0]).toMatchObject({ AggregateType: "user", EventPayload: { note: "kept" } });
    });

    it("asks nothing when no aggregate is asked", async () => {
      const { repository, query } = repositoryAnswering([]);

      expect(
        await repository.findEventRecordsOfAggregates({ aggregates: [], aggregateType: "user" }),
      ).toEqual([]);
      expect(query).not.toHaveBeenCalled();
    });
  });
});
