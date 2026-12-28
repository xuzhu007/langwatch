-- PostgreSQL 16，可选。仅在计划人工确认旧写入者已退出或记录回滚到无登记版本时使用。
-- 先完成一次性升级。用账本属主连接，search_path 只列业务 schema。允许重复执行。
-- 与 packages/upgrade/src/serving-roster/pre-roster.repository.ts 的 record() 保持一致。
-- 本文件不写确认记录，不改变等待条件。先核实所有旧写入者已退出，再单独运行确认命令。
BEGIN;
SET LOCAL lock_timeout = '5s';
-- 在切换 search_path 前确认目标是业务库对应的完整账本，防止在错误的 schema 建表。
CREATE TEMP TABLE lw337_roster_check (
    requirement text NOT NULL,
    ok boolean NOT NULL CHECK (ok)
) ON COMMIT DROP;
INSERT INTO pg_temp.lw337_roster_check VALUES
    ('Check application schema and ledger name length',
     octet_length(current_schema() || '_upgrade_ledger') <= current_setting('max_identifier_length')::int),
    ('Finish the upgrade and check all six ledger tables',
     (SELECT count(*) = 6 FROM pg_class c
        JOIN pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = current_schema() || '_upgrade_ledger'
          AND has_schema_privilege(n.oid, 'USAGE') AND c.relkind = 'r' AND c.relname IN (
            '_langwatch_serving_roster', '_langwatch_upgrade_lease', '_langwatch_upgrade_run',
            '_langwatch_upgrade_step', '_langwatch_upgrade_target', '_langwatch_upgrade_tenant_state'
        )));
SELECT set_config('search_path', quote_ident(current_schema() || '_upgrade_ledger') || ', pg_temp', true);

CREATE TABLE IF NOT EXISTS "_langwatch_serving_roster_override" (
    "id" TEXT NOT NULL,
    "kind" TEXT NOT NULL,
    "actor" TEXT NOT NULL,
    "recorded_at" TIMESTAMP(3) NOT NULL,
    CONSTRAINT "_langwatch_serving_roster_override_pkey" PRIMARY KEY ("id")
);

-- IF NOT EXISTS 也会跳过结构不符的同名对象。发现漂移则停止，保留历史记录。
INSERT INTO pg_temp.lw337_roster_check
SELECT 'Check ledger override table, columns and primary key', EXISTS (
    SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
    WHERE n.nspname = current_schema() AND c.relname = '_langwatch_serving_roster_override'
      AND c.relkind = 'r' AND c.relpersistence = 'p'
      AND (SELECT array_agg(a.attname || ' ' || format_type(a.atttypid, a.atttypmod)
                      || CASE WHEN a.attnotnull THEN ' not null' ELSE '' END ORDER BY a.attnum)
           FROM pg_attribute a WHERE a.attrelid = c.oid AND a.attnum > 0 AND NOT a.attisdropped)
          = ARRAY['id text not null', 'kind text not null', 'actor text not null',
                  'recorded_at timestamp(3) without time zone not null']
      AND EXISTS (SELECT 1 FROM pg_constraint
                  WHERE conrelid = c.oid AND contype = 'p' AND conkey = ARRAY[1]::smallint[])
);
-- DBA 按实际 schema 和角色替换后再授权，提交前保证运行身份可读。无需赋予其写入确认记录的权限。
-- GRANT SELECT ON TABLE "mydb_upgrade_ledger"."_langwatch_serving_roster_override" TO "your_runtime_role";
COMMIT;
