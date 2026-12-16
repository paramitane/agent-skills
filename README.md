# agent-skills

面向 AI Agent 的公开可复用 Skills 合集仓库，统一遵循 [Agent Skills 规范](https://agentskills.io/specification)。

> 本仓库由原单 Skill 仓库 [`paramitane/agent-vault-skill`](https://github.com/paramitane/agent-vault-skill)（已归档）整合升级而来，用于集中维护和发布可公开复用的通用 Agent Skills。

## 已发布 Skills

| Skill | 路径 | 说明 |
|---|---|---|
| `agent-vault-shared` | [`skills/agent-vault-shared`](skills/agent-vault-shared/SKILL.md) | `agent-vault` 凭证基座：CLI 固定版本安装与校验、`discover` 权限探测、即取即用取凭姿势、缺权限走 `proposal`、收尾清理 |
| `multica-issues` | [`skills/multica-issues`](skills/multica-issues/SKILL.md) | Multica Issue 操作凭证查找规范与最小只读/写 API 姿势（依赖 `agent-vault-shared`） |

## 安装方式

### 方式一：使用 `skills` CLI

```bash
npx skills add paramitane/agent-skills
```

或仅安装指定 skill：

```bash
npx skills add paramitane/agent-skills --skill agent-vault-shared
npx skills add paramitane/agent-skills --skill multica-issues
```

### 方式二：克隆仓库并软链到 Agent Skills 目录

```bash
git clone https://github.com/paramitane/agent-skills.git ~/.local/share/paramitane-agent-skills

# 按目标运行时选择其一创建软链（示例为通用 ~/.agents/skills）：
mkdir -p ~/.agents/skills
ln -sfn ~/.local/share/paramitane-agent-skills/skills/agent-vault-shared ~/.agents/skills/agent-vault-shared
ln -sfn ~/.local/share/paramitane-agent-skills/skills/multica-issues ~/.agents/skills/multica-issues
```

Windows PowerShell（或以相同方式软链到 `~/.codex/skills`、`~/.claude/skills`）：

```powershell
git clone https://github.com/paramitane/agent-skills.git "$HOME\.local\share\paramitane-agent-skills"
New-Item -ItemType Directory -Force "$HOME\.agents\skills" | Out-Null
New-Item -ItemType SymbolicLink -Path "$HOME\.agents\skills\agent-vault-shared" -Target "$HOME\.local\share\paramitane-agent-skills\skills\agent-vault-shared"
New-Item -ItemType SymbolicLink -Path "$HOME\.agents\skills\multica-issues" -Target "$HOME\.local\share\paramitane-agent-skills\skills\multica-issues"
```

## 目录结构

```text
agent-skills/
├── README.md
├── LICENSE
├── docs/
│   └── AUTHORING.md           # 公开 Skill 编写与脱敏规范
├── scripts/
│   └── check.sh               # 结构与基础安全校验脚本
└── skills/
    └── <skill-name>/
        ├── SKILL.md
        ├── references/        # 可选：长参考资料
        ├── scripts/           # 可选：确定性辅助脚本
        └── assets/            # 可选：静态模板或样例
```

## 维护与校验

提交新 skill 或修改已有 skill 前，请先阅读 [docs/AUTHORING.md](docs/AUTHORING.md) 并运行：

```bash
bash scripts/check.sh
```
