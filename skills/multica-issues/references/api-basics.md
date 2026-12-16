# Multica Issue API 最小操作参考

本文档补充 `SKILL.md` 中常用只读与写操作的请求体示例和常见报错定位。全部示例使用占位符：

- `<BASE_URL>`：从 vault 取得的 `MULTICA_BASE_URL`（无末尾斜杠）
- `<VAULT_PAT>`：通常为 `"$AGENT_VAULT_VAULT"`，键名 `MULTICA_PAT`（或多实例 `MULTICA_PAT_<INSTANCE>`）
- `<workspace_slug>`：目标 workspace slug

## 1. 读取 Workspace 与 Project

```bash
# 列出当前 PAT 有权限访问的 workspace
curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL}/api/workspaces"

# 列出目标 workspace 下的项目（用于获取 project_id）
curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL}/api/projects?workspace_slug=<workspace_slug>"
```

## 2. 读取 Issue 与评论

```bash
# 按 identifier（如 PROJ-123）或 UUID 查询单个 issue
curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL}/api/issues/<ISSUE-KEY-OR-UUID>?workspace_slug=<workspace_slug>"

# 关键词搜索
curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL}/api/issues/search?workspace_slug=<workspace_slug>&q=<keyword>"

# 读取某条 issue 的评论（使用 issue UUID）
curl -fsSL \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  "${BASE_URL}/api/issues/<issue-uuid>/comments?workspace_slug=<workspace_slug>"
```

## 3. 创建 Issue

```bash
curl -fsSL -X POST \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  -H "Content-Type: application/json" \
  -d '{
    "title": "<issue-title>",
    "description": "<markdown-description>",
    "project_id": "<project-uuid>",
    "priority": "medium"
  }' \
  "${BASE_URL}/api/issues?workspace_slug=<workspace_slug>"
```

常用可选字段（以目标实例 schema 为准）：`status`、`assignee_type`、`assignee_id`、`parent_issue_id`、`start_date`、`due_date`、`label_ids`。

## 4. 更新 Issue（`PUT`）

更新端点为 `PUT /api/issues/<issue-uuid>?workspace_slug=<workspace_slug>`（不是 `PATCH`）。建议先 `GET` 拿到当前 `revision` 并作为 `expected_revision` 传入：

```bash
curl -fsSL -X PUT \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  -H "Content-Type: application/json" \
  -d '{
    "status": "in_progress",
    "expected_revision": 1
  }' \
  "${BASE_URL}/api/issues/<issue-uuid>?workspace_slug=<workspace_slug>"
```

## 5. 发表评论

```bash
curl -fsSL -X POST \
  -H "Authorization: Bearer $(agent-vault vault credential get MULTICA_PAT --vault "$AGENT_VAULT_VAULT")" \
  -H "Content-Type: application/json" \
  -d '{"content": "<markdown-comment>"}' \
  "${BASE_URL}/api/issues/<issue-uuid>/comments?workspace_slug=<workspace_slug>"
```

## 6. 常见错误排查

| 报错 / 现象 | 常见原因 | 处理方式 |
|---|---|---|
| `400 Bad Request: workspace_id or workspace_slug is required` | 把 `workspace_slug` 放进了 JSON body 而未放进 query 或 header | 改为在 URL 加 `?workspace_slug=<slug>` 或加请求头 `X-Workspace-Slug: <slug>` |
| `401 Unauthorized` | `MULTICA_PAT` 失效、未激活，或 `PAT` 与 `BASE_URL` 不属于同一个实例 | 核对 `MULTICA_PAT*` 与 `MULTICA_BASE_URL*` 是否同一实例后缀；必要时向管理员申请重新签发 PAT |
| `403 Forbidden` / 看不到目标 workspace | 当前 Agent 的 PAT 未加入目标 workspace 或私有项目 | 请人类管理员将对应 Agent 账号加入该 workspace / project |
| `405 Method Not Allowed`（更新 issue 时） | 误用了 `PATCH` | 改用 `PUT /api/issues/<issue-uuid>?workspace_slug=<slug>` |
| `agent-vault` 报 `does not have access to vault` 或缺键 | 当前 `$AGENT_VAULT_VAULT` 未配置 `MULTICA_PAT` 或无共享 vault 权限 | 不得改用他人 vault，发起 `agent-vault vault proposal create` 等待审批 |
