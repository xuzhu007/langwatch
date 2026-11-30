# 内网部署从 LangWatch 3.25.0 升级到 3.31.0

适用基线为 PR #69 合入后的 `66d2ce6b22`，目标上游应用标签为 `langwatch@v3.31.0`（`1edc0e59ff`）。app 和 workers 共用主应用镜像，NLP 和 LangEvals 各使用独立镜像。

## PostgreSQL 工单

DBA 下载[升级 SQL](dba-3.31.0/postgresql-3.25.0-to-3.31.0.sql) 和[只读验收 SQL](dba-3.31.0/verify.sql)。升级文件包含全部 20 项上游 Prisma SQL，按发布顺序编号，并在同一事务写入每项原始 SQL 的 SHA-256 和 Prisma 成功记录。文件仅使用普通 SQL。应用升级账本和 ClickHouse 由后续升级任务推进。

| 应用版本 | PG 数量 | 涉及对象                                                      | ClickHouse Goose |
| -------- | ------: | ------------------------------------------------------------- | ---------------- |
| 3.26.0   |       5 | 治理停用计划、场景与套件等待参数、Langy PR                    | —                |
| 3.27.0   |       1 | 保留策略执行状态                                              | —                |
| 3.28.0   |       2 | Gateway A2A 目标、变更事件枚举                                | —                |
| 3.29.0   |       9 | 账单成员、Nurturing 聚合与回填、Dashboard、Digest、云代理发现 | 00133            |
| 3.30.0   |       1 | 模型供应商最近一次发现的模型                                  | 00134            |
| 3.31.0   |       2 | 个人 Dashboard 所有者、Trace 媒体对象归属                     | 00135            |

从 3.25.0 升级时，已完成的 ClickHouse 历史迁移沿用原账本。新装集群或重建库从头执行时，设置 `CLICKHOUSE_CLUSTER` 的 Replicated 数据库在 00058、00064、00065、00066 和 00069 使用上游原子换表；单节点 Atomic 数据库沿用 fork 兼容旧内核的改名方式。

在还原的生产备份上先走完一次流程。正式切换时暂停入口和定时写入，排空队列，停下旧 app 和 workers，保存 PostgreSQL、所有 ClickHouse 路由、Redis、对象存储及原配置。SQL 中对 `StoredObject` 的普通索引构建会阻塞该表写入，按表大小预留停机时间。需要缩短锁定时间时，可在独立事务外按上游迁移内的注释并发预建该索引。

使用已配置的数据库连接，在相同会话设置目标业务 schema。下例中 `mydb` 是仓库 Compose 使用的 schema，外部 PostgreSQL 部署请替换。先以对象所有者或等效迁移身份执行，再为新增对象沿用生产既有的运行账号权限或默认权限。

```bash
PGOPTIONS='-c search_path=mydb' psql -X -v ON_ERROR_STOP=1 \
  -f dev/docs/runbooks/dba-3.31.0/postgresql-3.25.0-to-3.31.0.sql
PGOPTIONS='-c search_path=mydb' psql -X -v ON_ERROR_STOP=1 \
  -f dev/docs/runbooks/dba-3.31.0/verify.sql
```

验收文件输出 20 项登记和 62 项数据库对象检查，`ok` 应全部为 `t`。基线不符、存在未完成迁移或目标对象异常时，升级事务会回滚。已成功升级的库直接执行验收文件。连接中断且提交结果未知时，也先核对验收结果及迁移记录。

## 装载镜像与切换

从同一次通过的 `Upgrade rehearsal` 运行下载三个 `*-self-hosted-3.31.0` 产物。分别执行 `sha256sum -c SHA256SUMS`，核对三份 `SOURCE_COMMIT` 均为已审阅的同一提交，再用 `docker load -i <归档文件>` 导入。已测试的仓库配置使用 Linux/amd64、Compose v2、PostgreSQL 16、Redis 和 ClickHouse wrapper 0.4.0。基础镜像也需预先转入内网。使用原部署的项目名和挂载，采用文件存储的旧部署继续带上 `infra/compose.local-storage.yml`，它把 app 和 workers 指向原有的 `langwatch_objects` 卷。直接启用新基础 Compose 的其他文件存储部署，应先把历史对象迁入共享卷并核验旧 Trace 附件。

```dotenv
LANGWATCH_IMAGE=langwatch-fork:3.31.0
LANGWATCH_NLP_IMAGE=langwatch-fork-langwatch_nlp:3.31.0
LANGEVALS_IMAGE=langwatch-fork-langevals:3.31.0
LANGWATCH_PULL_POLICY=never
LANGWATCH_NLP_PULL_POLICY=never
LANGEVALS_PULL_POLICY=never
```

保持原有的密钥、对象存储、NLP 允许地址及内网模型配置。`BASE_HOST` 填实际对外的 HTTP 或 HTTPS 地址，纯 HTTP 环境也可继续使用 `DISABLE_HTTPS_HEADERS=true`。`IS_SAAS=false` 保留 fork 的自托管 Trace 配额策略。将生产的 `LANGWATCH_CONNECT_DISABLED=true` 等运行变量注入 app 和 workers。

旧服务停机且 DBA 的 PG 脚本通过验收后，用候选 workers 镜像运行一次升级。沿用 3.25 的升级账本及其角色权限，升级使用的 ClickHouse 账号需要能执行 Goose 迁移。`UPGRADE_DATABASE_URL` 通过安全渠道注入，指向 DBA 已验收的业务 schema。下例的 `compose` 数组应与生产配置、项目名及覆盖文件一致。

```bash
compose=(docker compose --project-directory . -p "$PROJECT_NAME" --env-file "$DEPLOY_ENV" -f infra/compose.yml)
# 沿用旧文件卷的部署
compose+=(-f infra/compose.local-storage.yml)
"${compose[@]}" config --quiet
"${compose[@]}" config --images
(
  export DATABASE_URL="${UPGRADE_DATABASE_URL:?}"
  "${compose[@]}" run --rm --no-deps -e DATABASE_URL -w /app/apps/tasks workers pnpm task upgrade
)
"${compose[@]}" up -d --no-deps langwatch_nlp langevals app workers
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task system-migrations-pass
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task upgrade status --json
"${compose[@]}" exec -T app curl -fsS http://127.0.0.1:5560/readyz
"${compose[@]}" exec -T workers curl -fsS http://127.0.0.1:2999/readyz
```

升级任务读取 Prisma 登记，并在共享及每个私有 ClickHouse 上依次执行 00133、00134、00135。3.25.0 基线为 00131，上游跳过了编号 00132。00134 为 `billable_events` 设置 13 个月的删除 TTL，后台任务会物化历史数据。该表保存计费用量事件。应用回滚后，已清除的行需从备份恢复。旧 app 和 workers 全部退出后，用上面的 `system-migrations-pass` 驱动逐项目的 Trace 媒体归属回填。旧进程被强制终止时，心跳最多保留 10 分钟，过期后再运行该命令并复核 `trace:link-unowned-trace-media`。在常驻 worker 上也要观察 3.29 和 3.31 的 Trace 聚合重算进度。

LangWatchQL、SQL 工作台和依赖它们的 Dashboard、Instant Evals 需要 ClickHouse 26.8 或更新版本，以及匹配部署的受限读身份、视图与授权。3.31 可由部署密钥派生默认身份。已显式配置 LWQL 的实例沿用原凭据，涉及的 PostgreSQL 角色及视图由独立的供应流程按实际 schema、路由和权限生成。已启用这些功能的内网应验证读身份、视图和 ClickHouse 引擎。在未使用 LangWatchQL、且 PostgreSQL DDL 仅由 DBA 执行的环境，给一次性任务和 workers 的服务环境设置 `SKIP_LWQL_PROVISION=true`，跳过升级时的 LWQL 供应。沿用日常运行账号的现有权限，单次升级凭据在完成后撤下。[上游 ClickHouse 要求](../../../docs/self-hosting/deployment/kubernetes-helm.mdx#external-clickhouse)

用原有 Trace ID、一次新上报及带附件的 Trace 核对回读。验证内网 HTTP 登录与复制、Trace 搜索及完整 CSV、批量标注、模型 Max Tokens 保存和内网模型调用。回滚时停止新服务，恢复原四个服务的镜像及配置，保留扩展后的 schema；需要恢复数据时使用同一备份时点的各数据存储，并核对切换后写入。
