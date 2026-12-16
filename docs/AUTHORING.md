# 公开 Skill 编写与脱敏规范

所有发布到 `paramitane/agent-skills` 的 skill 必须满足以下结构、通用性与脱敏要求。

## 1. 目录与命名约定

- 所有 skill 统一放在 `skills/<skill-name>/SKILL.md`（扁平一层目录，确保 `npx skills`、Claude Code、Codex 与下游收编工具开箱可用）。
- `<skill-name>` 与 `SKILL.md` frontmatter 中的 `name` 必须完全一致：
  - 长度 1–64 字符；
  - 仅允许小写字母 `a-z`、数字 `0-9` 和单个短横线 `-`；
  - 不能以 `-` 开头或结尾，不能出现连续 `--`；
  - 避免以 `-skill` 结尾。

## 2. Frontmatter 规范

```yaml
---
name: <skill-name>
description: 用 1–2 句话说明这个 skill 做什么以及何时触发。把核心关键词放在前半段。
compatibility: 可选，声明外部二进制、系统环境或前置 skill 依赖。
---
```

- 需要通过 `agent-vault` 取用凭证的 skill，应声明依赖 `agent-vault-shared` 基座技能，并可按约定附带：
  - `x-vault-identity`：从当前 Agent 身份 vault（`$AGENT_VAULT_VAULT`）读取的键声明；
  - `x-vault-services`：需要探测的共享服务 vault 候选清单（**仅作待试清单，不代表权限授予**）；
  - `x-vault-credentials`：约定使用的键名列表。

## 3. 公开仓库脱敏红线

**严禁**提交到本仓库的内容：

- 任何真实 API Token、PAT、Webhook URL、SSH 私钥、密码或 `.env` 文件；
- 私有内网 IP、私有 Tailscale/内网域名、内部生产域名；
- 内部服务器主机名、部署路径、数据库连接串或真实项目/workspace UUID；
- 特定个人的用户名、邮箱或内部组织账号清单。

所有示例统一使用占位符（如 `<multica-host>`、`<workspace_slug>`、`PROJ-123`、`identity-<agent-name>`）。

## 4. 发布前检查

```bash
bash scripts/check.sh
```
