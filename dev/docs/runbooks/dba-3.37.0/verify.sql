-- PostgreSQL 16 只读验收。search_path 首项为升级时的业务 schema。57 项登记和 132 项结构检查均应为 true。
SELECT current_database() AS database, current_schema() AS application_schema;
WITH expected(release, migration_name, checksum) AS (VALUES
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
    ('3.36.0', '20261216090000_access_notice_recipients', '2c4a283070b3f244c4e75c9250bb756d2f565a66a4b5b9eea24ab305a1961600')
)
SELECT e.release, e.migration_name, count(p.id) = 1 AND
       coalesce(bool_and(p.finished_at IS NOT NULL AND p.checksum = e.checksum), false) AS ok
FROM expected e LEFT JOIN "_prisma_migrations" p
  ON p.migration_name = e.migration_name AND p.rolled_back_at IS NULL
GROUP BY e.release, e.migration_name ORDER BY e.migration_name;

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
) AS expected(t, label)
ORDER BY requirement;
