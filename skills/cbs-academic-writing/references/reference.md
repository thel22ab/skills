# Reference: LLM Writing Antipatterns & Locked `gemini-decision` Prompts

Use this file alongside `SKILL.md` for two purposes:
1. **Writing & cleanup checklist** of LLM prose tells to avoid or rewrite.
2. **Locked `gemini-decision/decide` question specs** that MUST be used verbatim (with strict `true_description` / `false_description` criteria) so the agent cannot soften or game self-evaluation.

---

## Part 1: Bad Words, Phrases & LLM Antipatterns

### 1. Syntactic & Sentence-Level Antipatterns
- **Negative parallelism / contrastive reframing:**
  - *Avoid:* `"not just X, but Y"`, `"not merely X, but Y"`, `"not only X, but also Y"`, `"not simply X, but Y"`, `"is not about A; it is about B"`, repetitive `"Rather than X, Y"` sentence openers, `"less as X than as Y"`.
  - *Fix:* State the positive claim directly, or combine cleanly (*"mixes X with Y"*, *"moves beyond X by..."*).
- **Appositive reframing (`"X, not Y"`):**
  - *Avoid:* `"...a diagnosis, not a cure"`, `"...a mirror, not a threat"`.
- **Tacked-on `-ing` participial endings (superficial commentary):**
  - *Avoid:* `", triggering..."`, `", highlighting..."`, `", underscoring..."`, `", revealing..."`, `", extending..."`, `", marking a pivotal shift..."`, `", culminating in..."`.
  - *Fix:* Split into a clean second sentence with a concrete subject and active verb, or integrate directly.
- **Compulsive Rule of Three (triads):**
  - *Avoid:* Defaulting to neat three-item lists in every paragraph (*"institutional, ideological, and moral"*, *"fast, reliable, and secure"*). Vary between 2 items, 4 items, or concrete clauses.
- **Artificial rhetorical setup Q&A:**
  - *Avoid:* *"Why does this matter? Because..."* / *"What does this reveal? It shows..."* (genuine central research questions and quotes from primary philosophers are fine).
- **Em dashes (`—`):**
  - *Hard rule:* **Zero em dashes (`—`)**. Use commas, colons, parentheses, or periods.

### 2. Structural & Rhythmic Antipatterns
- **Formulaic signposting / announcement openers:**
  - *Avoid:* `"To understand why X..., it helps to examine Y"`, `"Applied to X, Y reveals..."`, `"Returning to..."`, `"Taken together, these points show..."`, `"The analysis first traces...; next, it examines...; finally, it explores..."`.
  - *Fix:* Start directly with the substance, or use natural first-person academic voice (*"I begin with..."*, *"From there, I examine..."*).
- **Uniform paragraph architecture (low burstiness):**
  - *Avoid:* Every paragraph having the same 4–6 medium-sentence rhythm (`topic sentence -> 2 balanced points -> tidy bridge`). Mix shorter punchy sentences with longer analytical ones.
- **Mirror-image balanced dualism:**
  - *Avoid:* Repeatedly splitting sentences down the middle with semicolons or `"Whereas X..., Y..."` seesaw clauses.
- **The "neat bow" conclusion:**
  - *Avoid:* Starting with `"Ultimately,"` / `"In conclusion,"`, listing every single concept from the essay in a 5–6 item recap sentence, and ending with a polished aphoristic slogan (*"not a threat to our throne, but a mirror..."*).
  - *Fix:* End plainly, analytically, and honestly — acknowledge unresolved tensions rather than tying everything into an artificially tidy bow.

### 3. Overrepresented Lexical Tells (Banned / Flagged Vocabulary)
- **Verbs to avoid or replace:** `delve`, `underscore`, `highlight`, `illuminate`, `navigate`, `foster`, `harness`, `bolster`, `reshape`, `grapple with`, `unravel`, `unsettle`, `sharpen`, `mirror` (used repeatedly as a verb).
  - *Prefer plain equivalents:* `show`, `explain`, `examine`, `test`, `push`, `challenge`, `use`, `rely on`.
- **Nouns / cliché metaphors to avoid:** `tapestry`, `landscape` (especially *"digital landscape"*), `realm`, `testament` (*"stands as a testament"*), `beacon`, `interplay` (overused), `trajectory`, `paradigm`, `catalyst`, `cornerstone`, `lens` (*"seen through this lens"*).
- **Adjectives / adverbs to avoid:** `pivotal`, `crucial`, `vital`, `striking`, `profound`, `profoundly`, `nuanced`, `enduring`, `seamless`, `meticulously`, `paradoxically`, `quintessential`, `symmetrical`, `decisive`.
- **Transition crutches to cut back:** `Crucially,`, `Moreover,`, `Furthermore,`, `Importantly,`, `At the same time,`, `In other words,`, `Even so,`.

### 4. Tone & Puffery Tells
- **Inflated significance:**
  - *Avoid:* `"feels so deeply unsettling"`, `"fatal flaw"`, `"striking paradox"`, `"distinct existential wound"`, `"decisive limitation"`, `"profound implications"`.
  - *Fix:* Let the argument carry its own weight (*"unsettles us"*, `"basic problem"`, `"paradox"`, `"sense of humiliation"`, `"limit"`).
- **Artificial hedging & heavy nominalizations:**
  - *Avoid:* Excessive `"Admittedly..."` / `"On the one hand... on the other hand..."` balancing and dense noun chains (*"institutional mobilization of predictive rationality"* → *"institutions try to predict..."*).

---

## Part 2: Locked `gemini-decision` (`decide`) Question Specs

> **ANTI-CHEATING RULE:** Pass these question specs **verbatim** into `call_mcp_tool(ServerName="gemini-decision", ToolName="decide")`. Only replace bracketed placeholders (`<...>`). Do **not** remove or weaken `true_description` / `false_description` criteria, and always batch all questions for the same text/files into ONE `decide` call.

### Template A — Per-Section Validation Batch

Attach all referenced PDFs for the section in `files` (or extracted course pages for 100+ page books), and provide the section draft + previous section ending / full essay budget in `text`.

```json
{
  "english_fluency_pass": {
    "type": "noul",
    "instructions": "Is the English in <SECTION_NAME> natural, clear, direct, and appropriate for a CBS Master's-level academic essay, free of stiff or noticeably AI-generated phrasing?",
    "true_description": "Reads smoothly and naturally like a strong human Master's student; varied sentence rhythm, precise terminology, no em dashes, no distracting AI clichés.",
    "false_description": "Contains stiff phrasing, repetitive sentence structures, em dashes, puffery, or noticeable LLM tells."
  },
  "english_fluency_score": {
    "type": "score",
    "instructions": "Rate the academic English fluency, naturalness, and analytical clarity of <SECTION_NAME>.",
    "levels": [
      "1 - Poor, awkward, or unnatural English unsuitable for Master's level",
      "2 - Understandable but stiff, repetitive, or heavily AI-sounding",
      "3 - Competent academic English with noticeable rough spots or formulaic phrasing",
      "4 - Strong, natural, clear Master's-level academic prose",
      "5 - Exceptional, publication-grade human academic prose"
    ]
  },
  "apa_pages_<SOURCE_KEY>": {
    "type": "noul",
    "instructions": "Do ALL APA page numbers, years, and quotes cited for <AUTHOR (YEAR)> in <SECTION_NAME> (<LIST_EXACT_PAGES_AND_QUOTES>) accurately match the printed page numbers and content in the attached <SOURCE_FILENAME>?",
    "true_description": "Every cited quote/claim appears on the exact printed page number cited and the APA publication year matches the attached file.",
    "false_description": "Any page number is off, unverified, mismatched with the printed page, or inconsistent with the publication year of the attached file."
  },
  "length_proportion_ok": {
    "type": "noul",
    "instructions": "Given the full essay target of <TOTAL_TARGET_CHARS> characters including spaces (strict max <MAX_CHARS> chars), is <SECTION_CHAR_COUNT> characters (~<SECTION_CBS_PAGES> CBS pages, target ~<SECTION_TARGET_CHARS>) an appropriate, well-proportioned length for <SECTION_NAME>?",
    "true_description": "Length fits the section's analytical weight and stays aligned with the overall character budget.",
    "false_description": "Noticeably bloated, padded, or too thin relative to the section budget and overall page limit."
  },
  "headings_removable": {
    "type": "noul",
    "instructions": "If all headings above and inside <SECTION_NAME> were deleted, would this section flow seamlessly out of the preceding paragraph without broken transitions, dangling pronouns, or meta-references to section numbers?",
    "true_description": "Reads as seamless continuous prose with headings removed; no references to section titles or numbers.",
    "false_description": "Abrupt jump when heading is removed, or contains phrases like 'In this section' or 'As discussed in Section 2'."
  },
  "section_free_of_major_llm_tells": {
    "type": "noul",
    "instructions": "Is <SECTION_NAME> free of major LLM writing antipatterns such as 'not just/only/merely X, but Y', repetitive 'Rather than...' openers, tacked-on '-ing' commentary clauses, puffery ('fatal flaw', 'striking paradox', 'deeply unsettling'), or AI buzzwords ('Crucially', 'delve', 'illuminate', 'realm', 'quintessential', 'vital')?",
    "true_description": "Clean, direct prose free of these LLM crutches (at most isolated unavoidable philosophical terms).",
    "false_description": "Contains two or more noticeable instances of negative parallelism, puffery, '-ing' tack-ons, formulaic openers, or AI buzzwords."
  }
}
```

---

### Template B — Full-Essay Read-Only Subagent Antipattern Audit Batch

Pass the complete essay text file in `files` and run ALL questions below in a **single batched `decide` call** from a strictly **read-only** subagent (`EnableWriteTools: false`, `EnableMCPTools: true`, model: `Gemini Helium (Medium)`).

Every antipattern `noul` question uses **strict detection criteria** (true = noticeably present and should be cleaned up; false = absent or natural).

```json
{
  "sounds_llm_written": {
    "type": "noul",
    "instructions": "Taken as a whole, does this essay noticeably read like it was drafted by an LLM due to accumulated stylistic antipatterns, uniform rhythm, or formulaic phrasing?",
    "true_description": "An attentive university examiner would notice accumulated AI writing tells or overly polished LLM cadence.",
    "false_description": "Reads credibly as human-authored Master's prose with natural variation and direct argumentation."
  },
  "human_voice_score": {
    "type": "score",
    "instructions": "Rate how human-sounding the essay reads overall, ignoring topic sophistication and focusing strictly on prose voice, rhythm, and absence of LLM tells.",
    "levels": [
      "0 - Heavily AI-sounding with pervasive tells",
      "1 - Clearly AI-drafted with heavy formulaic patterns",
      "2 - Mixed human/AI cadence with noticeable tells",
      "3 - Mostly human-sounding with only minor polish tells",
      "4 - Indistinguishable from a strong human MSc student's own prose"
    ]
  },
  "neg_parallelism": {
    "type": "noul",
    "instructions": "Does the essay noticeably rely on negative parallelism or contrastive reframing ('not just/only/merely/simply X, but Y', 'less as X than as Y', or repetitive 'Rather than X, Y' sentence openers)?",
    "true_description": "Appears multiple times across the essay as a noticeable rhetorical crutch.",
    "false_description": "Absent or appears only rarely and organically where required by the source argument."
  },
  "neg_parallelism_severity": {
    "type": "score",
    "instructions": "Rate the severity of negative parallelism / repetitive 'Rather than...' reframing in the essay.",
    "levels": ["0 - Absent", "1 - Minimal/natural", "2 - Moderate/noticeable", "3 - Heavy/distracting AI tell"]
  },
  "appositive_reframe": {
    "type": "noul",
    "instructions": "Does the essay noticeably rely on appositive reframings ('X, not Y' pseudo-profound contrasts)?",
    "true_description": "Repeated appositive contrasts create an artificial aphoristic cadence.",
    "false_description": "Absent or rare and natural."
  },
  "participial_tackon": {
    "type": "noul",
    "instructions": "Does the essay noticeably rely on tacked-on '-ing' participial endings offering superficial commentary (', triggering...', ', highlighting...', ', underscoring...', ', extending...', ', arguing that...', ', culminating in...')?",
    "true_description": "Multiple sentences end with dangling '-ing' commentary clauses.",
    "false_description": "Sentences end cleanly with finite verbs and natural syntax."
  },
  "participial_tackon_severity": {
    "type": "score",
    "instructions": "Rate the severity of tacked-on '-ing' participial endings.",
    "levels": ["0 - Absent", "1 - Minimal/natural", "2 - Moderate/noticeable", "3 - Heavy/distracting AI tell"]
  },
  "rule_of_three": {
    "type": "noul",
    "instructions": "Does the essay compulsively group adjectives, nouns, or clauses into tidy triads (Rule of Three)?",
    "true_description": "Triadic lists appear repetitively across most paragraphs.",
    "false_description": "List lengths vary naturally across the essay."
  },
  "rhetorical_setup_qa": {
    "type": "noul",
    "instructions": "Does the essay noticeably rely on artificial rhetorical setup questions immediately answered by the author (excluding the central research question and direct quotes from primary philosophers)?",
    "true_description": "Repeatedly uses artificial 'Why does this matter? Because...' style Q&A transitions.",
    "false_description": "Uses questions sparingly and substantively."
  },
  "em_dash_overuse": {
    "type": "noul",
    "instructions": "Does the essay contain any em dashes ('—')?",
    "true_description": "One or more em dashes appear in the text.",
    "false_description": "Zero em dashes appear anywhere in the text."
  },
  "uniform_paragraphs": {
    "type": "noul",
    "instructions": "Do the paragraphs follow an overly uniform, low-burstiness template (identical length, topic sentence -> two balanced points -> neat transitional bridge)?",
    "true_description": "Paragraph and sentence lengths feel mechanically uniform throughout.",
    "false_description": "Natural variation in sentence length, rhythm, and paragraph structure."
  },
  "balanced_dualism": {
    "type": "noul",
    "instructions": "Does the essay rely heavily on mirror-image balanced dualisms ('Whereas X..., Y...' or repeated semicolon/colon seesaw clauses)?",
    "true_description": "Noticeable repetitive seesaw rhythm across sentences.",
    "false_description": "Varied sentence structures without mechanical symmetry."
  },
  "formulaic_signposting": {
    "type": "noul",
    "instructions": "Does the essay noticeably rely on formulaic signposting or announcement sentences ('To understand X, it helps to examine Y', 'Applied to X...', 'Returning to...', 'Taken together...', rigid 'first...; next...; finally...')?",
    "true_description": "Multiple formulaic transition/announcement openers appear.",
    "false_description": "Transitions are direct, varied, and substantive."
  },
  "formulaic_signposting_severity": {
    "type": "score",
    "instructions": "Rate the severity of formulaic signposting.",
    "levels": ["0 - Absent", "1 - Minimal/natural", "2 - Moderate/noticeable", "3 - Heavy/distracting AI tell"]
  },
  "neat_bow_conclusion": {
    "type": "noul",
    "instructions": "Does the conclusion wrap up a complex problem with an overly tidy 'neat bow' (a mechanical recap list of every concept plus a polished aphoristic closing slogan)?",
    "true_description": "Conclusion feels overly neat, summary-heavy, or aphoristically wrapped up.",
    "false_description": "Conclusion closes the argument cleanly while remaining analytical and acknowledging real unresolved tensions."
  },
  "neat_bow_conclusion_severity": {
    "type": "score",
    "instructions": "Rate how 'neat-bow' / artificially tidy the conclusion feels.",
    "levels": ["0 - Grounded & natural", "1 - Slightly tidy", "2 - Noticeably formulaic recap/slogan", "3 - Heavy AI neat-bow cliché"]
  },
  "ai_buzz_verbs": {
    "type": "noul",
    "instructions": "Does the essay noticeably overuse AI-favored verbs (delve, underscore, highlight, illuminate, navigate, foster, harness, bolster, unsettle, sharpen, mirror)?",
    "true_description": "Multiple AI-favored verbs stand out across the prose.",
    "false_description": "Verbs are predominantly plain, precise, and natural."
  },
  "ai_buzz_nouns": {
    "type": "noul",
    "instructions": "Does the essay noticeably overuse AI-favored nouns or cliché metaphors (tapestry, landscape, realm, testament, beacon, paradigm, catalyst, cornerstone, lens)?",
    "true_description": "Multiple cliché nouns/metaphors appear.",
    "false_description": "Concrete, domain-appropriate nouns throughout."
  },
  "ai_buzz_adj_adv": {
    "type": "noul",
    "instructions": "Does the essay noticeably overuse AI-favored adjectives/adverbs (pivotal, crucial, vital, striking, profound, enduring, quintessential, symmetrical, paradoxically)?",
    "true_description": "Multiple inflated AI adjectives/adverbs appear.",
    "false_description": "Restrained, precise modifiers."
  },
  "transition_crutches": {
    "type": "noul",
    "instructions": "Does the essay noticeably overuse transition crutches ('Crucially,', 'Moreover,', 'Furthermore,', 'Importantly,', 'At the same time,', 'In other words,', 'Even so,')?",
    "true_description": "Repetitive reliance on formulaic sentence-initial transition adverbs.",
    "false_description": "Varied, natural logical transitions."
  },
  "inflated_significance": {
    "type": "noul",
    "instructions": "Does the essay noticeably exhibit inflated significance or puffery ('deeply unsettling', 'fatal flaw', 'striking paradox', 'distinct existential wound', 'decisive limitation')?",
    "true_description": "Multiple overstated or dramatic qualifiers manufacture artificial importance.",
    "false_description": "Measured, scholarly tone where arguments carry their own weight."
  },
  "inflated_significance_severity": {
    "type": "score",
    "instructions": "Rate the severity of inflated significance / puffery.",
    "levels": ["0 - Absent", "1 - Minimal/natural", "2 - Moderate/noticeable", "3 - Heavy/distracting AI tell"]
  },
  "hedging_and_nominalizations": {
    "type": "noul",
    "instructions": "Does the essay suffer from artificial 'on the one hand / on the other hand' hedging or heavy abstract nominalizations instead of clear, direct phrasing?",
    "true_description": "Overly hedged or clogged with abstract noun chains.",
    "false_description": "Clear, direct philosophical argumentation."
  },
  "apa_1to1_reference_consistency": {
    "type": "noul",
    "instructions": "Does every in-text APA citation have a matching entry in References (same author/year), and is every Reference entry cited in the text?",
    "true_description": "Complete 1-to-1 match with no orphan citations or unused references.",
    "false_description": "Any mismatch, missing reference, or uncited reference entry."
  },
  "full_essay_headings_removable": {
    "type": "noul",
    "instructions": "If all section and subsection headings were removed, would the entire essay read smoothly as one continuous text without broken transitions or section-number meta-references?",
    "true_description": "Seamless flow across every former heading boundary.",
    "false_description": "One or more abrupt transitions or explicit references to heading numbers/titles."
  }
}
```
