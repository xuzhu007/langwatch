-- LangWatch 内网版 3.31.0 (98bc21d4f2) → 3.37.0 (上游 78598168b5)。
-- PostgreSQL 16。停写、备份并将 search_path 的首项设置为业务 schema 后，在同一连接执行全文。
-- psql -X -v ON_ERROR_STOP=1 -f 本文件。执行失败时回滚整个事务，先查明原因再重试。
-- 57 项原始迁移及其 Prisma 登记一次提交。成功后或连接中断且结果未知时，请先执行 verify.sql。
BEGIN;
SELECT set_config('search_path', quote_ident(current_schema()) || ', pg_temp', true);
LOCK TABLE "_prisma_migrations" IN SHARE ROW EXCLUSIVE MODE;

CREATE TEMP TABLE lw337_check (
    requirement text NOT NULL,
    ok boolean NOT NULL CHECK (ok)
) ON COMMIT DROP;
CREATE TEMP TABLE lw337_expected (
    release text NOT NULL,
    migration_name text PRIMARY KEY,
    checksum text NOT NULL
) ON COMMIT DROP;
INSERT INTO lw337_expected VALUES
    ('3.32.0', '20261126180000_dashboard_sidebar_order', '78691bb262fc80ed25280c53909151af95ab1850b508b82970855d3871be9f87'),
    ('3.32.0', '20261126190000_staff_access', 'db6f208de83142b107eba8f81122a77ed5f7a411bb5e95009e2fc9cea6a20fc4'),
    ('3.32.0', '20261126190001_session_impersonation_expiry_index', '9fee7ee42ca7bcaa54aab30f52b9a879a6794c2499d07ad4b085307c2a3eedce'),
    ('3.32.0', '20261126190002_trace_plan_limit_refusal', '8dee11bcf0b3c3a14ceb700280c6cf98ace80a222b36fc8fcc450a0e42b55d9e'),
    ('3.32.0', '20261127000000_organization_pii_redaction_model_acceptance', '248c538a5d10d2fa8d490306ee3062f70b1f22e564a9aaaa5f4d693d529a792e'),
    ('3.32.0', '20261127100000_staff_access_copy_ledger', '6aa064b0284583f3866badc5006cf7fdea76148a50096a9569e353b8e2cf43c0'),
    ('3.32.0', '20261127100001_staff_access_copy_counterpart', 'bdea95d3c2cb2001bfb882e8990e88c354ac669d84e2d2fe53314a4f405f57e3'),
    ('3.32.0', '20261127180000_retention_apply_status_shortened_by_category', 'badf9b765f714c1b54d96f12f37039609298846f1492e5a4db8e6891ab717b83'),
    ('3.32.0', '20261127180500_subscription_one_live_stripe_plan', '7d059b8f72d2f69ba0e14f3417a0f5bb1001f34c42258c833b18b34da324d68c'),
    ('3.32.0', '20261127181000_organization_user_role_version', 'e25cb878726f0bdda73dc62cce0c5e391c8ad61f5f9ded5a547ed164de408371'),
    ('3.32.0', '20261127181001_seat_request_reason', '1b493288670b98485685b2ef103ca88af60d60dc00bde973f3776076d2f07c1b'),
    ('3.32.0', '20261127181002_billing_blocked_seat_change', 'e259523fd4476b428bd940378a6c5dee5020e91292fbb2ca1ca5d5737b71e4d3'),
    ('3.32.0', '20261127181003_organization_user_last_role_change', 'c0241096cfdbdc6ee7181dd1d07d124b0d481041eba51bddb977ac6f15bc48d5'),
    ('3.32.0', '20261128100000_user_suspension_hold', '4cec611874e758b48841f30c74a5ead09ecafc2ccac7acd54f1d2d12ddca284c'),
    ('3.32.0', '20261128100001_account_suspension', 'ca1baf0f752b145e66ede2af8fb3e6b0e415db9a8fa9c41cbfeb752a784c942e'),
    ('3.32.0', '20261128100002_staff_access_request_subject', '0dbda85bbca1fe765fa9df5d29e799530b28faeaa5b4ad869efbc980429d0191'),
    ('3.32.0', '20261201100000_billing_meter_checkpoint_pending_since', 'd12f84cee837d1bc61292fe372fdc354fa40cce8d934d969b773ad8128dcdf08'),
    ('3.32.0', '20261201100001_insight_run_in_flight_projection', 'a7903ed361f3722478c50b498566ba0362f2d7d8e954cbe770f11f22b0ae8596'),
    ('3.32.0', '20261202100000_api_key_lineage', '694a209db695806665f789402f6634db3fa8c40d97c0df97f58999a03048ed2e'),
    ('3.32.0', '20261202100001_virtual_key_lineage', 'aab5139cd4b53946382ee9b28b8c6169b5833ab9755deec9235d3a8a49d5d67c'),
    ('3.32.0', '20261202100002_model_provider_lineage', 'a27f982860a57f2772258a029cf35189252658bae2a2e20a4559b632d6be33dd'),
    ('3.32.0', '20261203100000_banned_email_domain', '85bea639acd137b4103a367da93c16a69c3917f875a6f5e70edfe497371d4a82'),
    ('3.32.0', '20261203100001_staff_access_request_banned_domains', 'eaee1f884c6abe2f4c4536bf1652f43514614a13c88998643d429f7f3652d39c'),
    ('3.32.0', '20261203100002_pii_redaction_daily_outcome', 'acc9cdbe00584113bf78eb05c70889c8f57f8baa58f67280b5583f81d857c911'),
    ('3.32.0', '20261203140000_staff_access_request_lease_minutes', '2a14b15f837026e1f2f09d5f18423e1802c6fdf829b92f9644039ca11de0a8a4'),
    ('3.32.0', '20261204120000_project_legacy_api_key_hash', 'ce143d40598ec3eb0d58d19f81b0c9419f985cf086681b796a7d5c1473229797'),
    ('3.32.0', '20261204180000_staff_access_request_feature_flag_rule', 'e35e7b2163d925bba851edf272cee8375adadf28720ee58c9361aa472480bd8c'),
    ('3.32.0', '20261204180001_trace_erasure_request', 'f1bd8cdefdb2d17de41aa6005d946d0f40c0f8d6bbbcfe13c547d9dd04a4d692'),
    ('3.32.0', '20261204180002_gateway_realtime_session_erasure_pending', '5dded45a4bfb40dafa0f299f1e7cbeca5207c817c0698876a9f676505089e5c8'),
    ('3.32.0', '20261204190000_plus_address_domain', 'ff977b969894ed30f150282146f55b2226bb49ff4ddf93ee9f72e2aecf602430'),
    ('3.32.0', '20261204190001_staff_access_request_plus_address_domains', '933182a1ff02bf24817e0ef48c89adbbcdb394c093a604f55d192ad5360e1d8d'),
    ('3.32.0', '20261205160000_user_inbox_lookup_indexes', 'b87d1290f578cd80487860e3ae2d67b7bdf457c3f8968bf30748907307934163'),
    ('3.32.0', '20261205170000_user_created_by', 'ca80f4cf1e988f5661b2c52bdf4f685ec51c08c6ad4ab4657ad9c2b2fdecff92'),
    ('3.32.0', '20261205170001_sign_up_attempt', '1ff5e0146f2daca53a2d7f1d6cb7d7f43e1d9530da99cb1ff68a061d4f84d215'),
    ('3.32.0', '20261205170002_sign_up_review', '1695f41635aabcdb1716a33a5360ad42770c613f454d700b9702be2b92432f53'),
    ('3.32.0', '20261205170003_sign_up_attempt_company_name', 'dfc56179d902a6e67db353225cc4928c1193ee55652cdd8da49f6c04977a6b1e'),
    ('3.32.0', '20261205170004_sign_up_attempt_company_series_key', '73b3531c9176dbed83d5fda750968a7c751efb0efa87db6b43f50bc8d2684fef'),
    ('3.32.0', '20261205170005_sign_up_attempt_company_folded_name', 'ebed2a7187515f14af8db549fe00aebc9db0fa440278c73d447baf5b37161563'),
    ('3.32.0', '20261205170006_sign_up_attempt_runner_decision', 'd053c657c44667422ee44b067172fdf884b67601556597c4f207863c671c3ed9'),
    ('3.32.0', '20261206120000_bug_report_screening', '0613edd5383557546ab3924d7f934f332eb7d74ba16a8bd2b60b399c7ef03241'),
    ('3.33.0', '20261207120000_virtual_key_provider_credential', '337137608edf262e5b5fafad7f07d018cbe2f4b63cabbee1c6882f7b6fbb0536'),
    ('3.34.0', '20261207120001_virtual_key_purpose_langwatch_models', 'fdaa4a0cac701f72d8cebe1fa7af8e9ea4c5cbfad4e0552df85989034725c005'),
    ('3.36.0', '20261209120000_pii_redaction_daily_usage', 'fad3ce78631d5d0a77172e02572406addf5ca749f8006ccf475f531e0f620d49'),
    ('3.36.0', '20261209130000_dashboards_v2_data_from', 'edfda77936bc52a5da7e7b8aabdde23e5ebdde22235e1da54f3166721ab79d31'),
    ('3.36.0', '20261209130001_dashboard_sidebar_placement', 'ad71e077717374edc2c7e61f1f43034e64b4c56905124c34f7914c6fcf3ca8fb'),
    ('3.36.0', '20261209130002_private_model_endpoints', '87b6e510c55a29cfa51795dca7300e8cdb5105e525b22f036a4271c60a19ad33'),
    ('3.36.0', '20261209130002_sign_up_card', 'fa75819fb5525409a6f79f6fb2e168cda5e16d8a9de3d58e93bcb74b3029e477'),
    ('3.36.0', '20261209130003_simulation_suite_max_parallel', '2547dbe3dfe0ea50fed2956bdffce6c0daf9405aebcc1ddd36c5f26f457ba533'),
    ('3.36.0', '20261211143017_langy_conversation_scope_visibility', '4c2c6de4551f5b202e6a8682031044618b039925c5c1b018bb0f1ec551830022'),
    ('3.36.0', '20261212100000_evaluator_engine', 'bff81bf103a3bfe066335bb3e3f45ef025802b8630c126e8a5b1714c90c0a501'),
    ('3.36.0', '20261212110000_monitor_online_evaluation_query', '4580d02bd295e9baed4ecf26e62c6ef2beaf748b4876a498e76aa0868dfa47c0'),
    ('3.36.0', '20261213120000_monitor_capped_until', '2a95a5800ee357303bd8793892203c1233e9acec5040a35a6193a0f24254a406'),
    ('3.36.0', '20261213150000_cost_type_evaluation_test', 'e3fd1d5cdd0aeec002161996eeeee3b44a3910636e4a7b1897a757d4a346331a'),
    ('3.36.0', '20261213150001_experiment_result_feedback', 'ab49f4bff8dafc5734f702d63d5150aeb3cd31ced68b848736a36695968f7c71'),
    ('3.36.0', '20261215120000_organization_directory_seat', '8a3b4745d6676b02926a3ac8f0da961ceda4b4e683c79921d76fe20e060a988d'),
    ('3.36.0', '20261215130000_scim_token_minted_by_api_key', 'fff7ea5cf4cf6010235ebf462596a0ed86f9dd657ffe8e253d5b05764471e299'),
    ('3.36.0', '20261216090000_access_notice_recipients', '2c4a283070b3f244c4e75c9250bb756d2f565a66a4b5b9eea24ab305a1961600');

INSERT INTO lw337_check VALUES
    ('3.31.0 baseline: all 473 migrations finished once',
     (SELECT count(*) = 473 AND count(DISTINCT migration_name) = 473
        FROM "_prisma_migrations" WHERE rolled_back_at IS NULL AND finished_at IS NOT NULL)),
    ('Both 3.31.0 migration checksums match',
     (SELECT count(*) = 2 FROM "_prisma_migrations"
        WHERE rolled_back_at IS NULL AND finished_at IS NOT NULL AND (migration_name, checksum) IN (
    ('20261126120000_stored_object_owner_links', 'e18300a4a8ab4a6b211fdec12b4f339d8601db96d6a054f80bd75eaaeabee718'),
    ('20261125160000_dashboards_v2_my_dashboard_owner', '3342e54139116c3bc49505d1ec64e2bbb8157e00c6998c64e21bf45df0496067')))),
    ('No active unfinished or newer migration',
     NOT EXISTS (SELECT 1 FROM "_prisma_migrations" WHERE rolled_back_at IS NULL
                 AND (finished_at IS NULL OR migration_name > '20261126120000_stored_object_owner_links')));

-- 先核对外部预建对象，避免 IF NOT EXISTS 跳过同名但结构不同的表或订阅索引。
INSERT INTO lw337_check
SELECT 'New table must be absent: ' || t, to_regclass(format('%I.%I', current_schema(), t)) IS NULL
FROM (VALUES
    ('AccountSuspension'),
    ('BannedEmailDomain'),
    ('BlockedSeatChange'),
    ('DashboardSidebarOrder'),
    ('DashboardSidebarPlacement'),
    ('ExperimentResultFeedback'),
    ('InsightRunInFlightProjection'),
    ('PiiRedactionDailyOutcome'),
    ('PiiRedactionDailyUsage'),
    ('PlusAddressDomain'),
    ('PrivateModelEndpoint'),
    ('PrivateModelEndpointBinding'),
    ('SignUpAttempt'),
    ('SignUpCard'),
    ('SignUpReview'),
    ('StaffAccessChallenge'),
    ('StaffAccessCopyLedger'),
    ('StaffAccessEvent'),
    ('StaffAccessRequest'),
    ('StaffAccessRequester'),
    ('TraceErasureRequest'),
    ('TracePlanLimitRefusal')
) AS expected(t);
INSERT INTO lw337_check
SELECT 'Prebuilt subscription index uses the standard predicate',
       split_part(pg_get_indexdef(indexrelid), ' USING ', 2) = 'btree ("organizationId") WHERE ((status = ''ACTIVE''::"SubscriptionStatus") AND ("stripeSubscriptionId" IS NOT NULL) AND (plan <> ALL (ARRAY[''LAUNCH''::"PlanTypes", ''ACCELERATE''::"PlanTypes", ''LAUNCH_ANNUAL''::"PlanTypes", ''ACCELERATE_ANNUAL''::"PlanTypes", ''PRO''::"PlanTypes", ''GROWTH''::"PlanTypes"])))'
FROM pg_index WHERE indexrelid = to_regclass(format('%I.%I', current_schema(), 'Subscription_one_live_stripe_plan_key'));

-- 01/57 · 3.32.0 · 20261126180000_dashboard_sidebar_order
-- IRREVERSIBLE: creates the "DashboardSidebarOrder" table, holding members' saved sidebar orders.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- Each member's own order of a product sidebar's Dashboards section, per organization.
CREATE TABLE IF NOT EXISTS "DashboardSidebarOrder" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "homeProduct" TEXT NOT NULL,
    "dashboardIds" TEXT[],
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DashboardSidebarOrder_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "DashboardSidebarOrder_userId_organizationId_homeProduct_key" ON "DashboardSidebarOrder"("userId", "organizationId", "homeProduct");

-- 02/57 · 3.32.0 · 20261126190000_staff_access
-- IRREVERSIBLE: creates new tables; migrations never drop one, a drop is an operator step.
-- Ops agent access (ADR-202), owned by the staff-access module: enrolled agents, their passkey
-- challenges, approval requests with the one-hour sessions they become, and the call trail.
CREATE TABLE IF NOT EXISTS "StaffAccessRequester" (
    "id" TEXT NOT NULL,
    "ownerUserId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "lookupId" TEXT NOT NULL,
    "hashedSecret" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "revokedAt" TIMESTAMP(3),
    "lastUsedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "StaffAccessRequester_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "StaffAccessChallenge" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "purpose" TEXT NOT NULL,
    "challenge" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "usedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "StaffAccessChallenge_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "StaffAccessRequest" (
    "id" TEXT NOT NULL,
    "requesterId" TEXT NOT NULL,
    "ownerUserId" TEXT NOT NULL,
    "scopes" TEXT[],
    "functions" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "organizationId" TEXT,
    "organizationName" TEXT,
    "reason" TEXT NOT NULL,
    "codeChallenge" TEXT NOT NULL,
    "machine" TEXT NOT NULL,
    "requestIp" TEXT,
    "status" TEXT NOT NULL,
    "expiresAt" TIMESTAMP(3) NOT NULL,
    "approvedAt" TIMESTAMP(3),
    "spendApproved" BOOLEAN NOT NULL DEFAULT false,
    "approvalCredentialId" TEXT,
    "approvalSignature" TEXT,
    "signedHash" TEXT,
    "redeemedAt" TIMESTAMP(3),
    "pinnedIp" TEXT,
    "apiKeyId" TEXT,
    "hashedOpsToken" TEXT,
    "opsTokenLookupId" TEXT,
    "accessExpiresAt" TIMESTAMP(3),
    "revokedAt" TIMESTAMP(3),
    "revokedByUserId" TEXT,
    "revokeCause" TEXT,
    "endAuditedAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "StaffAccessRequest_pkey" PRIMARY KEY ("id")
);

CREATE TABLE IF NOT EXISTS "StaffAccessEvent" (
    "id" TEXT NOT NULL,
    "requestId" TEXT NOT NULL,
    "at" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "method" TEXT NOT NULL,
    "path" TEXT NOT NULL,
    "operation" TEXT NOT NULL,
    "functionName" TEXT,
    "functionInput" TEXT,
    "rowCount" INTEGER,
    "permissions" TEXT[],
    "organizationId" TEXT,
    "projectId" TEXT,
    "status" INTEGER,
    "errorCode" TEXT,
    "durationMs" INTEGER,
    "ipAddress" TEXT,
    "userAgent" TEXT,
    CONSTRAINT "StaffAccessEvent_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "StaffAccessRequester_lookupId_key" ON "StaffAccessRequester"("lookupId");
CREATE INDEX IF NOT EXISTS "StaffAccessRequester_ownerUserId_idx" ON "StaffAccessRequester"("ownerUserId");
CREATE INDEX IF NOT EXISTS "StaffAccessChallenge_userId_purpose_idx" ON "StaffAccessChallenge"("userId", "purpose");
CREATE UNIQUE INDEX IF NOT EXISTS "StaffAccessRequest_apiKeyId_key" ON "StaffAccessRequest"("apiKeyId");
CREATE UNIQUE INDEX IF NOT EXISTS "StaffAccessRequest_opsTokenLookupId_key" ON "StaffAccessRequest"("opsTokenLookupId");
CREATE INDEX IF NOT EXISTS "StaffAccessRequest_requesterId_createdAt_idx" ON "StaffAccessRequest"("requesterId", "createdAt");
CREATE INDEX IF NOT EXISTS "StaffAccessRequest_status_accessExpiresAt_idx" ON "StaffAccessRequest"("status", "accessExpiresAt");
CREATE INDEX IF NOT EXISTS "StaffAccessRequest_createdAt_idx" ON "StaffAccessRequest"("createdAt");
CREATE INDEX IF NOT EXISTS "StaffAccessEvent_requestId_at_idx" ON "StaffAccessEvent"("requestId", "at");

-- 03/57 · 3.32.0 · 20261126190001_session_impersonation_expiry_index
-- The impersonation expiry sweep reads lapsed windows by "impersonationExpiresAt"; only the
-- few sessions under an impersonation carry one, so the index holds only those rows.
--
-- ops pre-build: LangWatch Cloud's operator builds it ahead of the release, outside Prisma's
-- transaction, where CONCURRENTLY can run, before this deploys:
--   CREATE INDEX CONCURRENTLY IF NOT EXISTS "Session_impersonationExpiresAt_idx"
--     ON "Session" ("impersonationExpiresAt") WHERE "impersonationExpiresAt" IS NOT NULL;
-- and this statement then becomes a no-op. A self-hosted deployment with real traffic does the
-- same. A failed concurrent build leaves an invalid index under this name that IF NOT EXISTS
-- skips: check it with
--   SELECT indisvalid FROM pg_index WHERE indexrelid =
--     '"Session_impersonationExpiresAt_idx"'::regclass;
-- and DROP INDEX CONCURRENTLY before retrying.
--
-- LOCKING NOTE: left alone, the plain build takes a SHARE lock on "Session" while it scans the
-- table; reads keep working and session writes (sign-ins, sign-outs, refreshes) wait for it.
CREATE INDEX IF NOT EXISTS "Session_impersonationExpiresAt_idx"
  ON "Session" ("impersonationExpiresAt")
  WHERE "impersonationExpiresAt" IS NOT NULL;

-- Down (manual rollback; Prisma runs no down step, so uncomment and run outside a transaction):
-- DROP INDEX CONCURRENTLY IF EXISTS "Session_impersonationExpiresAt_idx";

-- 04/57 · 3.32.0 · 20261126190002_trace_plan_limit_refusal
-- CreateTable
CREATE TABLE IF NOT EXISTS "TracePlanLimitRefusal" (
    "projectId" TEXT NOT NULL,
    "day" DATE NOT NULL,
    "refusals" INTEGER NOT NULL DEFAULT 0,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "TracePlanLimitRefusal_pkey" PRIMARY KEY ("projectId","day")
);

-- 05/57 · 3.32.0 · 20261127000000_organization_pii_redaction_model_acceptance
-- An organization admin's acceptance of the PII Redaction Model's price: when, and who. Null
-- until then, and nothing fills it: Strict stays on the rule-based detector, unbilled (ADR-201).
-- IRREVERSIBLE: no down step. It adds two nullable columns; rolling the release back leaves them,
-- and every acceptance recorded in them, in place and unread. A migration never drops a column;
-- a drop is an operator step.
ALTER TABLE "Organization"
  ADD COLUMN IF NOT EXISTS "piiRedactionModelAcceptedAt" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "piiRedactionModelAcceptedByUserId" TEXT;

-- 06/57 · 3.32.0 · 20261127100000_staff_access_copy_ledger
-- IRREVERSIBLE: creates "StaffAccessCopyLedger". A rollback leaves it in place: it is the ledger
-- that keeps a rerun from making a second target, so removing it would let reruns duplicate
-- copies. Dropping it is an operator step confirmed in Ops.
-- The organization copy ledger (staff-access module ADR-002). A row is reserved before its
-- target is made, so the target columns stay null until the copy names them.
CREATE TABLE IF NOT EXISTS "StaffAccessCopyLedger" (
    "id" TEXT NOT NULL,
    "requestId" TEXT NOT NULL,
    "sourceOrganizationId" TEXT NOT NULL,
    "targetOrganizationId" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "sourceId" TEXT NOT NULL,
    "targetId" TEXT,
    "sourceProjectId" TEXT NOT NULL,
    "targetProjectId" TEXT,
    "incomplete" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "StaffAccessCopyLedger_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "StaffAccessCopyLedger_targetOrganizationId_kind_sourceId_key" ON "StaffAccessCopyLedger"("targetOrganizationId", "kind", "sourceId");
CREATE INDEX IF NOT EXISTS "StaffAccessCopyLedger_pair_idx" ON "StaffAccessCopyLedger"("sourceOrganizationId", "targetOrganizationId");

-- 07/57 · 3.32.0 · 20261127100001_staff_access_copy_counterpart
-- A copy side's other organization and a copy target's grant, signed with the approval
-- (staff-access module ADR-002).
ALTER TABLE "StaffAccessRequest" ADD COLUMN IF NOT EXISTS "counterpartOrganizationId" TEXT,
ADD COLUMN IF NOT EXISTS "counterpartOrganizationName" TEXT,
ADD COLUMN IF NOT EXISTS "copyGrant" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];

-- 08/57 · 3.32.0 · 20261127180000_retention_apply_status_shortened_by_category
-- IRREVERSIBLE: adds the nullable "shortenedAtByCategory" column to "RetentionApplyStatus".
-- A rollback leaves it in place: the previous release never reads or writes it, and dropping it is
-- an operator step confirmed in Ops.
-- Per retention category, the latest change at the scope that kept fewer days, so the drift
-- check defers only the category an admin shortened without applying
-- (modules/data-retention/specs/retention-drift-check.feature). Rows folded before it read as
-- having no deferred shortening.
ALTER TABLE "RetentionApplyStatus" ADD COLUMN IF NOT EXISTS "shortenedAtByCategory" JSONB;

-- 09/57 · 3.32.0 · 20261127180500_subscription_one_live_stripe_plan
-- One live Stripe-backed plan per organization: two checkouts paid at once, or a reactivation
-- beside a live plan, cannot both land. Tiered plans are left out: a paid seat checkout is
-- activated before it retires the tiered plan it replaces. An organization that already holds
-- several keeps its newest inside the index; the older ones are named in the predicate so the
-- build never fails, and the billing duplicate-subscriptions report lists them for ops. They are
-- never cancelled here: each is a customer's Stripe subscription, which support resolves. Until
-- then billing's own live-plan check still refuses a new plan beside one, and once resolved ops
-- rebuild the index with the plain predicate below.
--
-- ops pre-build: run the query below; with no rows, build
--   CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS "Subscription_one_live_stripe_plan_key" ON "Subscription" ("organizationId") WHERE "status" = 'ACTIVE' AND "stripeSubscriptionId" IS NOT NULL AND "plan" NOT IN ('LAUNCH', 'ACCELERATE', 'LAUNCH_ANNUAL', 'ACCELERATE_ANNUAL', 'PRO', 'GROWTH');
-- and with rows, append AND "id" NOT IN (<those ids>) to that predicate:
--   SELECT "id" FROM (SELECT "id", row_number() OVER (PARTITION BY "organizationId" ORDER BY "createdAt" DESC, "id" DESC) AS "rank" FROM "Subscription" WHERE "status" = 'ACTIVE' AND "stripeSubscriptionId" IS NOT NULL AND "plan" NOT IN ('LAUNCH', 'ACCELERATE', 'LAUNCH_ANNUAL', 'ACCELERATE_ANNUAL', 'PRO', 'GROWTH')) AS "ranked" WHERE "rank" > 1;
-- A failed concurrent build leaves an invalid index under this name that IF NOT EXISTS skips:
-- check pg_index.indisvalid and DROP INDEX CONCURRENTLY before retrying.
DO $$
DECLARE
  older_duplicates TEXT;
BEGIN
  SELECT string_agg(quote_literal("id"), ', ' ORDER BY "id")
    INTO older_duplicates
    FROM (
      SELECT "id",
             row_number() OVER (
               PARTITION BY "organizationId" ORDER BY "createdAt" DESC, "id" DESC
             ) AS "rank"
        FROM "Subscription"
       WHERE "status" = 'ACTIVE'
         AND "stripeSubscriptionId" IS NOT NULL
         AND "plan" NOT IN ('LAUNCH', 'ACCELERATE', 'LAUNCH_ANNUAL', 'ACCELERATE_ANNUAL', 'PRO', 'GROWTH')
    ) AS "ranked"
   WHERE "rank" > 1;

  IF older_duplicates IS NOT NULL THEN
    RAISE WARNING 'Subscription_one_live_stripe_plan_key leaves out older duplicate live plans for support to resolve: %', older_duplicates;
  END IF;

  EXECUTE format(
    'CREATE UNIQUE INDEX IF NOT EXISTS %I ON "Subscription" ("organizationId") '
      || 'WHERE "status" = %L AND "stripeSubscriptionId" IS NOT NULL '
      || 'AND "plan" NOT IN (''LAUNCH'', ''ACCELERATE'', ''LAUNCH_ANNUAL'', ''ACCELERATE_ANNUAL'', ''PRO'', ''GROWTH'')%s',
    'Subscription_one_live_stripe_plan_key',
    'ACTIVE',
    CASE
      WHEN older_duplicates IS NULL THEN ''
      ELSE format(' AND "id" NOT IN (%s)', older_duplicates)
    END
  );
END $$;

-- 10/57 · 3.32.0 · 20261127181000_organization_user_role_version
-- A role change waiting on a seat payment applies only while the member's role version holds.
ALTER TABLE "OrganizationUser" ADD COLUMN IF NOT EXISTS "roleVersion" INTEGER NOT NULL DEFAULT 0;

-- 11/57 · 3.32.0 · 20261127181001_seat_request_reason
-- IRREVERSIBLE: adds the nullable SeatRequest."reason" column.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- What a Lite Member who pressed Request access was trying to do (modules/organization/specs/seat-requests.feature).
-- A nullable column with no default is a catalogue-only change: no rewrite, no long lock.
ALTER TABLE "SeatRequest" ADD COLUMN IF NOT EXISTS "reason" TEXT;

-- 12/57 · 3.32.0 · 20261127181002_billing_blocked_seat_change
-- IRREVERSIBLE: this migration only creates the BlockedSeatChange table.
-- Dropping a table is an operator step confirmed in Ops, never a migration.
CREATE TABLE IF NOT EXISTS "BlockedSeatChange" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "attempt" JSONB NOT NULL,
    "seats" INTEGER NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "notifiedAt" TIMESTAMP(3),

    CONSTRAINT "BlockedSeatChange_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "BlockedSeatChange_organizationId_idx" ON "BlockedSeatChange"("organizationId");

-- 13/57 · 3.32.0 · 20261127181003_organization_user_last_role_change
-- The paid role change the newest role write applied, so a retry recognises its own write.
ALTER TABLE "OrganizationUser" ADD COLUMN IF NOT EXISTS "lastRoleChangeId" TEXT;

-- 14/57 · 3.32.0 · 20261128100000_user_suspension_hold
-- The hold an account suspension keeps on the account (ADR-209): while it is set, nothing but
-- lifting the suspension reactivates the account.
-- The hold names the suspension that set it, so only that suspension releases it.
ALTER TABLE "User"
  ADD COLUMN IF NOT EXISTS "suspensionHeldAt" TIMESTAMP(3),
  ADD COLUMN IF NOT EXISTS "suspensionHeldBy" TEXT;

-- 15/57 · 3.32.0 · 20261128100001_account_suspension
-- IRREVERSIBLE: creates "AccountSuspension". A rollback leaves it in place: it records what each
-- suspension changed, which a lift needs to give back exactly that. Dropping it is an operator
-- step confirmed in Ops. Account-suspension module, ADR-209.
CREATE TABLE IF NOT EXISTS "AccountSuspension" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "status" TEXT NOT NULL,
    "reason" TEXT NOT NULL,
    "actor" JSONB NOT NULL,
    "failedSteps" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "retries" INTEGER NOT NULL DEFAULT 0,
    "lastRunAt" TIMESTAMP(3),
    "counts" JSONB NOT NULL,
    "needsHuman" JSONB NOT NULL DEFAULT '[]',
    "wasDeactivated" BOOLEAN NOT NULL DEFAULT false,
    "disabledOrganizationIds" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "stoppedProjectIds" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "suspendedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    "liftedAt" TIMESTAMP(3),
    "liftedByUserId" TEXT,
    "liftReason" TEXT,
    "liftAttemptId" TEXT,
    CONSTRAINT "AccountSuspension_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "AccountSuspension_userId_idx" ON "AccountSuspension"("userId");
CREATE INDEX IF NOT EXISTS "AccountSuspension_suspendedAt_idx" ON "AccountSuspension"("suspendedAt");
CREATE INDEX IF NOT EXISTS "AccountSuspension_status_idx" ON "AccountSuspension"("status");
-- At most one suspension per person that is not lifted: a new one waits for a lift to finish.
CREATE UNIQUE INDEX IF NOT EXISTS "AccountSuspension_unlifted_userId_key" ON "AccountSuspension"("userId") WHERE "status" <> 'lifted';

-- 16/57 · 3.32.0 · 20261128100002_staff_access_request_subject
-- The people an `account:suspend` request names, signed with the approval (ADR-209).
ALTER TABLE "StaffAccessRequest" ADD COLUMN IF NOT EXISTS "subjectUserIds" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];

-- 17/57 · 3.32.0 · 20261201100000_billing_meter_checkpoint_pending_since
-- When a meter checkpoint's in-flight total was written (ADR-201).
ALTER TABLE "BillingMeterCheckpoint" ADD COLUMN IF NOT EXISTS "pendingSince" TIMESTAMP(3);

-- 18/57 · 3.32.0 · 20261201100001_insight_run_in_flight_projection
-- A daily insights schedule's last run that started (modules/insight, ADR-004): its run id, its
-- Langy conversation and when it started, beside the last run that settled and how it ended, and
-- the newest run's id, and its and the last settled run's slot and start, which order runs so an
-- older run's late start or outcome leaves it. The last settled run's turn start, and the run a
-- newer start took the place of with its turn start, keep a run's own start once overtaken.
-- Run now reads it as the run in flight until that run settles, and as the last run once it has.
-- A read model folded from the `insight_daily_schedule` aggregate's run events, one row per
-- schedule. Until a schedule's row here took an outcome, its last run is read from its run row.
-- A new table, so no release still serving reads or writes it; it starts empty, which reads as
-- no run in flight, and is not replayed: Run now is new, so no earlier run is in flight.
-- Re-runnable on purpose: the statement is a no-op on a database that already applied it.
CREATE TABLE IF NOT EXISTS "InsightRunInFlightProjection" (
  "id" TEXT NOT NULL,
  "projectId" TEXT NOT NULL,
  "runId" TEXT,
  "conversationId" TEXT,
  "startedAt" DOUBLE PRECISION,
  "lastSettledRunId" TEXT,
  "lastRunAt" DOUBLE PRECISION,
  "lastRunOutcome" TEXT,
  "lastRunReason" TEXT,
  "lastRunFiled" INTEGER,
  "lastRunRenewed" INTEGER,
  "lastRunConversationId" TEXT,
  "newestRunId" TEXT,
  "newestRunSlot" DOUBLE PRECISION,
  "newestRunSince" DOUBLE PRECISION,
  "lastSettledRunSlot" DOUBLE PRECISION,
  "lastSettledRunSince" DOUBLE PRECISION,
  "lastSettledRunStartedAt" DOUBLE PRECISION,
  "overtakenRunId" TEXT,
  "overtakenRunStartedAt" DOUBLE PRECISION,
  "createdAt" DOUBLE PRECISION NOT NULL,
  "updatedAt" DOUBLE PRECISION NOT NULL,
  "occurredAt" DOUBLE PRECISION NOT NULL,
  "acceptedAt" DOUBLE PRECISION NOT NULL,
  "lastEventId" TEXT NOT NULL,
  "projectionVersion" TEXT NOT NULL,
  CONSTRAINT "InsightRunInFlightProjection_pkey" PRIMARY KEY ("id")
);

-- IRREVERSIBLE: Prisma migration files carry no executable down step by convention. A rollback
-- leaves the table, which the previous release ignores; a drop is an operator step.

-- 19/57 · 3.32.0 · 20261202100000_api_key_lineage
-- The person and the API key a key descends from, written once at creation (ADR-210).
-- Nullable and unindexed: older releases never name them, and no request reads by them.
ALTER TABLE "ApiKey" ADD COLUMN IF NOT EXISTS "lineageUserId" TEXT, ADD COLUMN IF NOT EXISTS "lineageApiKeyId" TEXT;

-- 20/57 · 3.32.0 · 20261202100001_virtual_key_lineage
-- The person and the API key a virtual key descends from, written once at creation (ADR-210).
-- Nullable and unindexed: older releases never name them, and resolve-key reads the row by hash.
ALTER TABLE "VirtualKey" ADD COLUMN IF NOT EXISTS "lineageUserId" TEXT, ADD COLUMN IF NOT EXISTS "lineageApiKeyId" TEXT;

-- 21/57 · 3.32.0 · 20261202100002_model_provider_lineage
-- The person and the API key a model provider was created through, written once (ADR-210).
-- Nullable and unindexed: older releases never name them.
ALTER TABLE "ModelProvider" ADD COLUMN IF NOT EXISTS "lineageUserId" TEXT, ADD COLUMN IF NOT EXISTS "lineageApiKeyId" TEXT;

-- 22/57 · 3.32.0 · 20261203100000_banned_email_domain
-- IRREVERSIBLE: creates "BannedEmailDomain". A rollback leaves it in place: the previous release
-- never reads it, and it holds the bans operators made. Dropping it is an operator step confirmed
-- in Ops. Organization module, ADR-218.
CREATE TABLE IF NOT EXISTS "BannedEmailDomain" (
    "id" TEXT NOT NULL,
    "domain" TEXT NOT NULL,
    "reason" TEXT,
    "bannedById" TEXT NOT NULL,
    "via" TEXT NOT NULL DEFAULT 'ops',
    "staffAccessRequestId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "BannedEmailDomain_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "BannedEmailDomain_domain_key" ON "BannedEmailDomain"("domain");
CREATE INDEX IF NOT EXISTS "BannedEmailDomain_createdAt_idx" ON "BannedEmailDomain"("createdAt");

-- 23/57 · 3.32.0 · 20261203100001_staff_access_request_banned_domains
-- The domains a `signup:ban-domain` request names, signed with the approval (ADR-218).
ALTER TABLE "StaffAccessRequest" ADD COLUMN IF NOT EXISTS "bannedDomains" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];

-- 24/57 · 3.32.0 · 20261203100002_pii_redaction_daily_outcome
-- IRREVERSIBLE: creates "PiiRedactionDailyOutcome". A rollback leaves it in place: the previous
-- release never reads it. Dropping it is an operator step confirmed in Ops. Data-privacy module.
CREATE TABLE IF NOT EXISTS "PiiRedactionDailyOutcome" (
    "day" DATE NOT NULL,
    "organizationId" TEXT NOT NULL,
    "outcome" TEXT NOT NULL,
    "batches" INTEGER NOT NULL DEFAULT 0,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "PiiRedactionDailyOutcome_pkey" PRIMARY KEY ("day","organizationId","outcome")
);

-- 25/57 · 3.32.0 · 20261203140000_staff_access_request_lease_minutes
-- How long an `ops:lease` lasts from its redeem, signed with the approval (ADR-219).
ALTER TABLE "StaffAccessRequest" ADD COLUMN IF NOT EXISTS "leaseMinutes" INTEGER;

-- 26/57 · 3.32.0 · 20261204120000_project_legacy_api_key_hash
-- IRREVERSIBLE: adds a nullable column and its index; migrations never drop one, a drop is an operator step.
-- The SHA-256 digest of a live legacy project key, the column the door looks the key up by.
-- The background step project:hash-legacy-api-keys fills existing rows.
-- Spec: modules/project/specs/legacy-key-hash-lookup.feature
ALTER TABLE "Project" ADD COLUMN IF NOT EXISTS "apiKeyHash" TEXT;

-- ops pre-build: ALTER TABLE "Project" ADD COLUMN IF NOT EXISTS "apiKeyHash" TEXT;
-- then: CREATE INDEX CONCURRENTLY IF NOT EXISTS "Project_apiKeyHash_idx" ON "Project" ("apiKeyHash");
-- A failed CONCURRENTLY build leaves an invalid index: check pg_index.indisvalid and DROP INDEX CONCURRENTLY before retrying.
CREATE INDEX IF NOT EXISTS "Project_apiKeyHash_idx" ON "Project"("apiKeyHash");

-- 27/57 · 3.32.0 · 20261204180000_staff_access_request_feature_flag_rule
-- The flag a `platform:feature-flag-rule` request sets, its value and the organizations it names,
-- signed with the approval (ADR-222).
ALTER TABLE "StaffAccessRequest"
  ADD COLUMN IF NOT EXISTS "featureFlagKey" TEXT,
  ADD COLUMN IF NOT EXISTS "featureFlagEnabled" BOOLEAN,
  ADD COLUMN IF NOT EXISTS "featureFlagOrganizationIds" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[];

-- 28/57 · 3.32.0 · 20261204180001_trace_erasure_request
-- IRREVERSIBLE: creates "TraceErasureRequest". A rollback leaves it in place: it is the record an
-- auditor reads of each GDPR erasure request. Dropping it is an operator step confirmed in Ops.
-- Trace module, ADR-217.
CREATE TABLE IF NOT EXISTS "TraceErasureRequest" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "requestedByUserId" TEXT NOT NULL,
    "reference" TEXT,
    "subjectKind" TEXT NOT NULL,
    "subjectUserId" TEXT,
    "source" TEXT NOT NULL,
    "projectIds" TEXT[],
    "traceCount" INTEGER NOT NULL,
    "erasedTraceCount" INTEGER NOT NULL DEFAULT 0,
    "status" TEXT NOT NULL,
    "progress" JSONB NOT NULL,
    "timeline" JSONB NOT NULL,
    "requestedAt" TIMESTAMP(3) NOT NULL,
    "erasingStartedAt" TIMESTAMP(3),
    "finishedAt" TIMESTAMP(3),
    "lastAppliedEventId" TEXT NOT NULL,
    "lastAcceptedAt" BIGINT NOT NULL,
    "lastOccurredAt" BIGINT NOT NULL,
    "projectionVersion" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "TraceErasureRequest_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "TraceErasureRequest_organizationId_requestedAt_idx" ON "TraceErasureRequest"("organizationId", "requestedAt");

-- 29/57 · 3.32.0 · 20261204180002_gateway_realtime_session_erasure_pending
-- Tombstones of realtime sessions whose trace was erased, owned by gateway (ADR-217 §10).
--
-- GatewayRealtimeSession gains erasurePending: the row keeps only what report matching and
-- billing need, and a worker sweep deletes it once it is past the late-report window.
--
-- Expand only: the column is defaulted, so the release still serving keeps inserting sessions
-- without naming it.
--
-- Spec: specs/ai-gateway/realtime-sessions.feature
--
-- IRREVERSIBLE: there is no down migration. The schema part reverses by hand:
--
--   DROP INDEX "GatewayRealtimeSession_erasurePending_mintedAt_idx";
--   ALTER TABLE "GatewayRealtimeSession" DROP COLUMN "erasurePending";

ALTER TABLE "GatewayRealtimeSession"
    ADD COLUMN IF NOT EXISTS "erasurePending" BOOLEAN NOT NULL DEFAULT false;

-- Ops pre-build note: this index lands on an existing table, and a plain build
-- blocks its writes while it runs. A deployment with real traffic builds it
-- ahead, outside Prisma's transaction, as in 20261006120000_process_outbox_lease_by_process_index:
--   CREATE INDEX CONCURRENTLY IF NOT EXISTS "GatewayRealtimeSession_erasurePending_mintedAt_idx"
--     ON "GatewayRealtimeSession" ("erasurePending", "mintedAt");
-- and this statement is then the no-op that records the same intent.
CREATE INDEX IF NOT EXISTS "GatewayRealtimeSession_erasurePending_mintedAt_idx"
    ON "GatewayRealtimeSession"("erasurePending", "mintedAt");

-- 30/57 · 3.32.0 · 20261204190000_plus_address_domain
-- IRREVERSIBLE: creates "PlusAddressDomain". A rollback leaves it in place: the previous release
-- never reads it, and it holds the domains operators allowed. Dropping it is an operator step
-- confirmed in Ops. Organization module, ADR-221. Seeds langwatch.ai with the table.
CREATE TABLE IF NOT EXISTS "PlusAddressDomain" (
    "id" TEXT NOT NULL,
    "domain" TEXT NOT NULL,
    "reason" TEXT,
    "allowedById" TEXT,
    "via" TEXT NOT NULL DEFAULT 'ops',
    "staffAccessRequestId" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "PlusAddressDomain_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "PlusAddressDomain_domain_key" ON "PlusAddressDomain"("domain");
CREATE INDEX IF NOT EXISTS "PlusAddressDomain_createdAt_idx" ON "PlusAddressDomain"("createdAt");

INSERT INTO "PlusAddressDomain" ("id", "domain", "reason", "via")
VALUES ('plusaddressdomain_seed_langwatch_ai', 'langwatch.ai', 'LangWatch team addresses', 'seed')
ON CONFLICT ("domain") DO NOTHING;

-- 31/57 · 3.32.0 · 20261204190001_staff_access_request_plus_address_domains
-- IRREVERSIBLE: adds two columns to "StaffAccessRequest". A rollback leaves them in place:
-- the previous release never reads them, and they hold the change and the domains a
-- `signup:allow-plus-domain` request names, signed with the approval. Dropping them is an
-- operator step confirmed in Ops. Staff-access module, ADR-221.
ALTER TABLE "StaffAccessRequest"
    ADD COLUMN IF NOT EXISTS "plusAddressDomains" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
    ADD COLUMN IF NOT EXISTS "plusAddressChange" TEXT;

-- 32/57 · 3.32.0 · 20261205160000_user_inbox_lookup_indexes
-- Backs UserApi.findInboxHolders (ADR-221), which every sign-up asks. Without these, the lookup
-- scans every "User" row. The first index serves the exact address and the "name+" prefix
-- range (text_pattern_ops compares bytes, so the range needs no collation); the second serves
-- the Gmail form (dots and the +tag dropped) on gmail.com and googlemail.com only.
--
-- A deployment with real traffic should build both ahead of the release, outside Prisma's
-- transaction, where CONCURRENTLY can run:
--   CREATE INDEX CONCURRENTLY IF NOT EXISTS "User_email_inbox_idx"
--     ON "User" (lower(btrim("email")) text_pattern_ops);
--   CREATE INDEX CONCURRENTLY IF NOT EXISTS "User_email_gmail_inbox_idx"
--     ON "User" (replace(split_part(split_part(lower(btrim("email")), '@', 1), '+', 1), '.', ''))
--     WHERE split_part(lower(btrim("email")), '@', 2) IN ('gmail.com', 'googlemail.com');
-- and these statements then become no-ops. A CONCURRENTLY build that fails leaves an invalid
-- index under that name, which IF NOT EXISTS skips: check
--   SELECT indisvalid FROM pg_index WHERE indexrelid = '"User_email_inbox_idx"'::regclass;
-- (and the same for "User_email_gmail_inbox_idx") and DROP INDEX CONCURRENTLY before retrying.
--
-- LOCKING NOTE: left alone, each plain build takes a SHARE lock on "User" for its length:
-- reads keep working, account writes wait. Plan the prebuild above for any install with real
-- traffic. It is not mandatory because requiring it would fail this migration on a fresh install.
CREATE INDEX IF NOT EXISTS "User_email_inbox_idx"
  ON "User" (lower(btrim("email")) text_pattern_ops);

CREATE INDEX IF NOT EXISTS "User_email_gmail_inbox_idx"
  ON "User" (replace(split_part(split_part(lower(btrim("email")), '@', 1), '+', 1), '.', ''))
  WHERE split_part(lower(btrim("email")), '@', 2) IN ('gmail.com', 'googlemail.com');

-- Down (manual rollback). The indexes hold no row data of their own; outside Prisma's
-- transaction DROP INDEX CONCURRENTLY does not block reads:
-- DROP INDEX CONCURRENTLY IF EXISTS "User_email_inbox_idx";
-- DROP INDEX CONCURRENTLY IF EXISTS "User_email_gmail_inbox_idx";

-- 33/57 · 3.32.0 · 20261205170000_user_created_by
-- IRREVERSIBLE: adds "createdBy" to "User". A rollback leaves it in place: the previous release
-- never reads it, and it holds who minted each account ("system:scim" for a directory push, NULL
-- when the mint named nobody). Dropping it is an operator step confirmed in Ops. User module,
-- ADR-221 v11. Nullable with no default, so writers that never name it keep working.
ALTER TABLE "User" ADD COLUMN IF NOT EXISTS "createdBy" TEXT;

-- 34/57 · 3.32.0 · 20261205170001_sign_up_attempt
-- IRREVERSIBLE: creates "SignUpAttempt". A rollback leaves it in place: the previous release
-- never reads it. It holds personal details (address, name), kept 90 days by organization's
-- sweep; dropping the table is an operator step confirmed in Ops. Organization module, ADR-223.
CREATE TABLE IF NOT EXISTS "SignUpAttempt" (
    "screeningId" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "name" TEXT,
    "door" TEXT NOT NULL,
    "decision" TEXT NOT NULL,
    "decidedBy" TEXT NOT NULL,
    "signalIds" TEXT[],
    "underReview" BOOLEAN NOT NULL DEFAULT false,
    "userId" TEXT,
    "announcement" TEXT,
    "review" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "SignUpAttempt_pkey" PRIMARY KEY ("screeningId")
);

CREATE INDEX IF NOT EXISTS "SignUpAttempt_email_createdAt_idx" ON "SignUpAttempt"("email", "createdAt");
CREATE INDEX IF NOT EXISTS "SignUpAttempt_userId_idx" ON "SignUpAttempt"("userId");
CREATE INDEX IF NOT EXISTS "SignUpAttempt_createdAt_idx" ON "SignUpAttempt"("createdAt");
CREATE INDEX IF NOT EXISTS "SignUpAttempt_announcement_createdAt_idx" ON "SignUpAttempt"("announcement", "createdAt");

-- 35/57 · 3.32.0 · 20261205170002_sign_up_review
-- IRREVERSIBLE: creates "SignUpReview". A rollback leaves it in place: the previous release never
-- reads it. Ids only, one row per account, kept for the account's life and deleted when the account
-- is erased; dropping the table is an operator step confirmed in Ops. Organization module, ADR-223.
CREATE TABLE IF NOT EXISTS "SignUpReview" (
    "userId" TEXT NOT NULL,
    "screeningId" TEXT NOT NULL,
    "decision" TEXT NOT NULL,
    "underReview" BOOLEAN NOT NULL,
    "settledAt" TIMESTAMP(3),
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "SignUpReview_pkey" PRIMARY KEY ("userId")
);

-- 36/57 · 3.32.0 · 20261205170003_sign_up_attempt_company_name
-- Expand only: a nullable column the previous release never names. It holds the company name a
-- company screening saw (personal data), kept 90 days by organization's sweep with the rest of
-- the attempt. Organization module, ADR-223 decision 8.
ALTER TABLE "SignUpAttempt" ADD COLUMN IF NOT EXISTS "companyName" TEXT;

-- 37/57 · 3.32.0 · 20261205170004_sign_up_attempt_company_series_key
-- Expand only: a nullable column the previous release never names, and the index a company series
-- check reads it through (ADR-223 decision 8). Organization module. A failed CONCURRENTLY build
-- leaves an INVALID index that IF NOT EXISTS skips: check pg_index.indisvalid, DROP INDEX
-- CONCURRENTLY it and run the pre-build again.
ALTER TABLE "SignUpAttempt" ADD COLUMN IF NOT EXISTS "companySeriesKey" TEXT;
-- ops pre-build: CREATE INDEX CONCURRENTLY IF NOT EXISTS "SignUpAttempt_companySeriesKey_createdAt_idx" ON "SignUpAttempt" ("companySeriesKey", "createdAt");
CREATE INDEX IF NOT EXISTS "SignUpAttempt_companySeriesKey_createdAt_idx" ON "SignUpAttempt"("companySeriesKey", "createdAt");

-- 38/57 · 3.32.0 · 20261205170005_sign_up_attempt_company_folded_name
-- Expand only: a nullable column the previous release never names, which the company series
-- check compares within its series key so the same name is no look-alike of itself (ADR-223
-- decision 8). Organization module. No index: the read already narrows on the series key.
ALTER TABLE "SignUpAttempt" ADD COLUMN IF NOT EXISTS "companyFoldedName" TEXT;

-- 39/57 · 3.32.0 · 20261205170006_sign_up_attempt_runner_decision
-- Expand only: a nullable column the previous release never names, holding the other layers'
-- verdict where an enforcing decision model gave none, which the runner gate reads (ADR-223).
-- Organization module. No index: read with the account's open attempts, already on userId.
ALTER TABLE "SignUpAttempt" ADD COLUMN IF NOT EXISTS "runnerDecision" TEXT;

-- 40/57 · 3.32.0 · 20261206120000_bug_report_screening
-- Expand only: intake screening facts on each bug report, which the previous release never names.
-- Ops module. One ALTER; the reasons default to an empty list, the rest are nullable.
-- No index: summaries read a range on the existing createdAt index.
ALTER TABLE "BugReport"
  ADD COLUMN IF NOT EXISTS "screeningVerdict" TEXT,
  ADD COLUMN IF NOT EXISTS "screeningReasons" TEXT[] NOT NULL DEFAULT ARRAY[]::TEXT[],
  ADD COLUMN IF NOT EXISTS "callerBucket" TEXT,
  ADD COLUMN IF NOT EXISTS "titleFingerprint" TEXT;

-- 41/57 · 3.33.0 · 20261207120000_virtual_key_provider_credential
-- Expand only: a nullable column the previous release never names, holding a virtual key's own
-- provider credential (secret fields sealed, kind, base URL and models in clear). Gateway module.
-- No index: read with the key's own row.
ALTER TABLE "VirtualKey" ADD COLUMN IF NOT EXISTS "providerCredential" JSONB;

-- 42/57 · 3.34.0 · 20261207120001_virtual_key_purpose_langwatch_models
-- A project's managed model key, which a LangWatch API key resolves to; never listed (lists read USER).
-- Previous release: its Prisma client cannot read a LANGWATCH_MODELS row. None exists until the
-- release_langwatch_models_api flag is on for an organization, after every older release is gone.
ALTER TYPE "VirtualKeyPurpose" ADD VALUE IF NOT EXISTS 'LANGWATCH_MODELS';

-- 43/57 · 3.36.0 · 20261209120000_pii_redaction_daily_usage
-- IRREVERSIBLE: creates "PiiRedactionDailyUsage". A rollback leaves it in place: the previous
-- release never reads it. Dropping it is an operator step confirmed in Ops. Data-privacy module.
CREATE TABLE IF NOT EXISTS "PiiRedactionDailyUsage" (
    "day" DATE NOT NULL,
    "organizationId" TEXT NOT NULL,
    "use" TEXT NOT NULL,
    "outcome" TEXT NOT NULL,
    "batches" INTEGER NOT NULL DEFAULT 0,
    "texts" BIGINT NOT NULL DEFAULT 0,
    "characters" BIGINT NOT NULL DEFAULT 0,
    "calls" BIGINT NOT NULL DEFAULT 0,
    "heldTexts" BIGINT NOT NULL DEFAULT 0,
    "heldCalls" BIGINT NOT NULL DEFAULT 0,
    "oversizedBatches" INTEGER NOT NULL DEFAULT 0,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "PiiRedactionDailyUsage_pkey" PRIMARY KEY ("day","organizationId","use","outcome")
);

-- 44/57 · 3.36.0 · 20261209130000_dashboards_v2_data_from
-- IRREVERSIBLE: adds a nullable column; migrations never drop one, a drop is an operator step.
-- Where a Dashboards board's widgets read (its "Data from"), as JSON written by the dashboard
-- module; null keeps what the board read before. Spec: modules/dashboard/specs/dashboards-v4.feature
ALTER TABLE "DashboardsV2" ADD COLUMN IF NOT EXISTS "dataFrom" JSONB;

-- 45/57 · 3.36.0 · 20261209130001_dashboard_sidebar_placement
-- IRREVERSIBLE: creates the "DashboardSidebarPlacement" table, holding members' sidebar placements.
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- Each member's own Add existing and Remove from <area> of a board, per organization and product.
CREATE TABLE IF NOT EXISTS "DashboardSidebarPlacement" (
    "id" TEXT NOT NULL,
    "userId" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "homeProduct" TEXT NOT NULL,
    "dashboardId" TEXT NOT NULL,
    "placement" TEXT NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DashboardSidebarPlacement_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "DashboardSidebarPlacement_member_board_key" ON "DashboardSidebarPlacement"("userId", "organizationId", "homeProduct", "dashboardId");

-- 46/57 · 3.36.0 · 20261209130002_private_model_endpoints
-- ADR-203: private model endpoints staff register for one organization, and the hostnames the
-- organization binds to them. Two new, empty tables owned by model-provider. Column refs only,
-- no foreign key: the model-provider service removes an endpoint's bindings with it.
--
-- Spec: specs/security/org-private-model-endpoints.feature
--
-- To roll back by hand:
--
--   DROP TABLE "PrivateModelEndpointBinding";
--   DROP TABLE "PrivateModelEndpoint";

CREATE TABLE IF NOT EXISTS "PrivateModelEndpoint" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "region" TEXT NOT NULL,
    "addresses" TEXT[],
    "port" INTEGER NOT NULL,
    "createdById" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "PrivateModelEndpoint_pkey" PRIMARY KEY ("id")
);

CREATE INDEX IF NOT EXISTS "PrivateModelEndpoint_organizationId_idx"
    ON "PrivateModelEndpoint" ("organizationId");

CREATE TABLE IF NOT EXISTS "PrivateModelEndpointBinding" (
    "id" TEXT NOT NULL,
    "organizationId" TEXT NOT NULL,
    "endpointId" TEXT NOT NULL,
    "hostname" TEXT NOT NULL,
    "createdById" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "PrivateModelEndpointBinding_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "PrivateModelEndpointBinding_organizationId_hostname_key"
    ON "PrivateModelEndpointBinding" ("organizationId", "hostname");

CREATE INDEX IF NOT EXISTS "PrivateModelEndpointBinding_endpointId_idx"
    ON "PrivateModelEndpointBinding" ("endpointId");

-- 47/57 · 3.36.0 · 20261209130002_sign_up_card
-- IRREVERSIBLE: creates "SignUpCard". A rollback leaves it in place: the previous release never
-- reads it, never erases it and never sweeps it, so a revert must delete its rows (ADR-228 Gates).
-- It holds personal details (address, company names), swept at 90 days by organization.
-- Organization module, ADR-228.
CREATE TABLE IF NOT EXISTS "SignUpCard" (
    "cardKey" TEXT NOT NULL,
    "inbox" TEXT NOT NULL,
    "email" TEXT NOT NULL,
    "details" JSONB NOT NULL DEFAULT '{}',
    "state" JSONB,
    "verdict" TEXT,
    "announcement" TEXT,
    "userIds" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "postedLineKeys" TEXT[],
    "scrubbedLineKeys" TEXT[] DEFAULT ARRAY[]::TEXT[],
    "scrubs" INTEGER NOT NULL DEFAULT 0,
    "pendingLineKey" TEXT,
    "slackChannel" TEXT,
    "slackTs" TEXT,
    "erasedAt" TIMESTAMP(3),
    "announcedAt" TIMESTAMP(3),
    "unsent" JSONB,
    "erasedPost" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "SignUpCard_pkey" PRIMARY KEY ("cardKey")
);

CREATE UNIQUE INDEX IF NOT EXISTS "SignUpCard_inbox_key" ON "SignUpCard"("inbox");
CREATE INDEX IF NOT EXISTS "SignUpCard_userIds_idx" ON "SignUpCard" USING GIN ("userIds");
CREATE INDEX IF NOT EXISTS "SignUpCard_announcement_createdAt_idx" ON "SignUpCard"("announcement", "createdAt");
CREATE INDEX IF NOT EXISTS "SignUpCard_createdAt_idx" ON "SignUpCard"("createdAt");
CREATE INDEX IF NOT EXISTS "SignUpCard_announcedAt_idx" ON "SignUpCard"("announcedAt");

-- 48/57 · 3.36.0 · 20261209130003_simulation_suite_max_parallel
-- IRREVERSIBLE: adds one nullable column to "SimulationSuite".
-- A rollback leaves it in place; dropping it is an operator step confirmed in Ops.
-- How many of a run plan's runs may be in flight at once; NULL queues them all at once
-- (modules/suite/specs/suite-run-max-parallel.feature).
ALTER TABLE "SimulationSuite"
  ADD COLUMN IF NOT EXISTS "maxParallel" INTEGER NULL;

-- 49/57 · 3.36.0 · 20261211143017_langy_conversation_scope_visibility
-- The scope a Langy conversation belongs to and whether it is a team or a private conversation
-- (ADR-232, modules/langy). Expand step only: both columns are nullable, so an image that does
-- not know them keeps reading and writing the table. A null scope is decided by the project and a
-- null visibility reads as private, which is every conversation folded before this migration.
-- One statement on the table, with no rewrite: adding a nullable column touches only the catalogue.
ALTER TABLE "LangyConversationProjection"
  ADD COLUMN IF NOT EXISTS "scopeType" TEXT,
  ADD COLUMN IF NOT EXISTS "visibility" TEXT;

-- IRREVERSIBLE: Prisma migration files carry no executable down step by convention. Manual
-- rollback is safe once no image reads the columns: the table is a read model, rebuilt by
-- replaying the event log.

-- 50/57 · 3.36.0 · 20261212100000_evaluator_engine
-- The engine an evaluator judges with, and the copy each version snapshots (ADR-234).
ALTER TABLE "Evaluator" ADD COLUMN IF NOT EXISTS "engine" JSONB;

ALTER TABLE "EvaluatorVersion" ADD COLUMN IF NOT EXISTS "engine" JSONB;

-- 51/57 · 3.36.0 · 20261212110000_monitor_online_evaluation_query
-- The query on an online evaluation (ADR-235): additive and nullable, so the previous release
-- keeps reading and writing every monitor it already has. Re-runnable.
ALTER TABLE "Monitor"
  ADD COLUMN IF NOT EXISTS "query" TEXT,
  ADD COLUMN IF NOT EXISTS "endRule" JSONB,
  ADD COLUMN IF NOT EXISTS "schedule" JSONB,
  ADD COLUMN IF NOT EXISTS "dailyCapUsd" DOUBLE PRECISION,
  ADD COLUMN IF NOT EXISTS "matchPlan" JSONB;

-- 52/57 · 3.36.0 · 20261213120000_monitor_capped_until
-- IRREVERSIBLE: adds a nullable column; migrations never drop one, a drop is an operator step.
-- When an online evaluation that reached its daily cap runs again (ADR-241): additive and
-- nullable, so the previous release keeps reading and writing every monitor. Re-runnable.
ALTER TABLE "Monitor" ADD COLUMN IF NOT EXISTS "cappedUntil" TIMESTAMP(3);

-- 53/57 · 3.36.0 · 20261213150000_cost_type_evaluation_test
-- The cost of a test of an unsaved online evaluation, which reports no result (ADR-244).
-- Previous release: its Prisma client cannot read an EVALUATION_TEST row. None exists until
-- release_online_evaluations_editor is on for a project, after every older release is gone.
ALTER TYPE "CostType" ADD VALUE IF NOT EXISTS 'EVALUATION_TEST';

-- 54/57 · 3.36.0 · 20261213150001_experiment_result_feedback
-- IRREVERSIBLE: creates "ExperimentResultFeedback". A rollback leaves it in place: the previous
-- release never reads it, so a revert must delete its rows. It holds people's comments on outputs,
-- erased with the user, the project or the trace. Experiment module.
CREATE TABLE IF NOT EXISTS "ExperimentResultFeedback" (
    "id" TEXT NOT NULL,
    "projectId" TEXT NOT NULL,
    "experimentId" TEXT NOT NULL,
    "resultKey" TEXT NOT NULL,
    "runId" TEXT NOT NULL,
    "rowIndex" INTEGER NOT NULL,
    "targetId" TEXT NOT NULL,
    "traceId" TEXT,
    "userId" TEXT,
    "verdict" TEXT NOT NULL,
    "comment" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT "ExperimentResultFeedback_pkey" PRIMARY KEY ("id")
);

CREATE UNIQUE INDEX IF NOT EXISTS "ExperimentResultFeedback_result_author_key" ON "ExperimentResultFeedback"("projectId", "experimentId", "resultKey", "userId");
CREATE INDEX IF NOT EXISTS "ExperimentResultFeedback_projectId_traceId_idx" ON "ExperimentResultFeedback"("projectId", "traceId");
CREATE INDEX IF NOT EXISTS "ExperimentResultFeedback_userId_idx" ON "ExperimentResultFeedback"("userId");

-- 55/57 · 3.36.0 · 20261215120000_organization_directory_seat
-- IRREVERSIBLE: adds three columns with defaults or nulls; a rollback leaves them in place for the
-- previous image, which never reads them. Dropping one is an operator step confirmed in Ops.
-- The seat a SCIM create or a first single sign-on lands on: FULL (default) or LITE.
ALTER TABLE "Organization" ADD COLUMN IF NOT EXISTS "directorySeat" TEXT NOT NULL DEFAULT 'FULL';

-- A held directory arrival waiting for a Lite Member seat, which a freed full seat never admits.
ALTER TABLE "OrganizationUser" ADD COLUMN IF NOT EXISTS "seatPendingLite" BOOLEAN NOT NULL DEFAULT false;

-- When an access notice's mail reached its recipients, apart from the claim that sends it.
ALTER TABLE "OrganizationAccessNotice" ADD COLUMN IF NOT EXISTS "deliveredAt" TIMESTAMP(3);

-- 56/57 · 3.36.0 · 20261215130000_scim_token_minted_by_api_key
-- IRREVERSIBLE: adds one nullable column; a rollback leaves it in place for the previous image,
-- which never reads it. Dropping it is an operator step confirmed in Ops.
-- The API key that minted a SCIM token, null when a person minted it (ADR-201 §2: a key never braids).
ALTER TABLE "ScimToken" ADD COLUMN IF NOT EXISTS "mintedByApiKeyId" TEXT;

-- 57/57 · 3.36.0 · 20261216090000_access_notice_recipients
-- IRREVERSIBLE: adds two columns with a null or a constant default; a rollback leaves them in
-- place for the previous image, which never reads them. Dropping one is an operator step confirmed in Ops.
-- The project a team access ask named, and the recipients a notice's mail already reached.
ALTER TABLE "OrganizationAccessNotice"
  ADD COLUMN IF NOT EXISTS "projectSlug" TEXT,
  ADD COLUMN IF NOT EXISTS "mailedToUserIds" TEXT[] DEFAULT ARRAY[]::TEXT[];

-- 所有结构检查通过后，才登记原文件的 SHA-256。
INSERT INTO lw337_check
SELECT 'Table ' || t AS requirement, EXISTS (
    SELECT 1 FROM pg_class r
    JOIN pg_attribute a ON a.attrelid = r.oid
    WHERE r.oid = to_regclass(format('%I.%I', current_schema(), t)) AND r.relkind = 'r'
      AND a.attnum > 0 AND NOT a.attisdropped
    GROUP BY r.oid HAVING string_agg(a.attname, ',' ORDER BY a.attnum) = names
) AS ok
FROM (VALUES
    ('AccountSuspension', 'id,userId,status,reason,actor,failedSteps,retries,lastRunAt,counts,needsHuman,wasDeactivated,disabledOrganizationIds,stoppedProjectIds,suspendedAt,updatedAt,liftedAt,liftedByUserId,liftReason,liftAttemptId'),
    ('BannedEmailDomain', 'id,domain,reason,bannedById,via,staffAccessRequestId,createdAt'),
    ('BlockedSeatChange', 'id,organizationId,userId,attempt,seats,createdAt,notifiedAt'),
    ('DashboardSidebarOrder', 'id,userId,organizationId,homeProduct,dashboardIds,createdAt,updatedAt'),
    ('DashboardSidebarPlacement', 'id,userId,organizationId,homeProduct,dashboardId,placement,createdAt,updatedAt'),
    ('ExperimentResultFeedback', 'id,projectId,experimentId,resultKey,runId,rowIndex,targetId,traceId,userId,verdict,comment,createdAt,updatedAt'),
    ('InsightRunInFlightProjection', 'id,projectId,runId,conversationId,startedAt,lastSettledRunId,lastRunAt,lastRunOutcome,lastRunReason,lastRunFiled,lastRunRenewed,lastRunConversationId,newestRunId,newestRunSlot,newestRunSince,lastSettledRunSlot,lastSettledRunSince,lastSettledRunStartedAt,overtakenRunId,overtakenRunStartedAt,createdAt,updatedAt,occurredAt,acceptedAt,lastEventId,projectionVersion'),
    ('PiiRedactionDailyOutcome', 'day,organizationId,outcome,batches,updatedAt'),
    ('PiiRedactionDailyUsage', 'day,organizationId,use,outcome,batches,texts,characters,calls,heldTexts,heldCalls,oversizedBatches,updatedAt'),
    ('PlusAddressDomain', 'id,domain,reason,allowedById,via,staffAccessRequestId,createdAt'),
    ('PrivateModelEndpoint', 'id,organizationId,name,region,addresses,port,createdById,createdAt,updatedAt'),
    ('PrivateModelEndpointBinding', 'id,organizationId,endpointId,hostname,createdById,createdAt,updatedAt'),
    ('SignUpAttempt', 'screeningId,email,name,door,decision,decidedBy,signalIds,underReview,userId,announcement,review,createdAt,companyName,companySeriesKey,companyFoldedName,runnerDecision'),
    ('SignUpCard', 'cardKey,inbox,email,details,state,verdict,announcement,userIds,postedLineKeys,scrubbedLineKeys,scrubs,pendingLineKey,slackChannel,slackTs,erasedAt,announcedAt,unsent,erasedPost,createdAt,updatedAt'),
    ('SignUpReview', 'userId,screeningId,decision,underReview,settledAt,createdAt'),
    ('StaffAccessChallenge', 'id,userId,purpose,challenge,expiresAt,usedAt,createdAt'),
    ('StaffAccessCopyLedger', 'id,requestId,sourceOrganizationId,targetOrganizationId,kind,sourceId,targetId,sourceProjectId,targetProjectId,incomplete,createdAt'),
    ('StaffAccessEvent', 'id,requestId,at,method,path,operation,functionName,functionInput,rowCount,permissions,organizationId,projectId,status,errorCode,durationMs,ipAddress,userAgent'),
    ('StaffAccessRequest', 'id,requesterId,ownerUserId,scopes,functions,organizationId,organizationName,reason,codeChallenge,machine,requestIp,status,expiresAt,approvedAt,spendApproved,approvalCredentialId,approvalSignature,signedHash,redeemedAt,pinnedIp,apiKeyId,hashedOpsToken,opsTokenLookupId,accessExpiresAt,revokedAt,revokedByUserId,revokeCause,endAuditedAt,createdAt,counterpartOrganizationId,counterpartOrganizationName,copyGrant,subjectUserIds,bannedDomains,leaseMinutes,featureFlagKey,featureFlagEnabled,featureFlagOrganizationIds,plusAddressDomains,plusAddressChange'),
    ('StaffAccessRequester', 'id,ownerUserId,name,lookupId,hashedSecret,expiresAt,revokedAt,lastUsedAt,createdAt'),
    ('TraceErasureRequest', 'id,organizationId,requestedByUserId,reference,subjectKind,subjectUserId,source,projectIds,traceCount,erasedTraceCount,status,progress,timeline,requestedAt,erasingStartedAt,finishedAt,lastAppliedEventId,lastAcceptedAt,lastOccurredAt,projectionVersion,createdAt,updatedAt'),
    ('TracePlanLimitRefusal', 'projectId,day,refusals,updatedAt')
) AS expected(t, names)
UNION ALL
SELECT 'Column ' || t || '.' || c, EXISTS (
    SELECT 1 FROM pg_attribute a
    LEFT JOIN pg_attrdef d ON d.adrelid = a.attrelid AND d.adnum = a.attnum
    WHERE a.attrelid = to_regclass(format('%I.%I', current_schema(), t)) AND a.attname = c
      AND a.attnum > 0 AND NOT a.attisdropped AND a.attnotnull = required
      AND format_type(a.atttypid, a.atttypmod) = typ
      AND coalesce(pg_get_expr(d.adbin, d.adrelid), '') = default_expr
)
FROM (VALUES
    ('ApiKey', 'lineageApiKeyId', 'text', false, ''),
    ('ApiKey', 'lineageUserId', 'text', false, ''),
    ('BillingMeterCheckpoint', 'pendingSince', 'timestamp(3) without time zone', false, ''),
    ('BugReport', 'callerBucket', 'text', false, ''),
    ('BugReport', 'screeningReasons', 'text[]', true, 'ARRAY[]::text[]'),
    ('BugReport', 'screeningVerdict', 'text', false, ''),
    ('BugReport', 'titleFingerprint', 'text', false, ''),
    ('DashboardsV2', 'dataFrom', 'jsonb', false, ''),
    ('Evaluator', 'engine', 'jsonb', false, ''),
    ('EvaluatorVersion', 'engine', 'jsonb', false, ''),
    ('GatewayRealtimeSession', 'erasurePending', 'boolean', true, 'false'),
    ('LangyConversationProjection', 'scopeType', 'text', false, ''),
    ('LangyConversationProjection', 'visibility', 'text', false, ''),
    ('ModelProvider', 'lineageApiKeyId', 'text', false, ''),
    ('ModelProvider', 'lineageUserId', 'text', false, ''),
    ('Monitor', 'cappedUntil', 'timestamp(3) without time zone', false, ''),
    ('Monitor', 'dailyCapUsd', 'double precision', false, ''),
    ('Monitor', 'endRule', 'jsonb', false, ''),
    ('Monitor', 'matchPlan', 'jsonb', false, ''),
    ('Monitor', 'query', 'text', false, ''),
    ('Monitor', 'schedule', 'jsonb', false, ''),
    ('Organization', 'directorySeat', 'text', true, '''FULL''::text'),
    ('Organization', 'piiRedactionModelAcceptedAt', 'timestamp(3) without time zone', false, ''),
    ('Organization', 'piiRedactionModelAcceptedByUserId', 'text', false, ''),
    ('OrganizationAccessNotice', 'deliveredAt', 'timestamp(3) without time zone', false, ''),
    ('OrganizationAccessNotice', 'mailedToUserIds', 'text[]', false, 'ARRAY[]::text[]'),
    ('OrganizationAccessNotice', 'projectSlug', 'text', false, ''),
    ('OrganizationUser', 'lastRoleChangeId', 'text', false, ''),
    ('OrganizationUser', 'roleVersion', 'integer', true, '0'),
    ('OrganizationUser', 'seatPendingLite', 'boolean', true, 'false'),
    ('Project', 'apiKeyHash', 'text', false, ''),
    ('RetentionApplyStatus', 'shortenedAtByCategory', 'jsonb', false, ''),
    ('ScimToken', 'mintedByApiKeyId', 'text', false, ''),
    ('SeatRequest', 'reason', 'text', false, ''),
    ('SimulationSuite', 'maxParallel', 'integer', false, ''),
    ('User', 'createdBy', 'text', false, ''),
    ('User', 'suspensionHeldAt', 'timestamp(3) without time zone', false, ''),
    ('User', 'suspensionHeldBy', 'text', false, ''),
    ('VirtualKey', 'lineageApiKeyId', 'text', false, ''),
    ('VirtualKey', 'lineageUserId', 'text', false, ''),
    ('VirtualKey', 'providerCredential', 'jsonb', false, '')
) AS expected(t, c, typ, required, default_expr)
UNION ALL
SELECT 'Index ' || idx, EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indexrelid = to_regclass(format('%I.%I', current_schema(), idx))
      AND i.indrelid = to_regclass(format('%I.%I', current_schema(), tbl))
      AND i.indisunique = wanted_unique AND i.indisprimary = wanted_primary
      AND i.indisvalid AND i.indisready AND i.indislive
      AND (split_part(pg_get_indexdef(i.indexrelid), ' USING ', 2) = definition
           -- 上游遇到重复的有效订阅时，会在谓词末尾列出需要由运维处理的旧订阅。
           OR (idx = 'Subscription_one_live_stripe_plan_key'
               AND starts_with(split_part(pg_get_indexdef(i.indexrelid), ' USING ', 2),
                               left(definition, -1) || ' AND (id <> ')))
)
FROM (VALUES
    ('AccountSuspension_pkey', 'AccountSuspension', true, true, 'btree (id)'),
    ('AccountSuspension_status_idx', 'AccountSuspension', false, false, 'btree (status)'),
    ('AccountSuspension_suspendedAt_idx', 'AccountSuspension', false, false, 'btree ("suspendedAt")'),
    ('AccountSuspension_unlifted_userId_key', 'AccountSuspension', true, false, 'btree ("userId") WHERE (status <> ''lifted''::text)'),
    ('AccountSuspension_userId_idx', 'AccountSuspension', false, false, 'btree ("userId")'),
    ('BannedEmailDomain_createdAt_idx', 'BannedEmailDomain', false, false, 'btree ("createdAt")'),
    ('BannedEmailDomain_domain_key', 'BannedEmailDomain', true, false, 'btree (domain)'),
    ('BannedEmailDomain_pkey', 'BannedEmailDomain', true, true, 'btree (id)'),
    ('BlockedSeatChange_organizationId_idx', 'BlockedSeatChange', false, false, 'btree ("organizationId")'),
    ('BlockedSeatChange_pkey', 'BlockedSeatChange', true, true, 'btree (id)'),
    ('DashboardSidebarOrder_pkey', 'DashboardSidebarOrder', true, true, 'btree (id)'),
    ('DashboardSidebarOrder_userId_organizationId_homeProduct_key', 'DashboardSidebarOrder', true, false, 'btree ("userId", "organizationId", "homeProduct")'),
    ('DashboardSidebarPlacement_member_board_key', 'DashboardSidebarPlacement', true, false, 'btree ("userId", "organizationId", "homeProduct", "dashboardId")'),
    ('DashboardSidebarPlacement_pkey', 'DashboardSidebarPlacement', true, true, 'btree (id)'),
    ('ExperimentResultFeedback_pkey', 'ExperimentResultFeedback', true, true, 'btree (id)'),
    ('ExperimentResultFeedback_projectId_traceId_idx', 'ExperimentResultFeedback', false, false, 'btree ("projectId", "traceId")'),
    ('ExperimentResultFeedback_result_author_key', 'ExperimentResultFeedback', true, false, 'btree ("projectId", "experimentId", "resultKey", "userId")'),
    ('ExperimentResultFeedback_userId_idx', 'ExperimentResultFeedback', false, false, 'btree ("userId")'),
    ('GatewayRealtimeSession_erasurePending_mintedAt_idx', 'GatewayRealtimeSession', false, false, 'btree ("erasurePending", "mintedAt")'),
    ('InsightRunInFlightProjection_pkey', 'InsightRunInFlightProjection', true, true, 'btree (id)'),
    ('PiiRedactionDailyOutcome_pkey', 'PiiRedactionDailyOutcome', true, true, 'btree (day, "organizationId", outcome)'),
    ('PiiRedactionDailyUsage_pkey', 'PiiRedactionDailyUsage', true, true, 'btree (day, "organizationId", use, outcome)'),
    ('PlusAddressDomain_createdAt_idx', 'PlusAddressDomain', false, false, 'btree ("createdAt")'),
    ('PlusAddressDomain_domain_key', 'PlusAddressDomain', true, false, 'btree (domain)'),
    ('PlusAddressDomain_pkey', 'PlusAddressDomain', true, true, 'btree (id)'),
    ('PrivateModelEndpointBinding_endpointId_idx', 'PrivateModelEndpointBinding', false, false, 'btree ("endpointId")'),
    ('PrivateModelEndpointBinding_organizationId_hostname_key', 'PrivateModelEndpointBinding', true, false, 'btree ("organizationId", hostname)'),
    ('PrivateModelEndpointBinding_pkey', 'PrivateModelEndpointBinding', true, true, 'btree (id)'),
    ('PrivateModelEndpoint_organizationId_idx', 'PrivateModelEndpoint', false, false, 'btree ("organizationId")'),
    ('PrivateModelEndpoint_pkey', 'PrivateModelEndpoint', true, true, 'btree (id)'),
    ('Project_apiKeyHash_idx', 'Project', false, false, 'btree ("apiKeyHash")'),
    ('Session_impersonationExpiresAt_idx', 'Session', false, false, 'btree ("impersonationExpiresAt") WHERE ("impersonationExpiresAt" IS NOT NULL)'),
    ('SignUpAttempt_announcement_createdAt_idx', 'SignUpAttempt', false, false, 'btree (announcement, "createdAt")'),
    ('SignUpAttempt_companySeriesKey_createdAt_idx', 'SignUpAttempt', false, false, 'btree ("companySeriesKey", "createdAt")'),
    ('SignUpAttempt_createdAt_idx', 'SignUpAttempt', false, false, 'btree ("createdAt")'),
    ('SignUpAttempt_email_createdAt_idx', 'SignUpAttempt', false, false, 'btree (email, "createdAt")'),
    ('SignUpAttempt_pkey', 'SignUpAttempt', true, true, 'btree ("screeningId")'),
    ('SignUpAttempt_userId_idx', 'SignUpAttempt', false, false, 'btree ("userId")'),
    ('SignUpCard_announcedAt_idx', 'SignUpCard', false, false, 'btree ("announcedAt")'),
    ('SignUpCard_announcement_createdAt_idx', 'SignUpCard', false, false, 'btree (announcement, "createdAt")'),
    ('SignUpCard_createdAt_idx', 'SignUpCard', false, false, 'btree ("createdAt")'),
    ('SignUpCard_inbox_key', 'SignUpCard', true, false, 'btree (inbox)'),
    ('SignUpCard_pkey', 'SignUpCard', true, true, 'btree ("cardKey")'),
    ('SignUpCard_userIds_idx', 'SignUpCard', false, false, 'gin ("userIds")'),
    ('SignUpReview_pkey', 'SignUpReview', true, true, 'btree ("userId")'),
    ('StaffAccessChallenge_pkey', 'StaffAccessChallenge', true, true, 'btree (id)'),
    ('StaffAccessChallenge_userId_purpose_idx', 'StaffAccessChallenge', false, false, 'btree ("userId", purpose)'),
    ('StaffAccessCopyLedger_pair_idx', 'StaffAccessCopyLedger', false, false, 'btree ("sourceOrganizationId", "targetOrganizationId")'),
    ('StaffAccessCopyLedger_pkey', 'StaffAccessCopyLedger', true, true, 'btree (id)'),
    ('StaffAccessCopyLedger_targetOrganizationId_kind_sourceId_key', 'StaffAccessCopyLedger', true, false, 'btree ("targetOrganizationId", kind, "sourceId")'),
    ('StaffAccessEvent_pkey', 'StaffAccessEvent', true, true, 'btree (id)'),
    ('StaffAccessEvent_requestId_at_idx', 'StaffAccessEvent', false, false, 'btree ("requestId", at)'),
    ('StaffAccessRequest_apiKeyId_key', 'StaffAccessRequest', true, false, 'btree ("apiKeyId")'),
    ('StaffAccessRequest_createdAt_idx', 'StaffAccessRequest', false, false, 'btree ("createdAt")'),
    ('StaffAccessRequest_opsTokenLookupId_key', 'StaffAccessRequest', true, false, 'btree ("opsTokenLookupId")'),
    ('StaffAccessRequest_pkey', 'StaffAccessRequest', true, true, 'btree (id)'),
    ('StaffAccessRequest_requesterId_createdAt_idx', 'StaffAccessRequest', false, false, 'btree ("requesterId", "createdAt")'),
    ('StaffAccessRequest_status_accessExpiresAt_idx', 'StaffAccessRequest', false, false, 'btree (status, "accessExpiresAt")'),
    ('StaffAccessRequester_lookupId_key', 'StaffAccessRequester', true, false, 'btree ("lookupId")'),
    ('StaffAccessRequester_ownerUserId_idx', 'StaffAccessRequester', false, false, 'btree ("ownerUserId")'),
    ('StaffAccessRequester_pkey', 'StaffAccessRequester', true, true, 'btree (id)'),
    ('Subscription_one_live_stripe_plan_key', 'Subscription', true, false, 'btree ("organizationId") WHERE ((status = ''ACTIVE''::"SubscriptionStatus") AND ("stripeSubscriptionId" IS NOT NULL) AND (plan <> ALL (ARRAY[''LAUNCH''::"PlanTypes", ''ACCELERATE''::"PlanTypes", ''LAUNCH_ANNUAL''::"PlanTypes", ''ACCELERATE_ANNUAL''::"PlanTypes", ''PRO''::"PlanTypes", ''GROWTH''::"PlanTypes"])))'),
    ('TraceErasureRequest_organizationId_requestedAt_idx', 'TraceErasureRequest', false, false, 'btree ("organizationId", "requestedAt")'),
    ('TraceErasureRequest_pkey', 'TraceErasureRequest', true, true, 'btree (id)'),
    ('TracePlanLimitRefusal_pkey', 'TracePlanLimitRefusal', true, true, 'btree ("projectId", day)'),
    ('User_email_gmail_inbox_idx', 'User', false, false, 'btree (replace(split_part(split_part(lower(btrim(email)), ''@''::text, 1), ''+''::text, 1), ''.''::text, ''''::text)) WHERE (split_part(lower(btrim(email)), ''@''::text, 2) = ANY (ARRAY[''gmail.com''::text, ''googlemail.com''::text]))'),
    ('User_email_inbox_idx', 'User', false, false, 'btree (lower(btrim(email)) text_pattern_ops)')
) AS expected(idx, tbl, wanted_unique, wanted_primary, definition)
UNION ALL
SELECT 'Enum ' || t || '.' || label, EXISTS (
    SELECT 1 FROM pg_enum WHERE enumtypid = to_regtype(format('%I.%I', current_schema(), t))
    AND enumlabel = label
)
FROM (VALUES
    ('CostType', 'EVALUATION_TEST'),
    ('VirtualKeyPurpose', 'LANGWATCH_MODELS')
) AS expected(t, label);

INSERT INTO "_prisma_migrations" (id, checksum, migration_name, started_at, finished_at, applied_steps_count)
SELECT gen_random_uuid()::text, checksum, migration_name, transaction_timestamp(), clock_timestamp(), 1
FROM lw337_expected ORDER BY migration_name;
COMMIT;
