-- 只读。业务 schema 使用与升级相同的 search_path。每项 ok 都应为 true。
SELECT current_database() AS database, current_schema() AS application_schema;
WITH expected(release, migration_name, checksum) AS (VALUES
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
    ('3.31.0', '20261126120000_stored_object_owner_links', 'e18300a4a8ab4a6b211fdec12b4f339d8601db96d6a054f80bd75eaaeabee718')
)
SELECT e.release, e.migration_name, count(p.id) = 1 AND
       coalesce(bool_and(p.finished_at IS NOT NULL AND p.checksum = e.checksum), false) AS ok
FROM expected e LEFT JOIN "_prisma_migrations" p
  ON p.migration_name = e.migration_name AND p.rolled_back_at IS NULL
GROUP BY e.release, e.migration_name ORDER BY e.migration_name;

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
) AS expected(t, label)
ORDER BY requirement;
