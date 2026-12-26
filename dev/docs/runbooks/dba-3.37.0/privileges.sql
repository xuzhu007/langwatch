-- LangWatch 3.37.0 / PostgreSQL 16。业务 DDL 验收后，用升级身份和日常服务身份各执行一次。
-- 仅读取系统目录。29 个必需对象和 1 个可选对象，不生成授权。按角色职责复核各列。
-- _langwatch_serving_roster_override 未使用时可缺省，存在时运行身份需具备 SELECT。
-- schema_create、owner_rights 便于区分账本初始化和运行时读写权限。
WITH application AS (
    SELECT pg_catalog.current_schema() AS schema_name
), expected(schema_name, table_name) AS (
    SELECT schema_name, t FROM application CROSS JOIN (VALUES
        ('_prisma_migrations'),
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
    ) AS business(t)
    UNION ALL
    SELECT schema_name || '_upgrade_ledger', t FROM application CROSS JOIN (VALUES
        ('_langwatch_serving_roster'),
        ('_langwatch_serving_roster_override'),
        ('_langwatch_upgrade_lease'),
        ('_langwatch_upgrade_run'),
        ('_langwatch_upgrade_step'),
        ('_langwatch_upgrade_target'),
        ('_langwatch_upgrade_tenant_state')
    ) AS ledger(t)
)
SELECT pg_catalog.current_database() AS database, current_user AS checked_role,
       e.schema_name, e.table_name, c.oid IS NOT NULL AS present,
       pg_catalog.has_schema_privilege(n.oid, 'USAGE') AS schema_usage,
       pg_catalog.has_schema_privilege(n.oid, 'CREATE') AS schema_create,
       pg_catalog.pg_has_role(c.relowner, 'USAGE') AS owner_rights,
       pg_catalog.has_table_privilege(c.oid, 'SELECT') AS can_select,
       pg_catalog.has_table_privilege(c.oid, 'INSERT') AS can_insert,
       pg_catalog.has_table_privilege(c.oid, 'UPDATE') AS can_update,
       pg_catalog.has_table_privilege(c.oid, 'DELETE') AS can_delete
FROM expected e
LEFT JOIN pg_catalog.pg_namespace n ON n.nspname = e.schema_name
LEFT JOIN pg_catalog.pg_class c ON c.relnamespace = n.oid AND c.relname = e.table_name
                              AND c.relkind IN ('r', 'p')
ORDER BY e.schema_name, e.table_name;
