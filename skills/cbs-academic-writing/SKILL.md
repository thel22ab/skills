---
name: cbs-academic-writing
description: >-
  Write, format, verify, and self-review academic exam essays and papers
  (CBS MSc standard) with APA 7th edition citations, verified PDF page numbers,
  CBS Word templates (.docx), per-section gemini-decision validation, and a
  strict read-only LLM antipattern audit. Use when drafting, editing,
  formatting, or reviewing university essays, home assignments, or exam papers.
---

# CBS Academic Writing & Verification Guide

A disciplined workflow for drafting, verifying, formatting, and self-reviewing university essays (especially CBS MSc exam essays) using exact PDF page verification, `gemini-decision`, and a strict LLM antipattern audit.

Always read [references/reference.md](./references/reference.md) before running any `gemini-decision` check or final self-review. It contains the full banned/flagged word & pattern catalog and the **exact locked `decide` question prompts** that must be used verbatim so verification is never softened.

---

## 0. Prerequisite Check: `gemini-decision` MCP Server

This workflow uses the **`gemini-decision` MCP server** (`decide` / `check`) for calibrated per-section verification and the final read-only LLM antipattern audit.

- **Before starting Step 4 (or at the start of a new writing task), check whether `gemini-decision` is available in your active MCP tools.**
- **If `gemini-decision` is NOT installed or connected:**
  1. Explicitly call this out to the user right away.
  2. Share the public GitHub repository: https://github.com/thel22ab/gemini-decision-mcp (supports Google Gemini `gemini-decision-2`, Azure Foundry `Decision-1.1`, OpenAI, OpenRouter, and System One endpoints).
  3. Let the user know **you can clone, install, and register it in their MCP configuration (`mcp_config.json`) for them** if they want — and ask whether they would like you to install it now or continue without decision-model verification.

---

## 1. Collaboration & Workflow Rules

1. **Ask with nuances when blocked or unsure:** If requirements, sources, structure choices, or tools present ambiguity or errors, stop and present the concrete options and trade-offs clearly so the user can make an informed decision.
2. **Give live progress updates:** After completing each section or major phase, report briefly in chat:
   - *(a)* What was just completed and the exact `gemini-decision` results (probabilities/scores and any fixes made).
   - *(b)* What the next step is.
3. **Never overwrite the user's manual edits:** When working with a live `.docx` file the user may also edit in Word, always read the latest file before patching paragraphs rather than regenerating from stale local copies.

---

## 2. Source & Page-Number Verification (Before Writing)

Before drafting any section that cites course readings:
- Extract text and **actual printed page numbers** from every referenced PDF (`pdfplumber` or `pdftotext`). Never assume PDF page index equals printed page number.
- Check whether a PDF is an **Advance online / OnlineFirst** version (e.g., printed pages `1–16` vs. final print issue `363–378`). Match both the APA year and page numbers in-text and in the References list to the exact PDF being used.
- Only cite page numbers that have been directly verified in the PDF or a verified source.

---

## 3. Writing, Length & Formatting Standards

- **Length budgeting (CBS standard):** 1 CBS standard page = **2,275 characters including spaces** (body text excluding cover, TOC, references, and AI declaration). Set a per-section character budget before writing and measure exact character counts programmatically after each section (aiming safely under the limit, e.g., ~21,500–22,200 chars for a 10-page max).
- **Removable headings:** Use numbered headings for drafting clarity, but write every transition so the essay reads as seamless continuous prose if all headings are later deleted. Never write *"As discussed in Section 2..."* or start a paragraph after a heading with a pronoun referring back to the heading title.
- **APA 7th edition:** Maintain strict 1-to-1 consistency between every in-text citation and the References list, with verified page numbers for direct quotes and specific arguments.
- **Typography & prose rules:**
  - **Zero em dashes (`—`)** anywhere in the essay. Use commas, colons, parentheses, or periods instead.
  - **Curly typographic quotation marks** (`“` / `”` and `‘` / `’`) everywhere — zero straight quotes (`"` or `'`).
  - **All quoted spans italicized** (`*“...”*`) in body prose.
  - **1.5 line spacing** and **justified alignment** on all body paragraphs (keep headings, cover, TOC, back cover, and APA references left-aligned so URLs/DOIs do not stretch awkwardly).
- **CBS Word Template (`.docx`):**
  - If the user does not already have a CBS Word template locally, let them know you can download it for them from the official CBS design portal: https://design.cbs.dk/en/templates-for-word-and-powerpoint/
  - Keep the CBS template's embedded fonts, cover page (`Cover-Text`, `Cover-Date`, `Cover-Title`, `Cover-Subtitle`), TOC field (enable `<w:updateFields w:val="true"/>` in `word/settings.xml`), and back cover (`Back-Text`).
  - Use CBS native paragraph primitives: `Heading 1` and `Heading 2` (do **not** add manual number prefixes if the template auto-numbers them), `Normal` (1.5 line spacing, justified, CBS font preserved), `Reference Heading`, and `Reference Text` (1.5 line spacing).
  - Verify programmatically after saving: `0` em dashes, `0` straight quotes, exact body character count.

---

## 4. Per-Section Verification with `gemini-decision`

After drafting **each section**, run a **single batched `decide` call** via `gemini-decision` (never multiple separate `check` calls over the same files):
- **Context (`text`):** Include the section draft, the preceding section's closing paragraph (or full outline), and the exact character count vs. section/total budget.
- **Attachments (`files`):** Attach the actual referenced PDFs for that section. *(For very large books of 100+ pages, extract and attach only the relevant course pages as a text file so token limits are not exceeded.)*
- **Questions:** Use **Template A** in [references/reference.md](./references/reference.md) verbatim — do not soften criteria.
- **Handling flags:**
  - If an APA page-number check returns `false` or low confidence, inspect the PDF directly with `pdfplumber` to check whether it is a genuine citation error (fix immediately and re-run) or a PDF OCR/watermark artifact (verify exact printed page & verbatim quote and report transparently).
  - If fluency, length, or heading-removability fails, revise the section and re-validate before moving on.

---

## 5. Final Self-Review: Read-Only LLM Antipattern Audit & Cleanup

Once the full essay is drafted:
1. **Run a strictly read-only audit subagent** (`EnableWriteTools: false`, `EnableMCPTools: true`, recommended model: `Gemini Helium (Medium)`).
2. Instruct the subagent to read the complete essay and [references/reference.md](./references/reference.md), then execute **Template B** (the locked full-essay antipattern `decide` batch) verbatim in a single forward pass.
3. Require the subagent to return:
   - A sorted table of exact `probability_pct` and `score` values for every antipattern plus `sounds_llm_written` and `human_voice_score`.
   - 2–4 verbatim quotes from the essay for every antipattern flagged at `probability_pct >= 50%` or `score >= 1.5`.
4. **Surgical rewrite & re-check:**
   - Rewrite every flagged passage directly in the latest `.docx` (using the replacement patterns in [references/reference.md](./references/reference.md)) without losing verified quotes, APA page numbers, curly italicized quotes, or CBS formatting.
   - Re-run the flagged questions from **Template B** via `gemini-decision/decide` to confirm all flagged antipatterns drop to `false` (`< 50%`) while academic quality and heading-free flow remain high.
