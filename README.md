# Agent Skills

Personal collection of reusable skills for AI coding and writing agents (Antigravity, Codex, Claude Code, Cursor, etc.).

## Structure

```text
agent-skills/
├── README.md
└── skills/
    ├── cbs-academic-writing/
    │   ├── SKILL.md
    │   └── references/
    │       └── reference.md
    └── dagensbar-testflight-release/
        ├── SKILL.md
        ├── agents/
        │   └── openai.yaml
        └── scripts/
            └── release.sh
```

## Included Skills

| Skill | Description | Optional / External Dependencies |
| --- | --- | --- |
| [`cbs-academic-writing`](skills/cbs-academic-writing/SKILL.md) | End-to-end academic essay workflow (CBS MSc standard): PDF page verification, APA 7th citations, CBS `.docx` formatting, per-section validation, and a strict read-only LLM antipattern audit using locked prompts in [`reference.md`](skills/cbs-academic-writing/references/reference.md). | [`gemini-decision-mcp`](https://github.com/thel22ab/gemini-decision-mcp) (for calibrated `decide` / `check` verification) |
| [`dagensbar-testflight-release`](skills/dagensbar-testflight-release/SKILL.md) | Automated iOS TestFlight build, archive, signing verification, upload, App Store Connect processing check, `whatsNew` release notes, and internal beta-group verification. | Xcode, XcodeGen, App Store Connect API `.p8` key + env vars (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_TEAM_ID`) |

## Installation

### Global (Antigravity / Gemini)
```bash
git clone https://github.com/thel22ab/agent-skills.git
cp -R agent-skills/skills/* ~/.gemini/config/skills/
```

### Single skill (or workspace-local)
```bash
mkdir -p .agents/skills
cp -R agent-skills/skills/cbs-academic-writing .agents/skills/
```

### Optional: `gemini-decision` MCP server
The `cbs-academic-writing` skill uses [`gemini-decision-mcp`](https://github.com/thel22ab/gemini-decision-mcp) for calibrated per-section checks and the final read-only LLM antipattern audit. If it is not installed, the skill instructs the agent to notify the user and offer to install it.

## Security Note
No secrets, API keys, or `.p8` certificates are stored in this repository. For `dagensbar-testflight-release`, personal App Store Connect identifiers (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_TEAM_ID`) have been removed from the public script and must be supplied via environment variables.
