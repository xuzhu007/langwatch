-- LangWatch 3.31.0 → 3.37.0。升级任务完成后，在共享库和各私有路由的业务库分别只读执行。
-- 每库 72 行，最后一列 ok 均应为 1。按 Goose 最新记录判定，避免把已撤销的迁移算作成功。
WITH
    expected_columns AS (
        SELECT * FROM values('t String, c String, ty String',
        ('coding_agent_session_events', 'AccountId', 'String'),
        ('coding_agent_session_events', 'AccountName', 'String'),
        ('coding_agent_session_events', 'AccountSource', 'LowCardinality(String)'),
        ('coding_agent_session_events', 'AccountUsagePercent', 'Nullable(Float64)'),
        ('coding_agent_session_events', 'AccountUsageWindow', 'LowCardinality(String)'),
        ('coding_agent_session_events', 'AccountUsageResetsAt', 'Nullable(DateTime64(3))'),
        ('coding_agent_session_events', 'AccountUsageReadAt', 'Nullable(DateTime64(3))'),
        ('coding_agent_session_events', 'AccountLimitedUntil', 'Nullable(DateTime64(3))'),
        ('evaluation_runs', 'EvaluatorVersion', 'Nullable(UInt32)'),
        ('coding_agent_session_events', 'Attributes', 'Map(LowCardinality(String), String)'),
        ('evaluation_runs', 'Origin', 'LowCardinality(Nullable(String))'),
        ('evaluation_runs', 'Engine', 'LowCardinality(Nullable(String))'),
        ('evaluation_runs', 'JudgedOn', 'LowCardinality(Nullable(String))'),
        ('evaluation_runs', 'Reason', 'Nullable(String)'),
        ('evaluation_runs', 'ConversationId', 'Nullable(String)'),
        ('evaluation_runs', 'CostUsd', 'Nullable(Float64)'),
        ('suite_runs', 'HeldBackRuns', 'String'),
        ('evaluation_runs', 'JudgeInputTokens', 'Nullable(UInt64)'),
        ('evaluation_runs', 'JudgeCacheReadTokens', 'Nullable(UInt64)'),
        ('eval_results', 'TenantId', 'String'),
        ('eval_results', 'TraceId', 'String'),
        ('eval_results', 'SpanId', 'String'),
        ('eval_results', 'QuestionHash', 'String'),
        ('eval_results', 'Question', 'String'),
        ('eval_results', 'Kind', 'LowCardinality(String)'),
        ('eval_results', 'JudgeModel', 'LowCardinality(String)'),
        ('eval_results', 'InputHash', 'String'),
        ('eval_results', 'JudgedColumn', 'LowCardinality(String)'),
        ('eval_results', 'KeyVersion', 'UInt16'),
        ('eval_results', 'Source', 'LowCardinality(String)'),
        ('eval_results', 'SourceId', 'String'),
        ('eval_results', 'Status', 'LowCardinality(String)'),
        ('eval_results', 'Score', 'Nullable(Float64)'),
        ('eval_results', 'Label', 'String'),
        ('eval_results', 'Probability', 'Nullable(Float64)'),
        ('eval_results', 'Probabilities', 'String'),
        ('eval_results', 'Error', 'String'),
        ('eval_results', 'OccurredAt', 'DateTime64(3)'),
        ('eval_results', 'JudgedAt', 'DateTime64(3)'),
        ('eval_results', 'UpdatedAt', 'DateTime64(3)'),
        ('eval_results', '_retention_days', 'UInt16'),
        ('trace_removals', 'TenantId', 'String'),
        ('trace_removals', 'TraceId', 'String'),
        ('trace_removals', 'State', 'LowCardinality(String)'),
        ('trace_removals', 'OccurredAt', 'DateTime64(3)'),
        ('trace_removals', 'RemovedAt', 'DateTime64(3)'),
        ('trace_removals', 'RemovedByUserId', 'String'),
        ('trace_removals', 'EraseAt', 'Nullable(DateTime64(3))'),
        ('trace_removals', 'RequestId', 'String'),
        ('trace_removals', 'UpdatedAt', 'DateTime64(3)'),
        ('coding_agent_session_declarations', 'TenantId', 'String'),
        ('coding_agent_session_declarations', 'SessionId', 'String'),
        ('coding_agent_session_declarations', 'TimeUnixMs', 'DateTime64(3)'),
        ('coding_agent_session_declarations', 'RecordId', 'FixedString(64)'),
        ('coding_agent_session_declarations', 'EventKind', 'LowCardinality(String)'),
        ('coding_agent_session_declarations', 'TraceId', 'String'),
        ('coding_agent_session_declarations', 'Attributes', 'Map(LowCardinality(String), String)'),
        ('coding_agent_session_declarations', 'UpdatedAt', 'DateTime64(3)'),
        ('coding_agent_session_declarations', '_retention_days', 'UInt16')
        )
    ),
    applied AS (
        SELECT version_id, argMax(is_applied, tstamp) AS latest
        FROM goose_db_version WHERE version_id BETWEEN 136 AND 144
        GROUP BY version_id
    ),
    expected_tables AS (
        SELECT * FROM values('t String, kind String',
            ('coding_agent_session_declarations', 'ReplacingMergeTree'),
            ('coding_agent_session_declarations_mv', 'MaterializedView'),
            ('eval_results', 'ReplacingMergeTree'),
            ('trace_removals', 'ReplacingMergeTree')
        )
    )
SELECT currentDatabase() AS db, requirement, toUInt8(passed) AS ok
FROM (
    SELECT concat('Goose ', toString(number)) AS requirement,
           number IN (SELECT version_id FROM applied WHERE latest) AS passed
    FROM numbers(136, 9)
    UNION ALL
    SELECT concat('Column ', t, '.', c), (t, c, ty) IN (
        SELECT table, name, type FROM system.columns WHERE database = currentDatabase()
    )
    FROM expected_columns
    UNION ALL
    SELECT concat('Table or view ', t), (t, kind) IN (
        SELECT name, replaceRegexpOne(engine, '^Replicated', '')
        FROM system.tables WHERE database = currentDatabase()
    )
    FROM expected_tables
)
ORDER BY requirement;
