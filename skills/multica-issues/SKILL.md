---
name: multica-issues
description: Multica Issue 操作凭证规范与最小 API 读写姿势。当 Agent 需要读取、检索、创建、更新或评论 Multica issue，或需要确定应从哪个 agent-vault 及键名取用 MULTICA_PAT 与 MULTICA_BASE_URL 时使用。依赖 agent-vault-shared 基座技能。
compatibility: 需要前置技能 agent-vault-shared、agent-vault CLI（v0.39.1）、curl（以及可选 python3 / jq 解析 JSON）。Windows 环境须在 WSL 内运行 agent-vault。
x-vault-identity:
  credential: MULTICA_PAT
  vault: $AGENT_VAULT_VAULT
x-vault-services:        # 待试清单，非权限声明——实际权限以 agent-vault vault discover 输出为准
  - comm
x-vault-credentials:
  - MULTICA_PAT
  - MULTICA_BASE_URL
---

# Multica Issues（凭证规范与最小 API 姿势）

## 目的

定义 Agent 操作 Multica Issue 时的**统一 `agent-vault` 凭证查找规范**与**最小只读 / 写 HTTP API 调用姿势**，确保每个 Agent 使用自己独立的身份凭证留痕、不猜键名、不写死密文、不踩 `workspace_slug` 等常见 API 坑。

> 本 skill 不重复定义 `agent-vault` CLI 安装、环境变量注入、权限探测与清理规范——执行前须先遵循同仓库的 [`agent-vault-shared`](../agent-vault-shared/SKILL.md)。

## 输入

1. **前置基座环境**（来自 `agent-vault-shared` 第 0 步）：
   - `AGENT_VAULT_ADDR`、`AGENT_VAULT_TOKEN`、`AGENT_VAULT_VAULT` 三个变量已注入或载入；
   - `agent-vault` CLI 可执行。
2. **任务上下文**：
   - 目标 `workspace_slug`（除非所选实例/环境有显式 `MULTICA_WORKSPACE` 兜底）；
   - 若任务涉及非默认 Multica 实例，需提供实例标识 `<INSTANCE>` 或显式的 `<vault>/<KEY>` 声明；
   - 若为写操作（建单、改单、评论），需明确操作意图与目标 issue / project。

## 凭证查找规范

### 1. 标准键名约定

| 键名 | 归属 Vault | 说明 |
|---|---|---|
| `MULTICA_PAT` | **当前 Agent 身份 vault（`$AGENT_VAULT_VAULT`）** | 当前 Agent 专属的 Multica PAT。每个 Agent 持有独立 PAT，确保操作留痕归因到该 Agent |
| `MULTICA_BASE_URL` | 共享业务 vault（默认探测 `comm`），或 `$AGENT_VAULT_VAULT` 覆盖 | Multica 实例根地址，无末尾斜杠（例如 `https://multica.example.com`） |
| `MULTICA_WORKSPACE` | 可选（`$AGENT_VAULT_VAULT` 或共享 vault） | 默认 `workspace_slug` 兜底；多 workspace 场景不建议依赖隐式默认值 |

### 2. 多实例扩展命名

同一环境需要对接多个 Multica 实例时，统一使用**全大写实例后缀 `<INSTANCE>`** 成对命名：

- `MULTICA_PAT_<INSTANCE>`（存于 `$AGENT_VAULT_VAULT`，例如 `MULTICA_PAT_PROD`、`MULTICA_PAT_STAGING`）
- `MULTICA_BASE_URL_<INSTANCE>`（存于共享业务 vault 如 `comm`，或 `$AGENT_VAULT_VAULT`）
- `MULTICA_WORKSPACE_<INSTANCE>`（可选）

**铁律**：`PAT` 与 `BASE_URL` 必须匹配**同一个 `<INSTANCE>`**，严禁把默认 `MULTICA_PAT` 与 `MULTICA_BASE_URL_<INSTANCE>` 交叉混用。

### 3. 查找与优先级规则（严禁猜测）

每次执行前，按以下顺序确定 `<pat_vault>/<PAT_KEY>` 与 `<url_vault>/<URL_KEY>`，并以 `agent-vault vault discover` 为唯一事实来源：

1. **任务显式声明优先**：若调用方（`PROMPT.md`、`cron.toml`、用户指令或引用方 skill）已显式给出 `<vault>/<KEY>`，直接按指定位置探测并取用，不自行回退。
2. **取 `MULTICA_PAT`（必须走 Agent 独立身份）**：
   - 执行 `agent-vault vault discover --vault "$AGENT_VAULT_VAULT"`；
   - 默认实例取 `$AGENT_VAULT_VAULT` 下的 `MULTICA_PAT`；多实例时按任务指定的 `<INSTANCE>` 取 `MULTICA_PAT_<INSTANCE>`；
   - 若 `discover` 发现多个 `MULTICA_PAT_*` 而任务未说明目标实例，**立即停下向用户确认**；
   - 若 `$AGENT_VAULT_VAULT` 缺少所需 `MULTICA_PAT`，**禁止读取其他 Agent 的身份 vault**，应按第 4 节发起 `proposal create` 申请配发。仅当任务明确授权使用共享兜底凭证时，才可探测指定共享 vault。
3. **取 `MULTICA_BASE_URL`**：
   - 若任务或环境变量已明确指定目标 URL，直接使用；
   - 否则先在 `$AGENT_VAULT_VAULT` 中检查是否有实例覆盖键（`MULTICA_BASE_URL` 或 `MULTICA_BASE_URL_<INSTANCE>`），没有则探测共享业务 vault（如 `agent-vault vault discover --vault comm`）获取对应键；
   - 均不存在或无权读取时，停下报错或发 proposal，**不要猜测域名**。

### 4. 缺键或无权时的申请姿势

```bash
# 为当前 Agent 申请独立的 MULTICA_PAT
agent-vault vault proposal create --vault "$AGENT_VAULT_VAULT" \
  --credential "MULTICA_PAT=当前 Agent 访问 Multica API 的专属 PAT" \
  --message "需要在 Multica 操作 issue（目标 workspace: <workspace_slug>）"

# 若缺共享业务 vault 中的 MULTICA_BASE_URL 权限
agent-vault vault proposal create --vault "<shared-vault>" \
  --credential "MULTICA_BASE_URL=Multica 实例地址读取权限" \
  --message "需要读取 Multica API 入口地址"
```

## 工作流程

### 1. 前置检查与权限探测

```bash
export PATH="$HOME/.local/bin:$PATH"
[ -z "${AGENT_VAULT_ADDR:-}${AGENT_VAULT_TOKEN:-}${AGENT_VAULT_VAULT:-}" ] && [ -r ~/.agent-vault/agent.env ] && { set -a; . ~/.agent-vault/agent.env; set +a; }

agent-vault vault discover --vault "$AGENT_VAULT_VAULT"
agent-vault vault discover --vault comm   # 或任务声明的共享服务 vault
```

### 2. 即取即用与只读探测

先执行一次轻量只读请求确认凭证、实例地址与 `workspace_slug` 均有效：

```bash
BASE_URL=$(agent-vault vault credential get MULTICA_BASE_URL --vault comm)

curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL%/}/api/issues?workspace_slug=<workspace_slug>&limit=5"
```

> 若在 WSL / 多行脚本中反复调用，可将 `BASE_URL` 保存在当前子 shell 变量中（它不是密文），但 **`MULTICA_PAT` 必须只在单条命令的子 shell `$(...)` 中即时注入**，不要长期 `export MULTICA_PAT=...`。

### 3. 最小 API 读写姿势

所有 `/api/issues*` 与 `/api/projects*` 请求必须满足两条公共契约：
- 认证头：`Authorization: Bearer <MULTICA_PAT>`
- **Workspace 必传方式**：必须放在 **URL query string**（`?workspace_slug=<slug>` 或 `?workspace_id=<uuid>`）或 **HTTP Header**（`X-Workspace-Slug: <slug>` / `X-Workspace-ID: <uuid>`）。**不要只放 JSON body**，否则服务端返回 `400 Bad Request: workspace_id or workspace_slug is required`。

常用端点速查（字段与响应细节见 [`references/api-basics.md`](references/api-basics.md)）：

| 操作 | 方法与路径 | 说明 |
|---|---|---|
| 列出可访问 workspace | `GET /api/workspaces` | 用于核对可访问的 `slug` 与 `id` |
| 列出 / 检索 issue | `GET /api/issues?workspace_slug=<slug>` / `GET /api/issues/search?workspace_slug=<slug>&q=<kw>` | 检索目标单 |
| 读取 issue 详情 | `GET /api/issues/<ISSUE-KEY-OR-UUID>?workspace_slug=<slug>` | `<ISSUE-KEY>` 如 `PROJ-123` 或 UUID，返回含 `id` 与 `revision` |
| 读取评论列表 | `GET /api/issues/<issue-uuid>/comments?workspace_slug=<slug>` | 获取已有讨论上下文 |
| 列出项目 | `GET /api/projects?workspace_slug=<slug>` | 建单前获取目标 `project_id` |
| 创建 issue | `POST /api/issues?workspace_slug=<slug>` | JSON body 至少含 `title`（及按需 `description`、`project_id`、`status`、`priority`） |
| 更新 issue | `PUT /api/issues/<issue-uuid>?workspace_slug=<slug>` | **注意是 `PUT` 而非 `PATCH`**；建议携带 `expected_revision` |
| 发表评论 | `POST /api/issues/<issue-uuid>/comments?workspace_slug=<slug>` | JSON body 为 `{"content": "..."}` |

### 4. 关闭 issue 的固定流程（评论原因 + 关状态）

关闭任何 issue 前必须先留评论说明原因，再做状态变更，保证 issue 历史可追溯：

1. **评论**：`POST /api/issues/<issue-uuid>/comments?workspace_slug=<slug>`，body 为 `{"content": "关闭原因…"}`（含谁要求关闭、为什么）
2. **关状态**：`PUT /api/issues/<issue-uuid>?workspace_slug=<slug>`，body 为 `{"status": "done", "expected_revision": <当前值>}`（更新一律 PUT 不用 PATCH）
3. **注意 revision 陷阱**：第 1 步评论会使 revision +1，若先取了 revision 再评论，PUT 会 409 `revision_conflict`——评论后重新 GET 取最新 revision 再 PUT
4. 无痕关闭（不留评论直接改状态）禁止

## 检查项

- [ ] 已执行 `agent-vault vault discover --vault "$AGENT_VAULT_VAULT"` 并确认使用的是当前 Agent 自己的 `MULTICA_PAT`
- [ ] `PAT` 与 `BASE_URL` 属于同一个目标实例（单实例默认键成对，或多实例同后缀 `<INSTANCE>` 成对）
- [ ] `workspace_slug` 已通过 query string 或 `X-Workspace-Slug` header 传递，而非仅放在 JSON body
- [ ] 更新 issue 使用的是 `PUT` 且未绕过 API 直接改库
- [ ] `MULTICA_PAT` 未落盘、未长期留在环境变量、未出现在任何日志或回复中

## 边界

- **一律禁止**：
  - 跨读取或借用其他 Agent 身份 vault 中的 `MULTICA_PAT`；
  - 将 `MULTICA_PAT` 写入文件、脚本、Git 提交、issue 评论或会话回复，或使用 `curl -v` 暴露 `Authorization` 头；
  - 绕过应用层 API 直接通过 SQL/数据库写入 issue 或评论（会跳过审计日志、通知和 `revision` 递增）；
  - 在未确认目标实例与 `workspace_slug` 的前提下执行创建、更新或评论等写操作。
- **必须先问人**：
  - `$AGENT_VAULT_VAULT` 中存在多个 `MULTICA_PAT_*` 而任务未指定实例；
  - 需要为当前 Agent 新增 `MULTICA_PAT` 或申请未声明的共享 vault 访问权。
