# Agent Skills

Personal collection of reusable skills for AI coding and writing agents (Antigravity, Codex, Claude Code, Cursor, etc.).

## Structure

```text
skills/
├── README.md
└── skills/
    ├── cbs-academic-writing/
    │   ├── SKILL.md
    │   └── references/
    │       └── reference.md
    ├── dagensbar-testflight-release/
    │   ├── SKILL.md
    │   ├── agents/
    │   │   └── openai.yaml
    │   └── scripts/
    │       └── release.sh
    ├── illustrate/
    │   └── SKILL.md
    └── socratic-tutor/
        └── SKILL.md
```

## Included Skills

| Skill | Description | Optional / External Dependencies |
| --- | --- | --- |
| [`cbs-academic-writing`](skills/cbs-academic-writing/SKILL.md) | End-to-end academic essay workflow (CBS MSc standard): PDF page verification, APA 7th citations, CBS `.docx` formatting, per-section validation, and a strict read-only LLM antipattern audit using locked prompts in [`reference.md`](skills/cbs-academic-writing/references/reference.md). | [`gemini-decision-mcp`](https://github.com/thel22ab/gemini-decision-mcp) (for calibrated `decide` / `check` verification) |
| [`dagensbar-testflight-release`](skills/dagensbar-testflight-release/SKILL.md) | Automated iOS TestFlight build, archive, signing verification, upload, App Store Connect processing check, `whatsNew` release notes, and internal beta-group verification. | Xcode, XcodeGen, App Store Connect API `.p8` key + env vars (`ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_TEAM_ID`) |
| [`illustrate`](skills/illustrate/SKILL.md) | Crisp, human-readable HTML/SVG diagrams and visuals with zero parasitic text, strict editorial budgets, and mandatory dark/light visual QA. | None |
| [`socratic-tutor`](skills/socratic-tutor/SKILL.md) | Structured Socratic tutoring to mastery with diagnostic placement, skill map (levels 0–5), spaced review, and final assessment. Adapted from [`janestreet/agent_skills`](https://github.com/janestreet/agent_skills/tree/master/socratic-tutor) (MIT). | None |
