-- LangWatch fork 3.25.0 (66d2ce6b22) → 3.31.0 (upstream 1edc0e59ff).
-- PostgreSQL 16. 先停旧 app/worker 并备份。在会话中把 search_path 设置为实际业务 schema。
-- 在同一连接执行整个文件；psql 使用 -X -v ON_ERROR_STOP=1 -f。失败则 ROLLBACK 后排查。
-- 全部业务变更和 20 条 Prisma 登记在一个事务内提交。已执行成功时直接运行 verify.sql。
BEGIN;
SELECT set_config('search_path', quote_ident(current_schema()) || ', pg_temp', true);
LOCK TABLE "_prisma_migrations" IN SHARE ROW EXCLUSIVE MODE;

CREATE TEMP TABLE lw331_assertion (
    requirement text NOT NULL,
    ok boolean NOT NULL CHECK (ok)
) ON COMMIT DROP;
CREATE TEMP TABLE lw331_expected (
    release text NOT NULL,
    migration_name text PRIMARY KEY,
    checksum text NOT NULL
) ON COMMIT DROP;
INSERT INTO lw331_expected VALUES
    ('3.26.0', '20261118150000_governance_agent_kill_switch', '17211dcbcff7bcdbcd5992d0bf31faa75018b9ca6a513599d3b7000e26fec551'),
    ('3.26.0', '20261118150001_governance_agent_stop_plan_version', 'c2e27dfe302dbc77d9977384b1ea16bc7746d994ac3ee454cc799b63fd6d3f04'),
    ('3.26.0', '20261118150002_scenario_judge_trace_wait', '7e489f980a26098b5f759d1ccb184708118b4a590bf8d71e3330f5809891dc21'),
    ('3.26.0', '20261118150003_simulation_suite_judge_trace_wait', '63ff7aea92c0311bb76618374284189a7d9cd4e6541cbfbc93f29bfd56c0ba91'),
    ('3.26.0', '20261118150004_langy_pull_requests', 'b1c2eb71496d6b3635ac4609c83bf5ce268db85376e48ad56e663ccc4e9d9f77'),
    ('3.27.0', '20261122120000_retention_apply_status', '952b9b8d9514ab7e09f5af1bb1988c808a381fc08333f73c9f70b8497d985c99'),
    ('3.28.0', '20261122120001_add_gateway_a2a_target', '3c4b0c6c75823103b4714e8089578b093bfd9ea1758e174fb0226a115a0a1eb6'),
    ('3.28.0', '20261122120002_add_gateway_a2a_target_change_events', '6dece51baf564926d755afd6052fef956a3cf6d6790b41d92c3f18c0dd020acf'),
    ('3.29.0', '20261124120000_billing_only_membership', '6c8620160dbdbd9ca952012d67118b1d27a227681f146ea835720eeab6f061e7'),
    ('3.29.0', '20261124120001_nurturing_organization_plan', '91d34534d0e7d526a5f428fec88a5b158d518ba605cd4757f884a27cd6fa91ab'),
    ('3.29.0', '20261124120002_nurturing_virtual_key', 'b47efb1023191c4f5e69fddc934b92b944feacd6815007e2d36a7ca9056e85bd'),
    ('3.29.0', '20261124120003_nurturing_erased_user', '5da25bd2c34823a2a73a632a796db9195d4debcc016bb39e119961015949b9da'),
    ('3.29.0', '20261124120004_nurturing_evaluation_day_and_fold_columns', 'd7f18a42c40fc9d34aca1dcbe42f0ec2e9aa2f16d2d4a9c11387a415865c0a1a'),
    ('3.29.0', '20261124120005_nurturing_project_trace_day_count', 'd321e9898d8ce39a983a318562b4010c3c8c034cae825b332fd614904960b263'),
    ('3.29.0', '20261124130000_dashboards_v2_home_product', '707624b33a584507e844c9636e2befa94b51c1d605d75455a056a2df4b7c94fb'),
    ('3.29.0', '20261125120000_digest', '81255e59d950aa7e0abff2de6cbbdb6d780eacc1abd8af6dd90d211f86579227'),
    ('3.29.0', '20261125140000_governance_cloud_agent_discovery', '49a9c3258dd0315051d0f05f7e2b360c583d302cf27172c376b1b2cbd623385e'),
    ('3.30.0', '20261125140001_model_provider_last_listed_model_ids', '7428a5d51911c50b427ad896047987bd231cdc5e9fa316422ab326d03759252d'),
    ('3.31.0', '20261125160000_dashboards_v2_my_dashboard_owner', '3342e54139116c3bc49505d1ec64e2bbb8157e00c6998c64e21bf45df0496067'),
    ('3.31.0', '20261126120000_stored_object_owner_links', 'e18300a4a8ab4a6b211fdec12b4f339d8601db96d6a054f80bd75eaaeabee718');

INSERT INTO lw331_assertion VALUES
    ('Latest two 3.25.0 migrations applied with original checksums',
     (SELECT count(*) = 2 AND count(DISTINCT migration_name) = 2 FROM "_prisma_migrations"
       WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL AND (migration_name, checksum) IN (
        ('20261118120000_braids_authz_braid_write', 'e8cc7d170d5ad981dd641ed700979f295bf1d4f63e6ad042fc6586a66e67b107'),
        ('20261118140000_braids_authz_organization_enabled', 'e68ffc66932e8375ba9878d65d7b7b8c297f18873d4a31d64c11b89927c968df')))),
    ('No unfinished or newer active Prisma migrations',
     NOT EXISTS (SELECT 1 FROM "_prisma_migrations" WHERE rolled_back_at IS NULL
                  AND (finished_at IS NULL OR migration_name > '20261118140000_braids_authz_organization_enabled')));

-- Partial/out-of-band DDL needs reconciliation before Prisma history can be registered.
INSERT INTO lw331_assertion
SELECT 'New relation must be absent before upgrade: ' || t, to_regclass(format('%I.%I', current_schema(), t)) IS NULL
FROM (VALUES
    ('AgentStopPlanTarget'),
    ('GovernanceAwsConnection'),
    ('AgentStop'),
    ('AgentStopClaim'),
    ('AgentStopTargetPriorState'),
    ('AgentStopPlan'),
    ('LangyPullRequest'),
    ('RetentionApplyStatus'),
    ('GatewayA2ATarget'),
    ('NurturingOrganizationPlan'),
    ('NurturingVirtualKey'),
    ('NurturingErasedUser'),
    ('NurturingProjectEvaluationDay'),
    ('NurturingProjectTraceDayCount'),
    ('DigestCohortOrganization'),
    ('DigestSubscription'),
    ('DigestProjectWeek'),
    ('DigestUserWeek'),
    ('DigestSend'),
    ('DigestSettings'),
    ('AgentRegistrySettings'),
    ('DiscoveredAgentListing'),
    ('StoredObjectOwner')
) AS expected(t);

INSERT INTO lw331_assertion
SELECT requirement || ' must be absent before upgrade', NOT ok FROM (
SELECT 'Column ' || t || '.' || c AS requirement, EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = current_schema() AND table_name = t AND column_name = c
) AS ok
FROM (VALUES
    ('Scenario', 'traceQuietPeriodMs'),
    ('Scenario', 'traceWaitTimeoutMs'),
    ('SimulationSuite', 'traceQuietPeriodMs'),
    ('SimulationSuite', 'traceWaitTimeoutMs'),
    ('LangyConversationProjection', 'ciFollowUpsInARow'),
    ('OrganizationInvite', 'billingOnly'),
    ('OrganizationUser', 'billingOnly'),
    ('NurturingOrganization', 'adminAt'),
    ('NurturingOrganizationPlan', 'appliedEventIds'),
    ('NurturingOrganizationPlan', 'winnerEventId'),
    ('DashboardsV2', 'homeProduct'),
    ('ModelProvider', 'lastListedModelIds'),
    ('DashboardsV2', 'myDashboardOfUserId')
) AS expected(t, c)
) AS columns_before;

-- 01/20  LangWatch 3.26.0  20261118150000_governance_agent_kill_switch
-- source SHA-256: 17211dcbcff7bcdbcd5992d0bf31faa75018b9ca6a513599d3b7000e26fec551
-- Governance's agent kill switch (enterprise/modules/governance/specs/agent-kill-switch.feature):
-- stop plans, the AWS connections Bedrock targets sign with, and the stop projection. All new.
CREATE TABLE IF NOT EXISTS "AgentStopPlanTarget" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "agentId" TEXT NOT NULL,
    "position" INTEGER NOT NULL,
    "label" TEXT NOT NULL,
    "target" JSONB NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AgentStopPlanTarget_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "GovernanceAwsConnection" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "accessKeyId" TEXT,
    "encryptedSecretAccessKey" TEXT,
    "roleArn" TEXT,
    "encryptedExternalId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "GovernanceAwsConnection_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "AgentStop" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "agentId" TEXT NOT NULL,
    "agentName" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "severity" TEXT NOT NULL,
    "approval" TEXT NOT NULL,
    "trigger" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "requestedByUserId" TEXT,
    "requestedByApiKeyId" TEXT,
    "decidedByUserId" TEXT,
    "decidedByApiKeyId" TEXT,
    "restoredByUserId" TEXT,
    "restoredByApiKeyId" TEXT,
    "targets" JSONB NOT NULL,
    "requestedAt" TIMESTAMP(3) NOT NULL,
    "decidedAt" TIMESTAMP(3),
    "quarantinedAt" TIMESTAMP(3),
    "restoreRequestedAt" TIMESTAMP(3),
    "restoredAt" TIMESTAMP(3),
    "lastAppliedEventId" TEXT NOT NULL,
    "lastAcceptedAt" BIGINT NOT NULL,
    "lastOccurredAt" BIGINT NOT NULL,
    "projectionVersion" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AgentStop_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "AgentStopClaim" (
    "organizationId" TEXT NOT NULL,
    "agentId" TEXT NOT NULL,
    "stopId" TEXT NOT NULL,
    "claimedAt" TIMESTAMP(3) NOT NULL,
    "sentAt" TIMESTAMP(3),
    "decision" TEXT,
    "decisionTakenAt" TIMESTAMP(3),

    CONSTRAINT "AgentStopClaim_pkey" PRIMARY KEY ("organizationId","agentId")
);

CREATE TABLE IF NOT EXISTS "AgentStopTargetPriorState" (
    "organizationId" TEXT NOT NULL,
    "stopId" TEXT NOT NULL,
    "targetId" TEXT NOT NULL,
    "wasStopped" BOOLEAN NOT NULL,
    "recordedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "AgentStopTargetPriorState_pkey" PRIMARY KEY ("organizationId","stopId","targetId")
);

CREATE INDEX IF NOT EXISTS "AgentStopPlanTarget_organizationId_agentId_idx" ON "AgentStopPlanTarget"("organizationId", "agentId");

CREATE INDEX IF NOT EXISTS "GovernanceAwsConnection_organizationId_idx" ON "GovernanceAwsConnection"("organizationId");

CREATE INDEX IF NOT EXISTS "AgentStop_organizationId_agentId_idx" ON "AgentStop"("organizationId", "agentId");

CREATE INDEX IF NOT EXISTS "AgentStop_organizationId_status_idx" ON "AgentStop"("organizationId", "status");

-- 02/20  LangWatch 3.26.0  20261118150001_governance_agent_stop_plan_version
-- source SHA-256: c2e27dfe302dbc77d9977384b1ea16bc7746d994ac3ee454cc799b63fd6d3f04
-- Governance's agent kill switch: each agent's stop plan version, so a save over a plan someone
-- else saved since it was read is refused (enterprise/modules/governance/specs/agent-kill-switch.feature).
CREATE TABLE IF NOT EXISTS "AgentStopPlan" (
    "organizationId" TEXT NOT NULL,
    "agentId" TEXT NOT NULL,
    "version" INTEGER NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AgentStopPlan_pkey" PRIMARY KEY ("organizationId","agentId")
);

-- 03/20  LangWatch 3.26.0  20261118150002_scenario_judge_trace_wait
-- source SHA-256: 7e489f980a26098b5f759d1ccb184708118b4a590bf8d71e3330f5809891dc21
-- IRREVERSIBLE: adds two nullable columns to "Scenario".
-- A rollback leaves them in place; dropping them is an operator step confirmed in Ops.
-- The judge's verdict-time trace wait per scenario (specs/scenarios/judge-trace-wait-settings.feature).
ALTER TABLE "Scenario"
  ADD COLUMN IF NOT EXISTS "traceQuietPeriodMs" INTEGER,
  ADD COLUMN IF NOT EXISTS "traceWaitTimeoutMs" INTEGER;

-- 04/20  LangWatch 3.26.0  20261118150003_simulation_suite_judge_trace_wait
-- source SHA-256: 63ff7aea92c0311bb76618374284189a7d9cd4e6541cbfbc93f29bfd56c0ba91
-- IRREVERSIBLE: adds two nullable columns to "SimulationSuite".
-- A rollback leaves them in place; dropping them is an operator step confirmed in Ops.
-- The judge's verdict-time trace wait per run plan (specs/scenarios/judge-trace-wait-settings.feature).
ALTER TABLE "SimulationSuite"
  ADD COLUMN IF NOT EXISTS "traceQuietPeriodMs" INTEGER,
  ADD COLUMN IF NOT EXISTS "traceWaitTimeoutMs" INTEGER;

-- 05/20  LangWatch 3.26.0  20261118150004_langy_pull_requests
-- source SHA-256: b1c2eb71496d6b3635ac4609c83bf5ce268db85376e48ad56e663ccc4e9d9f77
-- IRREVERSIBLE: creates the "LangyPullRequest" table.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- One row per pull request Langy opened: finished checks look it up by repository and number to
-- wake the conversation, and the daily pull request cap counts a person's rows by day
-- (modules/langy/specs/langy-ci-follow-up.feature). Expand only; rebuilt by a projection replay.
CREATE TABLE IF NOT EXISTS "LangyPullRequest" (
    "id" TEXT NOT NULL,
    "projectId" TEXT NOT NULL,
    "repositoryFullName" TEXT NOT NULL,
    "prNumber" INTEGER NOT NULL,
    "conversationId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "openedAt" DOUBLE PRECISION NOT NULL,
    "sourceEventId" TEXT NOT NULL,

    CONSTRAINT "LangyPullRequest_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "LangyPullRequest_repositoryFullName_prNumber_key"
  ON "LangyPullRequest"("repositoryFullName", "prNumber");

CREATE INDEX IF NOT EXISTS "LangyPullRequest_userId_openedAt_idx"
  ON "LangyPullRequest"("userId", "openedAt");

-- The conversation's CI follow-ups since the person last wrote. A constant default adds no
-- rewrite; rows folded before it existed had no follow-ups, so 0 is their true count.
ALTER TABLE "LangyConversationProjection"
  ADD COLUMN IF NOT EXISTS "ciFollowUpsInARow" INTEGER NOT NULL DEFAULT 0;

-- 06/20  LangWatch 3.27.0  20261122120000_retention_apply_status
-- source SHA-256: 952b9b8d9514ab7e09f5af1bb1988c808a381fc08333f73c9f70b8497d985c99
-- IRREVERSIBLE: creates the "RetentionApplyStatus" table.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- Per retention scope, the latest change saved there, the latest exact apply and raise it asked
-- for, and the latest change that did not lengthen the period, so the settings page says whether a
-- change was applied
-- (modules/data-retention/specs/retention-apply-record.feature). Expand only; rebuilt by a replay.
CREATE TABLE IF NOT EXISTS "RetentionApplyStatus" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "scopeType" "RetentionPolicyScopeType" NOT NULL,
    "scopeId" TEXT NOT NULL,
    "changedAt" DOUBLE PRECISION,
    "appliedAt" DOUBLE PRECISION,
    "raisedAt" DOUBLE PRECISION,
    "shortenedAt" DOUBLE PRECISION,
    "createdAt" DOUBLE PRECISION NOT NULL,
    "updatedAt" DOUBLE PRECISION NOT NULL,
    "occurredAt" DOUBLE PRECISION NOT NULL,
    "acceptedAt" DOUBLE PRECISION NOT NULL,
    "lastEventId" TEXT NOT NULL,
    "projectionVersion" TEXT NOT NULL,

    CONSTRAINT "RetentionApplyStatus_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "RetentionApplyStatus_organizationId_scopeType_scopeId_key"
  ON "RetentionApplyStatus"("organizationId", "scopeType", "scopeId");

-- 07/20  LangWatch 3.28.0  20261122120001_add_gateway_a2a_target
-- source SHA-256: 3c4b0c6c75823103b4714e8089578b093bfd9ea1758e174fb0226a115a0a1eb6
-- IRREVERSIBLE: adds the GatewayA2ATarget table and its indexes.
-- A rollback leaves them in place; dropping the table is an operator step confirmed in Ops.
-- The table is new, so nothing here locks a table the serving release writes.
CREATE TABLE IF NOT EXISTS "GatewayA2ATarget" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "projectId" TEXT,
    "name" TEXT NOT NULL,
    "agentName" TEXT NOT NULL,
    "cardUrl" TEXT NOT NULL,
    "upstreamUrl" TEXT NOT NULL,
    "encryptedUpstreamHeaders" TEXT,
    "restrictToAllowList" BOOLEAN NOT NULL DEFAULT false,
    "allowedVirtualKeyIds" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    "blocked" BOOLEAN NOT NULL DEFAULT false,
    "blockReason" TEXT,
    "createdById" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    "archivedAt" TIMESTAMP(3),
    CONSTRAINT "GatewayA2ATarget_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "GatewayA2ATarget_organizationId_projectId_idx" ON "GatewayA2ATarget"("organizationId", "projectId");

-- One live target per name and scope; COALESCE folds the org-wide scope (null projectId) into one key.
CREATE UNIQUE INDEX IF NOT EXISTS "GatewayA2ATarget_live_name_key" ON "GatewayA2ATarget"("organizationId", COALESCE("projectId", ''), "name") WHERE "archivedAt" IS NULL;

-- 08/20  LangWatch 3.28.0  20261122120002_add_gateway_a2a_target_change_events
-- source SHA-256: 6dece51baf564926d755afd6052fef956a3cf6d6790b41d92c3f18c0dd020acf
-- IRREVERSIBLE: Postgres cannot remove an enum value, and a value holds no data to roll back.
-- Gateway change feed kinds for A2A target writes, so gateways refetch bundles.
ALTER TYPE "GatewayChangeEventKind" ADD VALUE IF NOT EXISTS 'A2A_TARGET_CREATED';
ALTER TYPE "GatewayChangeEventKind" ADD VALUE IF NOT EXISTS 'A2A_TARGET_UPDATED';
ALTER TYPE "GatewayChangeEventKind" ADD VALUE IF NOT EXISTS 'A2A_TARGET_DELETED';

-- 09/20  LangWatch 3.29.0  20261124120000_billing_only_membership
-- source SHA-256: 6c8620160dbdbd9ca952012d67118b1d27a227681f146ea835720eeab6f061e7
-- IRREVERSIBLE: adds the billingOnly flag to invitations and memberships (ADR-205).
-- A rollback leaves the columns in place; the previous release never names them.
-- A constant DEFAULT is a catalogue-only change, so neither ALTER rewrites its table.
ALTER TABLE "OrganizationInvite" ADD COLUMN IF NOT EXISTS "billingOnly" BOOLEAN NOT NULL DEFAULT false;

ALTER TABLE "OrganizationUser" ADD COLUMN IF NOT EXISTS "billingOnly" BOOLEAN NOT NULL DEFAULT false;

-- 10/20  LangWatch 3.29.0  20261124120001_nurturing_organization_plan
-- source SHA-256: 91d34534d0e7d526a5f428fec88a5b158d518ba605cd4757f884a27cd6fa91ab
-- Nurturing's own copy of each organization's plan, owned by nurturing, folded from billing's
-- lw.billing.subscription_changed facts (ARCHITECTURE §9). The newest billing fact wins, and a
-- real fact wins a tie over a catch-up (ADR-174 decision 17). Customer.io hears a fact only when
-- it changes this row, so a stale or losing fact sends nothing. An organization with no fact
-- since this copy has no row.
--
-- Expand only: a new table nobody else reads or writes. Nothing is altered or dropped.
-- No foreign key.
--
-- Spec: enterprise/modules/nurturing/specs/customer-io-plan-traits.feature
--
-- IRREVERSIBLE: there is no down migration. It reverses by hand:
--
--   DROP TABLE "NurturingOrganizationPlan";

CREATE TABLE IF NOT EXISTS "NurturingOrganizationPlan" (
    "organizationId" TEXT NOT NULL,
    "plan" TEXT,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "fromCatchUp" BOOLEAN NOT NULL,

    CONSTRAINT "NurturingOrganizationPlan_pkey" PRIMARY KEY ("organizationId")
);

-- 11/20  LangWatch 3.29.0  20261124120002_nurturing_virtual_key
-- source SHA-256: b47efb1023191c4f5e69fddc934b92b944feacd6815007e2d36a7ca9056e85bd
-- Nurturing's own copy of each gateway virtual key, owned by nurturing, folded from gateway's
-- lw.governance.vk_lifecycle facts (ARCHITECTURE §9): the key's organization, name, the person
-- who created it (from the created fact alone), the person it acts for and its purpose (each the
-- latest non-null value by the fact's time), and when it was last disabled, enabled and revoked.
-- Every column folds order-free, so a redelivery or a late fact changes nothing. A budget
-- crossing reads its key's name, holder and state here. A key created before this copy is filled
-- at deploy by nurturing's replay steps from gateway's log; one with no fact left in it has no
-- row, and its crossings send nothing.
--
-- Expand only: a new table nobody else reads or writes. Nothing is altered or dropped.
-- No foreign key.
--
-- Spec: enterprise/modules/nurturing/specs/gateway-facts.feature
--
-- IRREVERSIBLE: there is no down migration. It reverses by hand:
--
--   DROP TABLE "NurturingVirtualKey";

CREATE TABLE IF NOT EXISTS "NurturingVirtualKey" (
    "virtualKeyId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "keyCreatedAt" TIMESTAMP(3),
    "creatorUserId" TEXT,
    "principalUserId" TEXT,
    "principalUserIdAt" TIMESTAMP(3),
    "purpose" TEXT,
    "purposeAt" TIMESTAMP(3),
    "disabledAt" TIMESTAMP(3),
    "enabledAt" TIMESTAMP(3),
    "revokedAt" TIMESTAMP(3),

    CONSTRAINT "NurturingVirtualKey_pkey" PRIMARY KEY ("virtualKeyId")
);

CREATE INDEX IF NOT EXISTS "NurturingVirtualKey_creatorUserId_idx" ON "NurturingVirtualKey" ("creatorUserId");
CREATE INDEX IF NOT EXISTS "NurturingVirtualKey_principalUserId_idx" ON "NurturingVirtualKey" ("principalUserId");

-- 12/20  LangWatch 3.29.0  20261124120003_nurturing_erased_user
-- source SHA-256: 5da25bd2c34823a2a73a632a796db9195d4debcc016bb39e119961015949b9da
-- Each account nurturing erased, as a SHA-256 of its id and never the id itself, owned by
-- nurturing. A gateway lifecycle fact folded into "NurturingVirtualKey" stores no creator or
-- holder whose hash is here, so a fact stamped before an erasure that lands after it cannot
-- name the erased account again: not on a key with no holder yet, not on a key copied after
-- the erasure, and not from a late created fact (https://github.com/langwatch/tasks/issues/1204).
-- The hash is of "nurturing-erased-user:" + the id. User ids are nanoids (~126 random bits), so
-- a keyed hash (as governance uses for guessable emails) isn't needed; the prefix stops joins
-- with the bare SHA-256 of an id that nurturing's delivery claim keys carry.
--
-- Expand only: a new table nobody else reads or writes. Nothing is altered or dropped.
-- No foreign key.
--
-- Spec: enterprise/modules/nurturing/specs/gateway-facts.feature
--
-- IRREVERSIBLE: there is no down migration. It reverses by hand:
--
--   DROP TABLE "NurturingErasedUser";

CREATE TABLE IF NOT EXISTS "NurturingErasedUser" (
    "userIdHash" TEXT NOT NULL,
    "erasedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "NurturingErasedUser_pkey" PRIMARY KEY ("userIdHash")
);

-- 13/20  LangWatch 3.29.0  20261124120004_nurturing_evaluation_day_and_fold_columns
-- source SHA-256: d7f18a42c40fc9d34aca1dcbe42f0ec2e9aa2f16d2d4a9c11387a415865c0a1a
-- Nurturing's projections replace its subscriber-written copies (build plan, commit 2):
--
--   * "NurturingOrganization"."adminAt": the stamp of the fact that named the admin, so a
--     projection keeps the latest-stamped admin whatever order facts arrive in.
--   * "NurturingOrganizationPlan"."appliedEventIds" and "winnerEventId": the plan peer fold's
--     delivery dedupe and the id of the fact that last changed the row (the one allowed to send).
--   * "NurturingProjectEvaluationDay": one row per project and UTC day with an evaluation, written
--     insert-ignore from evaluation's lifecycle_completed. It replaces the `evaluation` rows of
--     "NurturingProjectUsageView", which held the same days inside `folded`.
--
-- The days already held by `evaluation` usage rows are copied into the new table, one row per
-- entry of `folded.activeDays`. Nothing is updated or deleted: the old `evaluation` rows stay,
-- unread; removing them is a named operator step.
--
-- Expand only: new nullable or defaulted columns and a new table. Nothing is dropped.
-- No foreign key, as for NurturingProjectTraceDay.
--
-- Spec: enterprise/modules/nurturing/specs/project-usage.feature
--
-- Not reversed automatically (there is no down migration); the manual reverse is:
--
--   DROP TABLE "NurturingProjectEvaluationDay";
--   ALTER TABLE "NurturingOrganizationPlan" DROP COLUMN "winnerEventId", DROP COLUMN "appliedEventIds";
--   ALTER TABLE "NurturingOrganization" DROP COLUMN "adminAt";

ALTER TABLE "NurturingOrganization" ADD COLUMN IF NOT EXISTS "adminAt" TIMESTAMP(3);

ALTER TABLE "NurturingOrganizationPlan" ADD COLUMN IF NOT EXISTS "appliedEventIds" TEXT[] DEFAULT ARRAY[]::TEXT[], ADD COLUMN IF NOT EXISTS "winnerEventId" TEXT;

CREATE TABLE IF NOT EXISTS "NurturingProjectEvaluationDay" (
    "projectId" TEXT NOT NULL,
    "day" TEXT NOT NULL,

    CONSTRAINT "NurturingProjectEvaluationDay_pkey" PRIMARY KEY ("projectId", "day")
);

INSERT INTO "NurturingProjectEvaluationDay" ("projectId", "day")
SELECT usage."projectId", days.day
FROM "NurturingProjectUsageView" AS usage
-- The guard sits inside the function's input because SQL may call the function before any WHERE
-- filter, and a non-array activeDays would then abort the migration.
CROSS JOIN LATERAL jsonb_array_elements_text(
  CASE WHEN jsonb_typeof(usage."folded" -> 'activeDays') = 'array'
    THEN usage."folded" -> 'activeDays'
    ELSE '[]'::jsonb
  END
) AS days(day)
WHERE usage."owner" = 'evaluation'
ON CONFLICT DO NOTHING;

-- 14/20  LangWatch 3.29.0  20261124120005_nurturing_project_trace_day_count
-- source SHA-256: d321e9898d8ce39a983a318562b4010c3c8c034cae825b332fd614904960b263
-- Nurturing's own trace counts as peer folds (ARCHITECTURE §9), owned by nurturing: one row per
-- project, UTC day of append time and source. `spans` rows are folded from trace's span_received (a
-- customer root span is one trace), `failures` rows from trace's lw.trace.trace_failed. Each fold
-- owns its rows, applied event ids and projection version; readers sum a day's sources. A
-- projection replay rebuilds the rows from trace's log. Replaces "NurturingProjectTraceDay", which
-- stays in place, unread; dropping it is an operator step.
--
-- The new table is seeded from NurturingProjectTraceDay, so the readers that switch to it at deploy
-- never see fewer traces than the old table held: each old row becomes a `spans` row (traceCount,
-- lastTraceAt) and a `failures` row (errorCount, lastFailedTraceAt), at the folds' projection
-- version, with no applied event ids. A source with nothing counted gets no row, as the folds never
-- store an empty state. No event is counted twice:
--   * A queued job is consumed once, by an old pod (into the old table, so in the seed if it ran
--     before this migration) or by a new pod (into this table, on top of the seed); never both,
--     except an old-pod batch that counted and failed before its ack, which is retried on a new
--     pod and counts twice until the replay rebuilds that day.
--   * The deploy replay refolds each day with an event in the window from trace's log and
--     overwrites the row whole, appliedEventIds included, so the seed's counts are replaced, not
--     added to. Days the replay does not reach are older than the counting window and pruned.
--   * ON CONFLICT DO NOTHING keeps a rerun from touching rows the folds have since written.
-- Jobs an old pod runs after this migration land only in the old table; the replay restores them.
--
-- Expand only: a new table, seeded by INSERT ... SELECT, which only reads the old one. Nothing is
-- altered or dropped, so the previous release keeps reading and writing NurturingProjectTraceDay.
-- No foreign key, as for NurturingProjectTraceDay.
--
-- Spec: enterprise/modules/nurturing/specs/project-usage.feature
--
-- IRREVERSIBLE: there is no down migration. It reverses by hand:
--
--   DROP TABLE "NurturingProjectTraceDayCount";

CREATE TABLE IF NOT EXISTS "NurturingProjectTraceDayCount" (
    "projectId" TEXT NOT NULL,
    "day" TEXT NOT NULL,
    "source" TEXT NOT NULL,
    "traceCount" INTEGER NOT NULL DEFAULT 0,
    "errorCount" INTEGER NOT NULL DEFAULT 0,
    "lastTraceAt" TIMESTAMP(3),
    "lastFailedTraceAt" TIMESTAMP(3),
    "appliedEventIds" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "projectionVersion" TEXT NOT NULL,

    CONSTRAINT "NurturingProjectTraceDayCount_pkey" PRIMARY KEY ("projectId", "day", "source")
);

CREATE INDEX IF NOT EXISTS "NurturingProjectTraceDayCount_day_idx" ON "NurturingProjectTraceDayCount"("day");

INSERT INTO "NurturingProjectTraceDayCount"
  ("projectId", "day", "source", "traceCount", "lastTraceAt", "projectionVersion")
SELECT "projectId", "day", 'spans', "traceCount", "lastTraceAt", '2026-11-23'
FROM "NurturingProjectTraceDay"
WHERE "traceCount" > 0
ON CONFLICT DO NOTHING;

INSERT INTO "NurturingProjectTraceDayCount"
  ("projectId", "day", "source", "errorCount", "lastFailedTraceAt", "projectionVersion")
SELECT "projectId", "day", 'failures', "errorCount", "lastFailedTraceAt", '2026-11-23'
FROM "NurturingProjectTraceDay"
WHERE "errorCount" > 0
ON CONFLICT DO NOTHING;

-- 15/20  LangWatch 3.29.0  20261124130000_dashboards_v2_home_product
-- source SHA-256: 707624b33a584507e844c9636e2befa94b51c1d605d75455a056a2df4b7c94fb
-- IRREVERSIBLE: adds one column; migrations never drop one, a drop is an operator step.
-- The product whose sidebar lists a Dashboards board (ADR-002, decision 8). The constant default
-- homes every existing board in LLM Ops, where it lists today, with no table rewrite or backfill.
-- Written by the dashboard module. Spec: modules/dashboard/specs/dashboards-organization-area.feature
ALTER TABLE "DashboardsV2" ADD COLUMN IF NOT EXISTS "homeProduct" TEXT NOT NULL DEFAULT 'llm-ops';

-- 16/20  LangWatch 3.29.0  20261125120000_digest
-- source SHA-256: 81255e59d950aa7e0abff2de6cbbdb6d780eacc1abd8af6dd90d211f86579227
-- The weekly digest's tables (enterprise/modules/digest); all new, so no lock on anything existing.
-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestCohortOrganization" (
    "organizationId" TEXT NOT NULL,
    "enrolledBy" TEXT NOT NULL,
    "enrolledAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DigestCohortOrganization_pkey" PRIMARY KEY ("organizationId")
);

-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestSubscription" (
    "userId" TEXT NOT NULL,
    "unsubscribedAt" TIMESTAMP(3),
    "unsubscribedFromSendId" TEXT,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DigestSubscription_pkey" PRIMARY KEY ("userId")
);

-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestProjectWeek" (
    "id" TEXT NOT NULL,
    "projectId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "isoWeek" TEXT NOT NULL,
    "state" JSONB NOT NULL,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "lastEventId" TEXT NOT NULL,
    "acceptedAt" TIMESTAMP(3) NOT NULL,
    "projectionVersion" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DigestProjectWeek_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestUserWeek" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "isoWeek" TEXT NOT NULL,
    "state" JSONB NOT NULL,
    "occurredAt" TIMESTAMP(3) NOT NULL,
    "lastEventId" TEXT NOT NULL,
    "acceptedAt" TIMESTAMP(3) NOT NULL,
    "projectionVersion" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DigestUserWeek_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestSend" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "isoWeek" TEXT NOT NULL,
    "templateId" TEXT NOT NULL,
    "sentAt" TIMESTAMP(3) NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DigestSend_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE IF NOT EXISTS "DigestSettings" (
    "id" TEXT NOT NULL DEFAULT 'singleton',
    "armed" BOOLEAN NOT NULL DEFAULT false,
    "lastPlannedWeek" TEXT,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DigestSettings_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestProjectWeek_organizationId_isoWeek_idx" ON "DigestProjectWeek"("organizationId", "isoWeek");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestProjectWeek_isoWeek_idx" ON "DigestProjectWeek"("isoWeek");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestUserWeek_organizationId_isoWeek_idx" ON "DigestUserWeek"("organizationId", "isoWeek");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestUserWeek_isoWeek_idx" ON "DigestUserWeek"("isoWeek");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestUserWeek_userId_idx" ON "DigestUserWeek"("userId");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "DigestSend_userId_idx" ON "DigestSend"("userId");

-- 17/20  LangWatch 3.29.0  20261125140000_governance_cloud_agent_discovery
-- source SHA-256: 49a9c3258dd0315051d0f05f7e2b360c583d302cf27172c376b1b2cbd623385e
-- Governance's cloud agent discovery (enterprise/modules/governance/specs/cloud-agent-discovery.feature):
-- each source's presence fact for the agents it listed, and the registry settings. AWS sources
-- sign with the kill switch's GovernanceAwsConnection rows.
-- IRREVERSIBLE: no down step. Every statement adds a new table or index; rolling the release back
-- leaves them in place unused, and dropping one is an operator step, never a migration.
CREATE TABLE IF NOT EXISTS "AgentRegistrySettings" (
    "organizationId" TEXT NOT NULL,
    "dormantAfterDays" INTEGER NOT NULL DEFAULT 30,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "AgentRegistrySettings_pkey" PRIMARY KEY ("organizationId")
);

CREATE TABLE IF NOT EXISTS "DiscoveredAgentListing" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "ingestionSourceId" TEXT NOT NULL,
    "discoveredAgentId" TEXT NOT NULL,
    "lastListedAt" TIMESTAMP(3) NOT NULL,
    "goneAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DiscoveredAgentListing_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "DiscoveredAgentListing_ingestionSourceId_discoveredAgentId_key" ON "DiscoveredAgentListing"("ingestionSourceId", "discoveredAgentId");

CREATE INDEX IF NOT EXISTS "DiscoveredAgentListing_organizationId_discoveredAgentId_idx" ON "DiscoveredAgentListing"("organizationId", "discoveredAgentId");

-- 18/20  LangWatch 3.30.0  20261125140001_model_provider_last_listed_model_ids
-- source SHA-256: 7428a5d51911c50b427ad896047987bd231cdc5e9fa316422ab326d03759252d
-- Model ids a custom provider's /v1/models listing carried on the last save that imported from
-- it. The import on save adds only ids missing from this list, so a model the user removed is not
-- imported again. Nullable with no default: the previous release never reads or writes it.
--
-- Down, to roll back by hand:
--   ALTER TABLE "ModelProvider" DROP COLUMN "lastListedModelIds";
ALTER TABLE "ModelProvider" ADD COLUMN IF NOT EXISTS "lastListedModelIds" JSONB;

-- 19/20  LangWatch 3.31.0  20261125160000_dashboards_v2_my_dashboard_owner
-- source SHA-256: 3342e54139116c3bc49505d1ec64e2bbb8157e00c6998c64e21bf45df0496067
-- The member whose own My dashboard a board is; filled for older rows by a background step.
ALTER TABLE "DashboardsV2" ADD COLUMN IF NOT EXISTS "myDashboardOfUserId" TEXT;

-- 20/20  LangWatch 3.31.0  20261126120000_stored_object_owner_links
-- source SHA-256: e18300a4a8ab4a6b211fdec12b4f339d8601db96d6a054f80bd75eaaeabee718
-- IRREVERSIBLE: creates the "StoredObjectOwner" table.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- Content-addressed reuse and owner-linked retention:
-- modules/stored-object/adrs/002-content-addressed-reuse-and-owner-retention.md
CREATE TABLE IF NOT EXISTS "StoredObjectOwner" (
    "tenantId" TEXT NOT NULL,
    "objectId" TEXT NOT NULL,
    "ownerKind" TEXT NOT NULL,
    "ownerId" TEXT NOT NULL,
    "retainUntil" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "StoredObjectOwner_pkey" PRIMARY KEY ("tenantId", "objectId", "ownerKind", "ownerId")
);

-- CreateIndex
CREATE INDEX IF NOT EXISTS "StoredObjectOwner_retainUntil_idx" ON "StoredObjectOwner"("retainUntil");

-- CreateIndex
CREATE INDEX IF NOT EXISTS "StoredObjectOwner_tenantId_objectId_idx" ON "StoredObjectOwner"("tenantId", "objectId");

-- Backs StoredObjectRecordRepository.findReusable: an available object of one
-- project, purpose and SHA-256. "StoredObject" already exists, so the plain build
-- takes a SHARE lock and blocks writes to it while it runs. An install with real
-- traffic builds it ahead, outside Prisma's transaction, and this statement then
-- finds it built:
-- ops pre-build: CREATE INDEX CONCURRENTLY IF NOT EXISTS "StoredObject_tenantId_purpose_sha256_idx" ON "StoredObject" ("tenantId", "purpose", "sha256");
-- A failed CONCURRENTLY build leaves an invalid index under this name that IF NOT
-- EXISTS then skips. Check
--   SELECT indisvalid FROM pg_index WHERE indexrelid = '"StoredObject_tenantId_purpose_sha256_idx"'::regclass;
-- and DROP INDEX CONCURRENTLY IF EXISTS "StoredObject_tenantId_purpose_sha256_idx" before retrying.
CREATE INDEX IF NOT EXISTS "StoredObject_tenantId_purpose_sha256_idx"
  ON "StoredObject" ("tenantId", "purpose", "sha256");

-- Down (manual rollback; uncomment and run). The indexes hold no row data of
-- their own; outside Prisma's transaction, DROP INDEX CONCURRENTLY does not block:
-- DROP INDEX CONCURRENTLY IF EXISTS "StoredObject_tenantId_purpose_sha256_idx";

-- Refuse invalid or differently defined pre-built indexes before recording success.
INSERT INTO lw331_assertion
SELECT 'Table ' || t AS requirement, EXISTS (
    SELECT 1 FROM pg_class WHERE oid = to_regclass(format('%I.%I', current_schema(), t)) AND relkind = 'r'
) AS ok
FROM (VALUES
    ('AgentStopPlanTarget'),
    ('GovernanceAwsConnection'),
    ('AgentStop'),
    ('AgentStopClaim'),
    ('AgentStopTargetPriorState'),
    ('AgentStopPlan'),
    ('LangyPullRequest'),
    ('RetentionApplyStatus'),
    ('GatewayA2ATarget'),
    ('NurturingOrganizationPlan'),
    ('NurturingVirtualKey'),
    ('NurturingErasedUser'),
    ('NurturingProjectEvaluationDay'),
    ('NurturingProjectTraceDayCount'),
    ('DigestCohortOrganization'),
    ('DigestSubscription'),
    ('DigestProjectWeek'),
    ('DigestUserWeek'),
    ('DigestSend'),
    ('DigestSettings'),
    ('AgentRegistrySettings'),
    ('DiscoveredAgentListing'),
    ('StoredObjectOwner')
) AS expected(t)
UNION ALL
SELECT 'Column ' || t || '.' || c AS requirement, EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = current_schema() AND table_name = t AND column_name = c
) AS ok
FROM (VALUES
    ('Scenario', 'traceQuietPeriodMs'),
    ('Scenario', 'traceWaitTimeoutMs'),
    ('SimulationSuite', 'traceQuietPeriodMs'),
    ('SimulationSuite', 'traceWaitTimeoutMs'),
    ('LangyConversationProjection', 'ciFollowUpsInARow'),
    ('OrganizationInvite', 'billingOnly'),
    ('OrganizationUser', 'billingOnly'),
    ('NurturingOrganization', 'adminAt'),
    ('NurturingOrganizationPlan', 'appliedEventIds'),
    ('NurturingOrganizationPlan', 'winnerEventId'),
    ('DashboardsV2', 'homeProduct'),
    ('ModelProvider', 'lastListedModelIds'),
    ('DashboardsV2', 'myDashboardOfUserId')
) AS expected(t, c)
UNION ALL
SELECT 'Index ' || idx AS requirement, EXISTS (
    SELECT 1 FROM pg_index i
    JOIN pg_class ic ON ic.oid = i.indexrelid
    JOIN pg_am am ON am.oid = ic.relam
    WHERE i.indexrelid = to_regclass(format('%I.%I', current_schema(), idx))
      AND i.indrelid = to_regclass(format('%I.%I', current_schema(), tbl))
      AND i.indisunique = wanted_unique::boolean AND i.indisvalid AND i.indisready
      AND am.amname = 'btree' AND coalesce(pg_get_expr(i.indpred, i.indrelid), '') = predicate
      AND i.indnatts = i.indnkeyatts
      AND (SELECT string_agg(pg_get_indexdef(i.indexrelid, n, true), ',' ORDER BY n)
             FROM generate_series(1, i.indnkeyatts) AS n) = keys
) AS ok
FROM (VALUES
    ('AgentStopPlanTarget_organizationId_agentId_idx', 'AgentStopPlanTarget', 'false', '"organizationId","agentId"', ''),
    ('GovernanceAwsConnection_organizationId_idx', 'GovernanceAwsConnection', 'false', '"organizationId"', ''),
    ('AgentStop_organizationId_agentId_idx', 'AgentStop', 'false', '"organizationId","agentId"', ''),
    ('AgentStop_organizationId_status_idx', 'AgentStop', 'false', '"organizationId",status', ''),
    ('LangyPullRequest_repositoryFullName_prNumber_key', 'LangyPullRequest', 'true', '"repositoryFullName","prNumber"', ''),
    ('LangyPullRequest_userId_openedAt_idx', 'LangyPullRequest', 'false', '"userId","openedAt"', ''),
    ('RetentionApplyStatus_organizationId_scopeType_scopeId_key', 'RetentionApplyStatus', 'true', '"organizationId","scopeType","scopeId"', ''),
    ('GatewayA2ATarget_organizationId_projectId_idx', 'GatewayA2ATarget', 'false', '"organizationId","projectId"', ''),
    ('GatewayA2ATarget_live_name_key', 'GatewayA2ATarget', 'true', '"organizationId",COALESCE("projectId", ''''::text),name', '("archivedAt" IS NULL)'),
    ('NurturingVirtualKey_creatorUserId_idx', 'NurturingVirtualKey', 'false', '"creatorUserId"', ''),
    ('NurturingVirtualKey_principalUserId_idx', 'NurturingVirtualKey', 'false', '"principalUserId"', ''),
    ('NurturingProjectTraceDayCount_day_idx', 'NurturingProjectTraceDayCount', 'false', 'day', ''),
    ('DigestProjectWeek_organizationId_isoWeek_idx', 'DigestProjectWeek', 'false', '"organizationId","isoWeek"', ''),
    ('DigestProjectWeek_isoWeek_idx', 'DigestProjectWeek', 'false', '"isoWeek"', ''),
    ('DigestUserWeek_organizationId_isoWeek_idx', 'DigestUserWeek', 'false', '"organizationId","isoWeek"', ''),
    ('DigestUserWeek_isoWeek_idx', 'DigestUserWeek', 'false', '"isoWeek"', ''),
    ('DigestUserWeek_userId_idx', 'DigestUserWeek', 'false', '"userId"', ''),
    ('DigestSend_userId_idx', 'DigestSend', 'false', '"userId"', ''),
    ('DiscoveredAgentListing_ingestionSourceId_discoveredAgentId_key', 'DiscoveredAgentListing', 'true', '"ingestionSourceId","discoveredAgentId"', ''),
    ('DiscoveredAgentListing_organizationId_discoveredAgentId_idx', 'DiscoveredAgentListing', 'false', '"organizationId","discoveredAgentId"', ''),
    ('StoredObjectOwner_retainUntil_idx', 'StoredObjectOwner', 'false', '"retainUntil"', ''),
    ('StoredObjectOwner_tenantId_objectId_idx', 'StoredObjectOwner', 'false', '"tenantId","objectId"', ''),
    ('StoredObject_tenantId_purpose_sha256_idx', 'StoredObject', 'false', '"tenantId",purpose,sha256', '')
) AS expected(idx, tbl, wanted_unique, keys, predicate)
UNION ALL
SELECT 'Enum ' || t || '.' || label AS requirement, EXISTS (
    SELECT 1 FROM pg_enum WHERE enumtypid = to_regtype(format('%I.%I', current_schema(), t)) AND enumlabel = label
) AS ok
FROM (VALUES
    ('GatewayChangeEventKind', 'A2A_TARGET_CREATED'),
    ('GatewayChangeEventKind', 'A2A_TARGET_UPDATED'),
    ('GatewayChangeEventKind', 'A2A_TARGET_DELETED')
) AS expected(t, label);

INSERT INTO "_prisma_migrations" (id, checksum, migration_name, started_at, finished_at, applied_steps_count)
SELECT gen_random_uuid()::text, checksum, migration_name, transaction_timestamp(), clock_timestamp(), 1
FROM lw331_expected ORDER BY migration_name;
COMMIT;
