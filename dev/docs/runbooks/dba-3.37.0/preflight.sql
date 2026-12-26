-- LangWatch 3.31.0 至 3.37.0，上线前只读盘点。用可读全部相关行的 DBA 身份执行。
-- 只返回 13 项聚合值，不输出具体令牌、组织或项目标识。大表计数会产生读取负载。
-- 这里不校验迁移文件的校验和，实际升级脚本仍会独立核对基线。
WITH pii_evaluators AS (
    SELECT "id", "projectId", "archivedAt"
    FROM "Evaluator"
    WHERE "config" ->> 'evaluatorType' = 'presidio/pii_detection'
), live_plans AS (
    -- 与 20261127180500 的部分唯一索引使用相同筛选条件。
    SELECT count(*) - 1 AS older_duplicates
    FROM "Subscription"
    WHERE "status" = 'ACTIVE' AND "stripeSubscriptionId" IS NOT NULL
      AND "plan" NOT IN ('LAUNCH', 'ACCELERATE', 'LAUNCH_ANNUAL', 'ACCELERATE_ANNUAL', 'PRO', 'GROWTH')
    GROUP BY "organizationId"
    HAVING count(*) > 1
), inventory(metric, amount, unit) AS (
    VALUES
        ('prisma_completed', (SELECT count(*) FROM "_prisma_migrations"
            WHERE finished_at IS NOT NULL AND rolled_back_at IS NULL), 'rows'),
        ('prisma_unfinished', (SELECT count(*) FROM "_prisma_migrations"
            WHERE finished_at IS NULL AND rolled_back_at IS NULL), 'rows'),
        ('oauth_account', (SELECT count(*) FROM "Account"
            WHERE "access_token" IS NOT NULL OR "refresh_token" IS NOT NULL OR "id_token" IS NOT NULL), 'rows'),
        ('oauth_account_credential', (SELECT count(*) FROM "AccountCredential"
            WHERE "accessToken" IS NOT NULL OR "refreshToken" IS NOT NULL OR "idToken" IS NOT NULL), 'rows'),
        ('pii_evaluators', (SELECT count(*) FROM pii_evaluators WHERE "archivedAt" IS NULL), 'rows'),
        ('pii_monitors', (SELECT count(*) FROM "Monitor" m
            LEFT JOIN pii_evaluators e ON e."projectId" = m."projectId" AND e."id" = m."evaluatorId"
            WHERE m."enabled" AND (m."checkType" = 'presidio/pii_detection' OR e."id" IS NOT NULL)), 'rows'),
        ('pii_guardrails', (SELECT count(*) FROM "GatewayGuardrail" g
            JOIN pii_evaluators e ON e."projectId" = g."projectId" AND e."id" = g."evaluatorId"
            WHERE g."archivedAt" IS NULL), 'rows'),
        ('live_stripe_plan_duplicates', (SELECT coalesce(sum(older_duplicates), 0)::bigint FROM live_plans), 'rows')
    UNION ALL
    -- 仅列出本次需建索引的既有表，表大小含 TOAST，不含索引。
    SELECT 'index_source_' || table_name, pg_catalog.pg_table_size(
        pg_catalog.format('%I.%I', pg_catalog.current_schema(), table_name)::regclass
    ), 'bytes'
    FROM (VALUES ('GatewayRealtimeSession'), ('Project'), ('Session'), ('Subscription'), ('User')) AS sources(table_name)
)
SELECT pg_catalog.current_schema() AS schema_name, metric, amount, unit
FROM inventory ORDER BY metric;
