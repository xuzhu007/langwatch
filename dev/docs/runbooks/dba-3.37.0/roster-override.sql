-- PostgreSQL 16，可选。仅在计划人工确认旧写入者已退出或记录回滚到无登记版本时使用。
-- 先完成一次性升级。用账本属主连接，search_path 只列业务 schema。允许重复执行。
-- 与 packages/upgrade/src/serving-roster/pre-roster.repository.ts 的 record() 保持一致。
-- 本文件不写确认记录，不改变等待条件。先核实所有旧写入者已退出，再单独运行确认命令。
BEGIN;
SET LOCAL lock_timeout = '5s';
DO $roster$
DECLARE
    ledger text := pg_catalog.current_schema() || '_upgrade_ledger';
    target text;
    existing oid;
    columns_found text[];
BEGIN
    IF ledger IS NULL OR pg_catalog.octet_length(ledger) > pg_catalog.current_setting('max_identifier_length')::int THEN
        RAISE EXCEPTION 'Check the application search_path and ledger schema length';
    END IF;
    IF (SELECT count(*) FROM pg_catalog.pg_class c
        JOIN pg_catalog.pg_namespace n ON n.oid = c.relnamespace
        WHERE n.nspname = ledger AND c.relkind = 'r' AND c.relname IN (
            '_langwatch_serving_roster', '_langwatch_upgrade_lease', '_langwatch_upgrade_run',
            '_langwatch_upgrade_step', '_langwatch_upgrade_target', '_langwatch_upgrade_tenant_state'
        )) <> 6 THEN
        RAISE EXCEPTION 'Incomplete ledger in %. Check the application schema and finish the upgrade first', ledger;
    END IF;
    target := pg_catalog.format('%I."_langwatch_serving_roster_override"', ledger);
    EXECUTE pg_catalog.format('CREATE TABLE IF NOT EXISTS %s (
        "id" TEXT NOT NULL,
        "kind" TEXT NOT NULL,
        "actor" TEXT NOT NULL,
        "recorded_at" TIMESTAMP(3) NOT NULL,
        CONSTRAINT "_langwatch_serving_roster_override_pkey" PRIMARY KEY ("id")
    )', target);

    -- IF NOT EXISTS 也会跳过结构不符的同名对象。发现漂移则停止，保留历史记录。
    existing := pg_catalog.to_regclass(target);
    SELECT pg_catalog.array_agg(a.attname || ' ' || pg_catalog.format_type(a.atttypid, a.atttypmod)
               || CASE WHEN a.attnotnull THEN ' not null' ELSE '' END ORDER BY a.attnum)
    INTO columns_found
    FROM pg_catalog.pg_attribute a
    WHERE a.attrelid = existing AND a.attnum > 0 AND NOT a.attisdropped;
    IF columns_found IS DISTINCT FROM ARRAY['id text not null', 'kind text not null', 'actor text not null',
                                             'recorded_at timestamp(3) without time zone not null']
       OR NOT EXISTS (SELECT 1 FROM pg_catalog.pg_constraint
                      WHERE conrelid = existing AND contype = 'p' AND conkey = ARRAY[1]::smallint[]) THEN
        RAISE EXCEPTION 'Unexpected columns or primary key on %', target;
    END IF;
END;
$roster$;
-- DBA 按实际 schema 和角色替换后再授权，提交前保证运行身份可读。无需赋予其写入确认记录的权限。
-- GRANT SELECT ON TABLE "mydb_upgrade_ledger"."_langwatch_serving_roster_override" TO "your_runtime_role";
COMMIT;
