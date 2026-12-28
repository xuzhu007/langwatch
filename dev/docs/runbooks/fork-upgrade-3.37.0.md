# 内网部署从 LangWatch 3.31.0 升级到 3.37.0

适用于已经完成 [#70](https://github.com/xuzhu007/langwatch/pull/70) 的内网实例（`98bc21d4f2`），目标是上游 [langwatch@v3.37.0](https://github.com/langwatch/langwatch/releases/tag/langwatch%40v3.37.0)（`78598168b5`）与本 fork 的合并版本。仍在 3.25.0 的实例先完成[上一版升级](fork-upgrade-3.31.0.md)。全新安装使用镜像的初始化流程，跳过增量 SQL。

## 变更与停机风险

| 版本   |                                              PostgreSQL | ClickHouse  | 升级任务                                                  |
| ------ | ------------------------------------------------------: | ----------- | --------------------------------------------------------- |
| 3.32.0 | 40 项，涉及账号、会话、订阅、项目密钥、注册与访问控制等 | 00136–00140 | 清除旧 OAuth 令牌、补齐队列租户标识、回填旧项目密钥摘要   |
| 3.33.0 |                                  1 项，虚拟密钥关联凭据 | —           | —                                                         |
| 3.34.0 |                              1 项，扩展虚拟密钥用途枚举 | —           | —                                                         |
| 3.35.0 |                                                       0 | —           | —                                                         |
| 3.36.0 |     15 项，涉及隐私、仪表板、私有模型、评测与组织管理等 | 00141–00144 | 两项 LangWatchQL 视图刷新标记、两项成本重算、会话声明回填 |
| 3.37.0 |                                                       0 | —           | —                                                         |

- **不可逆的数据清理**。后台步骤 `identity:clear-stored-oauth-tokens` 清空 `Account` 和 `AccountCredential` 中已存储的 OAuth access、refresh 和 ID token。依赖这些值的外部程序应先完成调整。仅切回旧镜像无法恢复这些值。
- **队列与密钥**。在 3.31 上暂停入口和定时写入并排空旧队列，确认旧 app、workers 全部退出。保留原有 `CREDENTIALS_SECRET`、`API_KEY_PEPPER`（如已设置）、登录、网关及内部服务密钥。保持对象存储路径、卷、桶和区域不变，备份同一时点的 PostgreSQL、每个 ClickHouse 路由、Redis、对象存储和配置。在备份还原环境先演练并测量锁等待和运行时间。
- **数据库锁**。57 项 PostgreSQL 迁移新增 22 张表，扩展既有表并增加索引和枚举值。包含 `PlusAddressDomain` 的初始数据及 Prisma 登记。普通建索引会阻塞写入，重点评估 `Session`、`Subscription`、`Project` 和 `GatewayRealtimeSession`。如有重复有效订阅，先由 DBA 与业务方核对，见下文。需要并发预建索引时按原迁移注释在事务外操作，先核对前置列、重复数据与索引有效性。
- **ClickHouse**。新建 `eval_results`、`trace_removals`、`coding_agent_session_declarations` 和一个物化视图，并给三张原表加列。评测结果和会话声明带保留期 TTL。沿用 fork 的单节点 Atomic 兼容和 Replicated 集群分支。

## 本次合并保留了哪些定制

以 3.31.0 上游标签为共同基线，逐项核对本 fork 的改动与 3.37.0 的实现。下列验收项也适用于在还原环境复测实际内网配置。

| 既有改动                     | 本次处理                                                                             | 上线前验收                                                       |
| ---------------------------- | ------------------------------------------------------------------------------------ | ---------------------------------------------------------------- |
| #65、#68 自定义模型          | 保留正数 Max Tokens 的保存、回显及非正值过滤，兼容上游新增请求头                     | 保存自定义模型后重新打开，调用判分模型时检查参数                 |
| #67 嵌套表单                 | Dialog 和 Drawer 使用上游提交隔离逻辑，保留本地回归用例                              | 在模型外层表单中保存弹窗，仅提交内层一次                         |
| #66 单条 Trace               | 保留 ClickHouse 单条读取关闭延迟物化的设置，保留上游时间范围处理                     | 打开旧 Trace，核对详情和汇总，重放旧事件时不触发新评测           |
| #60、#61 检索与本地化        | 保留未加引号的值中包含冒号、默认七天、本地时间和 CSV 的 UTF-8 BOM，兼容上游解析器    | 按含冒号的值查询，核对导出范围和中文列                           |
| #53、#54、#55 批量标注及导出 | 保留分批按 ID 取数、空集合跳过请求、按当前过滤条件导出                               | 空队列不拉取全量 Trace，大批量标注和过滤后导出均正确             |
| #62 自托管套餐               | 沿用自托管组织的既有套餐和成员邀请策略，保留身份验证、组织隔离和许可证校验           | 匿名查询目录得到 401，跨组织得到 403，管理员在自己组织得到 200   |
| #69、#70 内网部署            | 保留自建镜像、离线静态资源、HTTP 剪贴板降级、自托管 Trace 数量策略和内网代理精确授权 | 断开出网后登录、复制、邀请用户、调用内网模型，检查无意外公网依赖 |
| 纯 HTTP 邀请用户             | 直接使用上游时间与递增序号生成临时行 ID，沿用本地无 `crypto.randomUUID` 的回归用例   | 在非安全上下文连续添加多名成员，逐行编辑且互不影响               |

本次额外移植了上游 [#11084](https://github.com/langwatch/langwatch/pull/11084) 中适用于 3.37.0 的修复。采用 SAML 或 Entra ID 的部署需用测试用户验证首次登录，确认本次新会话可用，身份确认前的旧会话失效。Worker 积压时首次登录可能等待身份事件处理，观察身份迁移告警和反向代理超时。上游 [#11204](https://github.com/langwatch/langwatch/pull/11204) 仅更新租户隔离测试的样本时间，生产数据保留期沿用上游配置。

上游 3.37.0 对超过 250,000 个字符的单个文本值会跳过本地个人信息扫描。本分支移植了 [#11239](https://github.com/langwatch/langwatch/pull/11239) 和 [#11262](https://github.com/langwatch/langwatch/pull/11262) 等修复，分段扫描长文本，处理跨段标识符和 JSON 转义。保留 3.37 的隐私级别、识别类型和模型调用条件。修复只影响新处理的数据，历史记录和备份中的明文不会自动清除。若曾采集长文本，按组织的隐私要求另行核查。

## 接入方兼容性

- **JavaScript 探针**。服务端支持原有 SDK 2.x 的 OTLP 上报。已在同一 3.37.0 实例上验证 TypeScript SDK 2.3.0 和 3.1.0 的上报与回读。若业务仍用 OpenTelemetry JS 2.x，可保留原 SDK。升级至 [SDK 3.x](https://github.com/langwatch/langwatch/pull/9687) 时需同步迁移到 OpenTelemetry JS 3.x，并将 `@opentelemetry/api` 约束在 `>=1.10.0 <1.11.0`。
- **Scenario 连接器**。若接入过中间版本的 [fixtures 功能](../adr/230-scenario-fixtures-are-dropped.md)，请先备份连接器配置和测试数据。将 `run.fixtures` 迁到 `params`，显式传入对象或数组，移除对 `$ref` 自动填充的依赖。`fixtureTypes` 与 `fixturesDatasetId` 会被忽略并在下次保存时丢弃。使用这类输入的钩子需升级到支持对象参数的版本（TypeScript 3.1.0、Python 2.2.0 之后），用真实参数回归一次。仅使用 3.31.0 既有功能的实例没有这项中间版本配置。
- **单点登录**。自托管套餐与 SSO 连接注册有独立的检查。未配置有效许可证时，注册连接会返回 `sso_license_required`。使用内部 IdP 时按实际部署配置 `SSO_TRUSTED_IDP_ORIGINS`，仅信任经过核实的源。OIDC 发现地址必须使用 HTTPS，容器需信任内部 CA。完成域名验证后等待连接进入 `VERIFIED` 再测试登录。若回调时配置仍在更新，身份服务会拒绝这次登录，待配置稳定后重新发起。启用前保留应急管理员入口，检查回调、自动跳转和用户入组。测试环境使用的公钥和许可证不得进入生产环境。

### 内网服务间调用

- **网关和 Langy**。按 [ADR 224](../adr/224-internal-routes-answer-only-the-private-network.md)，`/api/internal` 及子路径默认要求内网地址直连。携带 `X-Forwarded-For`、`Forwarded`、`X-Real-IP` 等代理头会返回 403。把网关和 Langy 的回调指向 app 的内部服务地址，外部入口继续封闭这些路径。自定义 Pod 网段按需配置 `INTERNAL_ROUTES_EXTRA_NETWORKS`，它只扩充来源地址范围，代理头检查仍生效。
- **工作流回调**。NLP 容器的 `LANGWATCH_ENDPOINT` 必须指向实际可达的 app 根地址（仓库 Compose 为 `http://app:5560`），检查是否有旧的 `NLPGO_ENGINE_LANGWATCH_BASE_URL` 覆盖它。`BASE_HOST` 或 `NEXTAUTH_URL` 不能代替此项。验收时既要看 HTTP Agent 返回值，也要看精确匹配评测结果。地址缺失时，前者仍能成功，后者报 `LangWatchBaseURL is required`。
- **PII 评测和网关护栏**。按 [ADR 213](../adr/213-the-pii-evaluator-runs-on-the-pii-redaction-model.md)，`presidio/pii_detection` 改用专用模型，不再回退到 LangEvals。企业套餐检查和模型部署是两项前提。若在使用，先为 app、workers 配置可信的内网 `PII_REDACTION_MODEL_ENDPOINT`，用合成数据验证识别、拦截和模型不可达时的策略。不要依赖流式分块护栏阻断敏感信息。Helm 可启用 `piiRedactionModel.enabled` 并单独镜像 `langwatch/pii-redaction-model`，每副本默认申请 7 GiB 内存。本次三个主镜像不含该可选模型。Trace 的 Strict 脱敏另有路由，需单独验证。

## DBA 执行 PostgreSQL 工单

升级前，在可读取完整业务表的身份下运行[只读盘点](dba-3.37.0/preflight.sql)。返回 13 项汇总，不输出令牌值。大表计数有读取成本，建议先在还原库测量。

```bash
PGOPTIONS='-c search_path=mydb -c default_transaction_read_only=on' \
  psql -X -v ON_ERROR_STOP=1 -f dev/docs/runbooks/dba-3.37.0/preflight.sql
```

- `prisma_completed` 的 3.31 基线为 473，`prisma_unfinished` 应为 0。两项 `oauth_*` 按表统计将被清理的行数，同一账号可能出现在两表中。
- `pii_*` 覆盖未归档评测器、已启用监控及未归档网关护栏。另排查直接 API 调用、工作流和外部配置。若有依赖且专用模型未就绪，先解决再切换。
- `index_source_*` 是本次在既有表建索引涉及的表大小，单位为字节。若 `live_stripe_plan_duplicates` 非零，暂停执行，按下文核对。盘点不执行修复。

**DBA 只需执行一份增量文件**。语句可逐条审核，无存储过程、匿名代码块、动态执行或 psql 元命令。仓库的 Prisma 原始迁移保留上游版本，勿与本工单混跑。

[下载增量 SQL](dba-3.37.0/postgresql-3.31.0-to-3.37.0.sql) 和[只读验收 SQL](dba-3.37.0/verify.sql)。确认部署对应的数据库和业务 schema。示例使用仓库默认的 `mydb`，连接采用 DBA 的 psql 配置。停写后以对象所有者或等效迁移角色在一个会话执行完整增量文件，该角色还需能建临时表。

```bash
dba=dev/docs/runbooks/dba-3.37.0
PGOPTIONS='-c search_path=mydb' psql -X -v ON_ERROR_STOP=1 \
  -f "$dba/postgresql-3.31.0-to-3.37.0.sql"
PGOPTIONS='-c search_path=mydb -c default_transaction_read_only=on' \
  psql -X -v ON_ERROR_STOP=1 -f "$dba/verify.sql"
```

脚本检查 473 条已完成且未回滚的迁移、3.31 的两项校验和及未完成记录，在同一事务执行 57 项迁移、核验结构并登记 Prisma 原文件的 SHA-256。除第 09 项改用固定建索引语句外，其余 56 项沿用上游 SQL。第 30 项写入 `PlusAddressDomain` 初始数据，末尾写入 `_prisma_migrations`，两处都不能省略。失败会回滚。连接中断时先查验收结果，成功后重复执行会被基线检查拒绝。验收首行确认库名和 schema，随后 189 行 `ok` 必须全为 `t`。业务角色需继承新对象相应读写权限。

### 仅在重复有效订阅非零时处理

第 09 项只约束关联了 Stripe 的有效非分级订阅。没有重复时直接执行完整工单。有重复时，工单默认在首条业务 DDL 前中止，保留所有订阅。不要为通过检查而删除、取消订阅或修改迁移记录。

如需沿用[上游第 09 项](../../../packages/prisma-client/prisma/migrations/20261127180500_subscription_one_live_stripe_plan/migration.sql)的例外规则，停写后由 DBA 在业务 schema 只读查询。每个组织按创建时间、ID 倒序保留最新一行受唯一约束，输出只包含其余旧行的带引号 ID。结果仅供内部核对。

```sql
WITH ranked AS (
    SELECT "id", row_number() OVER (
        PARTITION BY "organizationId" ORDER BY "createdAt" DESC, "id" DESC
    ) AS priority
    FROM "Subscription"
    WHERE "status" = 'ACTIVE' AND "stripeSubscriptionId" IS NOT NULL
      AND "plan" NOT IN ('LAUNCH', 'ACCELERATE', 'LAUNCH_ANNUAL', 'ACCELERATE_ANNUAL', 'PRO', 'GROWTH')
)
SELECT count(*) AS older_rows, string_agg(quote_literal("id"), ', ' ORDER BY "id") AS older_ids
FROM ranked WHERE priority > 1;
```

业务方确认例外清单后，DBA 复制增量文件第 09 项的 `CREATE UNIQUE INDEX`，仅在这份副本的分号前追加 `AND "id" NOT IN (…)`，用完整的 `older_ids` 结果替换省略号，单独预建并复核索引。然后保持停写，原样执行完整增量文件。脚本会核对预建索引的完整条件与旧行清单，再检查索引有效性。预建索引独立提交，工单失败时它仍存在，重试前须复核。订阅冲突由业务方后续处理。

### 区分升级身份和运行身份

用两个身份分别运行[只读权限清单](dba-3.37.0/privileges.sql)，将 `mydb` 换成业务 schema。

```bash
dba=dev/docs/runbooks/dba-3.37.0
PGOPTIONS='-c search_path=mydb -c default_transaction_read_only=on' \
  psql -X -v ON_ERROR_STOP=1 -f "$dba/privileges.sql"
```

预期列出 30 行。22 张新增表、`_prisma_migrations` 和 6 张账本表共 29 行，在一次性升级后均应为 `present=true`。另有一张可选的 `_langwatch_serving_roster_override`，未使用人工确认或登记回滚时可以缺省，存在时运行身份应有 `can_select=true`。核对库名、身份和 schema，按角色审核各操作列，无需将每列都授权。缺少必需的表时先核对 schema 并查验迁移结果。

- **一次性升级身份**。复用 `<业务 schema>_upgrade_ledger`。账本结构与 3.31.0 相同，但 `pnpm task upgrade` 仍对账本执行幂等建表和补列。使用原账本属主或等效身份，检查账本 schema 的 `schema_create`、已有表的 `owner_rights` 及读写权限。若只有 DBA 可以执行 DDL，由 DBA 使用此身份运行一次性任务。业务 schema 的 57 项变更由前述工单完成。
- **日常运行身份**。业务库和账本均已升级到本镜像要求的版本、所有 ClickHouse 路由已就绪、关闭自动 LWQL 配置的还原库实测中，API 和 worker 仅用业务和账本的访问及读写权限即可启动、上报和回读 Trace，未授予两套 schema 的 CREATE 或属主权限，`_prisma_migrations` 只读。保留原有对象和序列的必要权限，确认 DBA 新建的表已向运行身份授权。首次安装、账本不完整、路由落后或需要补迁移时，先执行一次性升级任务并确认完成。

## 打包和内网配置

三个应用镜像中主镜像供 app、workers 和一次性任务共用。选用已演练的镜像，或在目标架构的构建机从源码打包。

### 导入已验证的镜像

从同一次成功的 `Upgrade rehearsal` 下载三个 `*-self-hosted-3.37.0` 制品（Linux amd64，保留 7 天）。可在联网机运行以下命令，也可分别解压到以制品名命名的三个子目录。核对 PR 提交与构建运行页显示的完整提交号，保留来源和校验文件，整目录带入内网。

```bash
set -euo pipefail
gh run download "${RUN_ID:?}" -R xuzhu007/langwatch -p '*-self-hosted-3.37.0' -D fork-images
```

如网络限制单文件大小，成功的离线演练还提供 4 个 LangEvals 分卷，保留 1 天。可改用下面的命令，在干净目录中从同一运行下载并复原原始镜像。分卷过期后仍可在 7 天保留期内下载完整制品。

```bash
set -euo pipefail
download_fork_artifact() {
  gh run download "${RUN_ID:?}" -R xuzhu007/langwatch -n "$1" -D "fork-images/$2"
}
for service in langwatch langwatch_nlp; do
  artifact="$service-self-hosted-3.37.0"
  download_fork_artifact "$artifact" "$artifact"
done
target=langevals-self-hosted-3.37.0
for part in 1 2 3 4; do
  download_fork_artifact "langevals-3.37.0-part-$part" "$target"
done
(
  cd "fork-images/$target"
  archive=langevals-3.37.0.tar.gz
  cat "$archive".part{1,2,3,4} > "$archive"
  sha256sum -c SHA256SUMS
  rm -- "$archive".part{1,2,3,4}
)
```

在内网主机的仓库根目录或 DBA 交付包根目录执行。将 `EXPECTED_COMMIT` 设为已核准的 40 位构建提交号。第一条命令只核对三个归档及来源，第二条命令再次核验后导入并检查标签。导入可能覆盖同名标签，上线前保留原镜像和配置。导入脚本不会启动服务或执行迁移。

```bash
set -euo pipefail
loader=dev/scripts/upgrade-rehearsal/load-fork-images.sh
bash "$loader" --verify-only fork-images "${EXPECTED_COMMIT:?}"
bash "$loader" fork-images "$EXPECTED_COMMIT"
```

### 从源码打包

在目标架构的联网构建机上启用 Docker BuildKit，检出核准的提交，用干净的工作目录在仓库根目录执行。LangEvals 仅在构建时挂载 `uv`。Compose 和 Helm 的默认启动方式不变。若自行覆盖了启动命令并调用 `uv run`，请改用镜像内已加入 `PATH` 的 `python`（`/usr/src/app/.venv/bin/python`）。

```bash
set -euo pipefail
rev=$(git rev-parse HEAD)
docker build -f infra/docker/Dockerfile --build-arg LANGWATCH_BUILD_COMMIT="$rev" \
  -t langwatch-fork:3.37.0 .
docker build -f infra/docker/Dockerfile.go-services --target nlp --build-arg VERSION="3.37.0-$rev" \
  -t langwatch-fork-langwatch_nlp:3.37.0 .
docker build -f infra/docker/Dockerfile.langevals -t langwatch-fork-langevals:3.37.0 .
docker save langwatch-fork:3.37.0 langwatch-fork-langwatch_nlp:3.37.0 \
  langwatch-fork-langevals:3.37.0 | gzip > langwatch-fork-3.37.0.tar.gz
sha256sum langwatch-fork-3.37.0.tar.gz > SHA256SUMS
```

将归档及校验文件带入内网，在目标机执行 `sha256sum -c SHA256SUMS` 和 `docker load -i langwatch-fork-3.37.0.tar.gz`。复用原有数据服务。新装仓库 Compose 时还需预装 `postgres:16`、`redis:alpine` 和 `langwatch/clickhouse-serverless:0.4.0` 或对应内网镜像。构建机已装齐镜像时可执行 `bash dev/scripts/upgrade-rehearsal/compose-offline-smoke.sh` 在独立项目、独立卷、无外网的网络中做合成数据验证。

使用内网 Helm 仓库时，从本提交的 `charts/langwatch` 重新打包，更新本地 ClickHouse 子 Chart 依赖。Keeper 初始化容器复用 `clickhouse.image.repository` 和 `tag`，不再单独拉取公网 BusyBox。可对照仓库的 `charts/langwatch/tests/values-private-registry.yaml` 核查启用的组件、钩子和初始化容器，按实际仓库替换镜像名、版本和拉取凭据。三份应用镜像不含可选服务或 Helm 所有依赖。

保留生产配置，将下列增量合入现有环境。仓库 Compose 读取根目录 `.env` 及可选的 `platform/app/.env`。单独传 `--env-file` 用于 Compose 插值，仍需确保运行时变量注入对应服务。外接数据库和 Redis 时保留生产覆盖文件，确认其中覆盖了基础 Compose 的服务地址。仅在使用纯 HTTP 入口时设置 `DISABLE_HTTPS_HEADERS=true`。按实际入口配置 `BASE_HOST` 和 `NEXTAUTH_URL`。

```dotenv
LANGWATCH_IMAGE=langwatch-fork:3.37.0
LANGWATCH_NLP_IMAGE=langwatch-fork-langwatch_nlp:3.37.0
LANGEVALS_IMAGE=langwatch-fork-langevals:3.37.0
LANGWATCH_PULL_POLICY=never
LANGWATCH_NLP_PULL_POLICY=never
LANGEVALS_PULL_POLICY=never
IS_SAAS=false
LANGWATCH_CONNECT_DISABLED=true
DISABLE_USAGE_STATS=true
BLOCK_LOCAL_HTTP_CALLS=true
```

- NLP 在 `ENVIRONMENT=production` 等部署环境强制开启出站限制。向 app、workers 和 NLP 注入同一非空 `LANGWATCH_NLP_INTERNAL_SECRET`。启用私有模型端点时按上游配置分发验证公钥，NLP 容器不应持有签名私钥。
- **内网模型**。给 app、workers 和 NLP 的 `ALLOWED_PROXY_HOSTS` 都填入模型地址中的主机名，多个主机用逗号分隔。例如，模型地址为 `https://models.example.internal:8443/v1` 时填写 `models.example.internal`，省略协议、端口和路径。只写 `主机:端口` 可能导致保存供应商成功，随后由 NLP 发起的模型调用被拒绝。用「测试连接」确认模型网关实际返回成功。使用专用域名，在防火墙或网络策略层限制目标端口，保留 `BLOCK_LOCAL_HTTP_CALLS=true`。
- **工作流和评测**。NLP 的 HTTP 和代码节点还支持按 `主机:端口` 放行，代码节点可访问 `LANGWATCH_ENDPOINT`。同一主机的无端口授权适用于所有端口。Compose 的 LangEvals 单独使用 `LANGEVALS_ALLOWED_PROXY_HOSTS`，只填逗号分隔的主机名。Helm 对应 `langevals.security.allowedProxyHosts`。元数据地址始终禁止。
- **内部评测模型**。保留 Helm 的 `langevals.security.blockLocalHTTPCalls=true` 和独立白名单。需要评测的域名应在 LangEvals 另行放行，不能只配 NLP。OpenAI 兼容评测请求向 LiteLLM 传递含供应商的全名，例如 `openai/team/judge`，模型网关接收 `team/judge`。规则评测通过后，还要用启用了工具调用的实际模型验证对话评测及未授权地址拒绝。未收录的模型回退到评测器默认令牌上限，无法定价时费用为空。离线环境默认设置 `TLDEXTRACT_CACHE_TIMEOUT=0.1`，下载超时后使用随包后缀表。此设置保留已有配置，网络隔离仍依赖出站策略。
- 使用 LangWatchQL、SQL 工作台和依赖它们的仪表板或即时评测时，需 [ClickHouse 26.8+](../../../docs/self-hosting/deployment/kubernetes-helm.mdx#external-clickhouse) 及匹配的受限身份、视图和授权。外接 ClickHouse 时，确认每个节点的 `custom_settings_prefixes` 包含 `custom_`。按[上游权限说明](../../../docs/self-hosting/deployment/docker-compose.mdx)由 DBA 审核创建用户、角色、命名集合以及 PostgreSQL 角色的权限。切换前用实际只读身份验证查询和项目隔离。[自托管默认开放已发布功能](../../../docs/self-hosting/deployment/kubernetes-helm.mdx)，先确认业务是否依赖这些查询。若未使用这些功能且业务库 DDL 由 DBA 管理，给一次性任务和 workers 设置 `SKIP_LWQL_PROVISION=true`。仓库默认 ClickHouse 0.4.0 内置 25.10.2.65，验证范围为常规自托管功能。
- `SKIP_LWQL_PROVISION=true` 或 `1` 同时跳过启动时的 LWQL 配置和 worker 每五分钟触发的自动修复，避免用日常账号执行 DDL。已由 DBA 配好的环境仍可执行项目键映射回填。此开关不跳过 Prisma、升级账本或 ClickHouse Goose 迁移。

### ClickHouse 镜像选择

应用升级不强制切换到 `langwatch/clickhouse-serverless:0.7.0`。先在每条路由的各个节点执行 `SELECT version();`，并核对实际镜像和功能。`0.x` 是 LangWatch 镜像版本，`25.x`、`26.x` 是 ClickHouse 内核版本。

| 当前部署                                                       | 3.37.0 的选择                                                                                                                                                                                             |
| -------------------------------------------------------------- | --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------- |
| [仓库 Compose](../../../infra/compose.yml)                     | 默认 `langwatch/clickhouse-serverless:0.4.0`，内核 `25.10.2.65`。仅用常规采集、查询时可沿用。启用 LangWatchQL 相关功能前需要升级内核并配置权限。                                                          |
| [Helm 托管](../../../charts/clickhouse-serverless/values.yaml) | 子 Chart 默认镜像从 3.31.0 的 `0.5.0` 更新到 `0.6.0`，两者的内核均为 `26.8.36.3`，满足 LangWatchQL 的版本条件。                                                                                           |
| 内网外接 ClickHouse                                            | [上游支持 25.8 及以上](../../../docs/self-hosting/deployment/kubernetes-helm.mdx#external-clickhouse)。LangWatchQL 要求 26.8 及以上。能执行全部迁移且权限、隔离和查询校验通过时，可以继续使用现有发行版。 |

[官方镜像 0.7.0](https://github.com/langwatch/langwatch/releases/tag/clickhouse-serverless-image%40v0.7.0) 与 `0.6.0` 内核相同，默认 `async_insert_busy_timeout_ms` 从 1000 降至 200，修复了冷存储启用时新数据优先写热盘的问题。新增的 `CLICKHOUSE_SQL_ACCESS_STORAGE` 默认关闭，不随本工单开启。需要这些改进时，单独在备份还原出的数据卷上验证写入延迟、合并压力、权限和重启，按固定版本与摘要同步至内网。回退内核时恢复原版一致性快照，避免用旧内核直接打开已升级的生产数据目录。

无论是否换镜像，仍需对共享库及各私有路由执行 Goose `00136–00144`，逐库通过 [72 项验收](dba-3.37.0/clickhouse-verify.sql)。

### ClickHouse 并发与回填

在目标节点查询 `SELECT value FROM system.server_settings WHERE name = 'max_concurrent_queries'`。同时核对用户配额、其他业务和代理的限制。在 app、workers 和迁移任务的环境中，按每个节点实际可用的上限设置 `CLICKHOUSE_SERVER_MAX_CONCURRENT_QUERIES`。用 `CLICKHOUSE_CLIENT_REPLICAS` 指明同时连接的进程总数，计入扩容和升级时的峰值。单节点保持 `CLICKHOUSE_SERVER_NODES=1`。只有连接确实分摊到多个节点时才提高节点数。

例如单节点上限为 50、4 个进程各使用 1 个客户端时，预留 30% 后自动计算为每个客户端 8 个连接。显式设置的 `CLICKHOUSE_MAX_OPEN_CONNECTIONS` 会覆盖这个值。旧配置若已指定，需一并核对。上述数字仅用于说明计算方式。

大规模回填时如果持续出现 ClickHouse 错误 202（`TOO_MANY_SIMULTANEOUS_QUERIES`），先检查服务器配额、各进程连接数和其他并发作业，再安排错峰或下调连接上限。不要直接增加 worker 数量。恢复后核对升级账本、失败队列和实际写入结果。

### 密钥和删除操作的上线检查

- ClickHouse 受限身份使用上游的 `password_sha256_hex` 格式。显式配置 `LWQL_CLICKHOUSE_PASSWORD` 时，使用密钥管理系统生成的独立高熵随机值。限制对配置文件、渲染产物和数据库账号定义的读取，禁止使用个人密码。自动派生模式要保留原密钥，确保升级任务、API 和 worker 一致。
- API Key 验证缓存使用完整 token 的 SHA-256 摘要匹配请求。限制对 Redis、PostgreSQL 和备份的访问。在还原库验证有效密钥能上报、改错任意字符被拒绝、撤销后再次调用被拒绝。不要将令牌或缓存内容粘贴到工单。
- **永久删除**。3.37.0 在队列仍有迟到写入时，删除请求结束后可能又写入数据。此风险涉及永久删除及个人数据擦除。排空相关写入、延迟重试和离线采集缓冲后再操作，按租户核验各存储中是否仍有内容。对有强制擦除要求的环境，先验证迟到写入及重试场景，再开放该功能。上游后续修复 [#11132](https://github.com/langwatch/langwatch/pull/11132) 和 [#11212](https://github.com/langwatch/langwatch/pull/11212) 涉及多个模块的事件处理，未包含在本次正式版同步中。

## 分阶段切换和回退

以下 Bash 例子假设原数据服务正在运行，旧 app 与 workers 已停机，DBA 验收通过。使用原项目名与生产覆盖文件。仅沿用旧 `langwatch_objects` 文件卷的部署添加 `infra/compose.local-storage.yml`。一次性升级连接 `UPGRADE_DATABASE_URL` 通过安全渠道注入，指向已验收的业务 schema。

```bash
set -euo pipefail
compose=(docker compose --project-directory . -p "${PROJECT_NAME:?}" --env-file .env -f infra/compose.yml)
# 若原来使用该卷，取消下一行注释
# compose+=(-f infra/compose.local-storage.yml)
"${compose[@]}" config --quiet
"${compose[@]}" config --images
(
  export DATABASE_URL="${UPGRADE_DATABASE_URL:?}"
  "${compose[@]}" run --rm --no-deps -e DATABASE_URL -w /app/apps/tasks workers pnpm task upgrade plan --json
  "${compose[@]}" run --rm --no-deps -e DATABASE_URL -w /app/apps/tasks workers pnpm task upgrade
)
"${compose[@]}" up -d --no-deps langwatch_nlp langevals app workers
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task system-migrations-pass
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task upgrade status --json
"${compose[@]}" exec -T app curl -fsS http://127.0.0.1:5560/readyz
"${compose[@]}" exec -T workers curl -fsS http://127.0.0.1:2999/readyz
```

升级任务按发布顺序在共享库及每个私有路由执行原版 [Goose SQL](../../../packages/clickhouse-migrations/migrations)，升级身份需要相应 ClickHouse DDL 权限。若由 DBA 执行，请由 DBA 使用受控凭据运行同一镜像的升级任务，保持 Goose、各路由及升级账本一致。随后在**每个业务库**执行[只读 ClickHouse 验收](dba-3.37.0/clickhouse-verify.sql)，每库 72 行 `ok` 全为 `1`。

观察两个阻塞步骤和六个后台步骤，检查 `upgrade status --json`、迁移日志和租户状态。旧服务异常退出时，心跳过期前部分步骤会等待旧写入者退出，待过期后重跑 `system-migrations-pass`。

大实例或缺少历史账本的实例可能触发更早版本的回填。先启动新 workers 并确认能消费队列，再执行 `system-migrations-pass`。队列超过限额时，任务会暂停读取下一批租户。核对 Redis、PostgreSQL 和 ClickHouse 容量以及队列消耗速度。若有 `held` 或 `parked`，检查等待条件或错误，处理后重跑同一命令并复查。不要手工修改账本或仅凭进程就绪判断迁移完成。

如果账本里仍有 3.29 的 `organization:list-member-facts`，按最大组织的有效成员数估算回填时间。新版按 500 条读取和发送成员，worker 对同一组织的历史成员事件每次最多合写 100 条。旧版本发出的消息仍沿用原来的批量设置。切换前应在原版本排空队列，保留 Redis 数据和升级账本。看到队列积压时先确认积压量持续下降，避免重复启动回填或清空 Redis。

单个组织可能超过后台任务每轮 15 分钟的执行时限。组织内分批回填时，任务在发送下一批前等待队列腾出空间，将已发送的组织和用户位置保存到原账本的 `report.afterOrganizationId`。以 `!member-v1:` 开头的值表示组织内进度，整页完成后仍记录普通组织 ID。中断后用同版本 worker 续跑，保留队列并核对进度前移。不要把中间值当成组织 ID，也不要手工更改。若需回退到不识别该进度的旧镜像，先让新版完成这一步或按备份整体恢复。

恢复后的 `report.listed` 只统计本轮发出的成员数。异常退出时，尚未保存进度的一批可能再次发送。队列排空后按组织、用户核对有效成员和映射结果。直接查 ClickHouse 的 `event_log` 时，合并前可能读到重复的物理行，需按幂等键核对 `lw.organization.member_listed`，不要用原始行数判定业务重复。停写前已完成该步骤的实例无需重新发起这次回填。

如果旧账本还需执行 `nurturing:replay-organization-members`，这一步会读取已存的成员事件，重建后台成员视图。每批最多并发写入 8 条，每条都检查并复查账号是否已擦除。预留 PostgreSQL 连接和写入容量，按最大组织的历史事件量预演。若同一组织反复超时，先排查数据库延迟、锁等待和连接池占用，再重试。上一阶段的组织内游标不适用于这一步。

### 核查定时任务积压

缺少历史账本的实例回填大量成员后，首轮异常检测可能超过一分钟。升级账本、事件队列与定时任务分别核查。在业务 schema 执行以下只读查询，间隔几分钟比较最早待处理时间和条数。

```sql
SELECT "processName", status, count(*) AS jobs,
       min("createdAt") AS oldest, max("leasedUntil") AS last_lease
FROM "ProcessManagerOutbox"
WHERE "processName" IN ('systemMigrationPass', 'anomalyDetection')
  AND status IN ('pending', 'dead')
GROUP BY "processName", status
ORDER BY "processName", status;
```

`systemMigrationPass` 是唤醒迁移的任务，`anomalyDetection` 是独立的速率检查。发现 `dead` 时核对对应时段的 worker 日志、后续调度结果和升级账本。若停机日志提示等待任务结束超时，重启后观察租约接管及积压下降。持续增长时检查 Redis 延迟、worker 负载和活跃标识数量。不要删除队列记录或手改账本来清除告警。

### 可选的旧写入者确认

已有 3.31 账本通常无需人工确认。若旧实例首次补录账本，或账本记录过回滚到不支持写入者登记的版本，部分后台任务会额外等待 30 分钟。优先等待宽限期结束，此时无需额外建表。

若必须提前确认，先由 DBA 在一次性升级后用账本属主执行[可选建表 SQL](dba-3.37.0/roster-override.sql)。该文件也只使用普通 SQL，需要临时表权限。按实际角色调整文件末尾的授权示例，确保运行身份在表创建时就能读取，再复查 `privileges.sql`。脚本不写确认记录，独立于 57 项业务迁移。两个命令 `upgrade old-writers-gone` 和 `upgrade pre-roster-rollback` 即使已建表也会执行幂等 DDL，只能由 DBA 使用一次性升级身份运行。后者只用于实际回滚到不支持写入者登记的版本，会重新打开部分迁移，正常发版不要执行。

下面的命令假设 DBA 已接入目标库，并在工单副本中核对了业务 schema 和角色。将 `mydb` 替换为实际值。

```bash
PGOPTIONS='-c search_path=mydb' psql -X -v ON_ERROR_STOP=1 -f "$dba/roster-override.sql"
```

只有逐一核实所有环境、节点和定时任务中的旧写入者均已退出且不会重启后，才可执行以下确认。它不会代替在线进程的版本检查。后续回填和状态检查恢复使用日常身份。

```bash
(
  export DATABASE_URL="${UPGRADE_DATABASE_URL:?}"
  "${compose[@]}" run --rm --no-deps -e DATABASE_URL -w /app/apps/tasks workers pnpm task upgrade old-writers-gone
)
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task system-migrations-pass
"${compose[@]}" run --rm --no-deps -w /app/apps/tasks workers pnpm task upgrade status --json
```

### 上线前验收

断开浏览器公网访问，打开 HTTP Agent 的请求体和工作流的 Python 编辑器，确认能编辑、保存和执行。Monaco 按需从同源 `/assets/monaco-<版本>/vs/` 加载脚本、样式和 Worker。反向代理须原样转发这些子目录，避免将静态资源重写成登录页。代码自动补全另需配置可访问的模型。

在测试项目启用 Essential 脱敏，确认没有针对测试邮箱的例外规则。在超过 250,000 个字符的合成输入首尾各放一个以 `@example.org` 结尾的完整邮箱，分别用纯文本和 JSON 上报。回读 Trace 时检查两处均为 `[EMAIL_ADDRESS]`、没有原邮箱、JSON 仍能解析。记录大报文下的采集延迟和队列长度，确认代理的请求大小限制允许测试报文通过。

检查旧 API Key 上报、新旧 Trace 回读、附件、内网模型调用、HTTP 登录和复制、搜索与 CSV、批量标注、模型 Max Tokens 读写后再放开流量。

回退时停流并停止新版 app、workers，恢复原来三个镜像与配置，保留兼容扩展的 schema，先校验旧数据与新写入的回读。若要恢复已清理的令牌、成本或 TTL 已删除的数据，按同一时点恢复对应存储并对账切换后新增数据。不要手动删除 Prisma 或 Goose 记录来强制重跑。
