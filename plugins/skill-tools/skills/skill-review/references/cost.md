# Cost — Detailed Criteria

## Scope

Token efficiency: patterns in a skill's body that cost output tokens or context tokens per session without commensurate value. Every skill's name + description loads into every Claude Code session at startup; every body line and reference file is paid for by every session that activates the skill. Small wastes compound across a fleet of sessions.

This category is about **how a skill spends tokens** — not about where it lives (see [`convention.md`](./convention.md)) and not about body shape per se (see [`structural.md`](./structural.md) for the body↔references duplication and flat-reference-list patterns, which are body-shape concerns even though they also waste tokens).

## When This Applies

Severity tiers in scope: **Major**, **Minor**.

- **Minor** — default for every cost pattern EXCEPT script-extractable orchestration and the in-context poll loop.
- **Major** — two routes: (1) the per-pattern escalation predicates below (each combines broad reach + a body-size or chain-length threshold); silent escalation is forbidden, the reviewer must cite the predicate. (2) **Script-extractable orchestration and the in-context poll loop are Major by default** — the two cost patterns whose severity comes from the shape of the skill, or of the wait, rather than a per-pattern threshold (see their sections below). Each pairs that high default with a strict firing bar; the in-context poll loop also has a named predicate for coming back down to Minor, but script-extractable orchestration does not — once its firing bar is met it is Major with no downgrade.

## Determinism

Every finding type in this category is **judgment-bound** (`deterministic: false`). Distinguishing a sequential bash chain (no decision points between steps) from "worked examples illustrating different cases" requires judgment, and so does deciding which fields a skill actually consumes downstream.

The exception is the size half of each escalation predicate (line count, chain count, reach) — those are mechanically checkable. The size threshold is deterministic; the underlying match is judgment-bound.

---

## Cost Patterns

The remaining cost patterns are all judgment-based — paraphrased duplication and tool-cost mismatches can't be detected by regex. (Body↔references duplication moved to [`structural.md`](./structural.md) — it's about body shape, not cost mechanism. Conditional reference loading is the flat-reference pattern and also lives in `structural.md` — it's about reference-section shape.)

### Scriptable bash chains in skill body (`finding_type`: `scriptable-bash-chain`)

**Anti-pattern.** Skill body contains 3+ fenced bash blocks that string together `gh`/`curl`/`grep`/`jq`/`awk` into a sequential chain (no decision points between steps). The LLM has to re-derive these steps every session.

**Fix.** If the steps are deterministic (no judgment), put them in a shell script. The LLM calls the script once, parses the JSON output, and only handles parts requiring reasoning.

**How to spot it.** Look for sequential code blocks that read like a runbook — no decisions between them, just "run A, parse output, run B with parsed value, run C". That's a script, not skill content. Note: worked examples (one block showing the expected shape of a single call) are fine; the anti-pattern is a _chain_.

**Severity.** Minor by default. **Escalate to Major when both:** the skill is widely shared (published in a plugin/marketplace, loaded by many sessions) AND ≥3 chained bash blocks form a sequential runbook (no decision points between them). Each chained block in a high-traffic skill multiplies token cost across thousands of sessions.

**Deterministic.** No — distinguishing a sequential chain from "worked examples illustrating different cases" requires judgment about whether the steps have decision points.

### Script-extractable orchestration (whole-skill glue)

**`finding_type`: `script-extractable-orchestration`.**

**Anti-pattern.** The whole-skill generalization of the bash-chain pattern above. A skill's _dominant content_ is a fixed, deterministic pipeline — pinned queries, hardcoded IDs/values, a set sequence of tool/MCP calls, exact output templates, and mechanical format conversions (e.g. markdown→Slack) — that the LLM re-derives from prose every session instead of executing a script once. The bash-chain pattern only sees `gh`/`curl`/`jq` blocks _in the body_; this one fires when the same deterministic orchestration is spread across MCP calls and `references/` files, where the bash-chain detector structurally misses it. The tell: heavy "run _exactly_ this query", "do NOT deviate", "verified <date>" language — deterministic spec wearing a skill costume — and a payoff that is mostly gathering + formatting + posting, with genuine reasoning a thin minority.

**Fix (extract-glue — never "delete the skill").** Move the deterministic gathering/formatting/posting into a bundled `scripts/` file the skill invokes once; keep the SKILL.md as the thin layer that tells the script what to run and then handles only the genuine judgment — classification, synthesis, decisions the author could not pre-script. The recommendation is _always_ restructuring (thin skill over a bundled script), never removal: even a heavily-glue skill usually has a judgment kernel worth keeping as a skill. Describe the extraction in prose (no rewrite block — see Rewrite Policy); name which sections are the deterministic pipeline and which are the judgment kernel.

**How to spot it.** Estimate the ratio of _deterministic specification_ (fixed queries, hardcoded IDs/values, set call sequences, output templates, conversion rules) to _genuine judgment_ (fuzzy classification, natural-language synthesis/summarization, decisions contingent on content the author couldn't enumerate). Count body **and** `references/` — the glue often hides in a "data sources" reference. Fire ONLY when deterministic spec is the **dominant majority** of the skill's substantive content AND the judgment content is a thin minority. This is a ratio judgment, not a presence check.

**Severity.** **Major by default.** A skill shaped as deterministic orchestration pays its full re-derivation cost on every session — and, when run on a schedule / headless (a cron or unattended job), every single day with no human in the loop — while risking that the LLM silently varies a query that was meant to be fixed. No downgrade: once the dominance bar above is met, this finding is Major, full stop. A _single_ extractable deterministic chain inside an otherwise judgment-rich skill never meets that bar in the first place — file the `scriptable-bash-chain` finding type there instead of this one. No Critical: this is a cost/shape smell, not a correctness defect (a pipeline that produces _wrong_ output is Integrity).

**Deterministic.** No (`deterministic: false`) — estimating the glue:judgment ratio is judgment-bound.

**Guardrails (Major-by-default demands a strict firing bar — do NOT let this become a noise machine).**

- Fire on _dominance_, never on _presence_. Almost every good skill contains some deterministic glue; that is not the defect.
- Do NOT fire when the deterministic steps exist to _feed_ a genuine judgment output (classification, synthesis) that is the skill's primary product — that's a correct skill shape.
- Do NOT fire on pure-reference / pure-context skills (all project-specific facts Claude couldn't derive — dataset names, column quirks, tool IDs — and no executed sequence). Context is facts Claude needs, not a sequence Claude runs; see [`content-quality.md`](./content-quality.md) § Good Context. A skill being _all facts_ is ideal, not glue.
- Do NOT fire on small skills. The floor is <100 lines measured across the skill's _total_ substantive content — SKILL.md body **plus** `references/` — not the body alone. Glue characteristically hides in a reference file, so a 60-line body with a 200-line pinned-query reference is in scope; a genuinely small skill (body + references both tiny) is not.
- A single illustrative tool call / worked example is not orchestration.

**Boundary with Convention.** Cost owns the _token-cost mechanism_ (the LLM re-deriving a deterministic pipeline every session). Convention owns the _shape_ lens of the same smell (a skill built as an end-to-end orchestrator rather than a context block) — `orchestration-shaped-skill` in [`convention.md`](./convention.md). They are the same defect seen from two angles and share the extract-glue fix. When a skill is mostly glue end-to-end, file **both** (one per category, as the rubric does for a skill that is both mispriced and misplaced); when only a single chain is extractable from an otherwise-sound skill, file Cost alone.

### In-context poll loop

**`finding_type`: `in-context-poll-loop`.**

**Anti-pattern.** The skill waits for an external state change by spending model turns: a "sleep N, then re-check" loop, a named poll interval ("poll every 30 seconds"), or a bounded poll counter (`pending_polls`, "cap ~20 polls per phase"). Each tick is a full round-trip that re-reads the whole conversation as a cache write and leaves its result in context for the rest of the session. A 40-minute wait at 30-second ticks is 80 round-trips whose only product is "still going", and the accumulated noise compacts the session early.

**Fix.** Move the wait out of model turns. In order of preference: the tool's own blocking flag (`gh pr checks --watch`, `--wait`, a `WaitForJob`-style call); a single Bash call that loops on a probe command with `sleep` inside it; Claude Code's Monitor tool with an `until` loop, for longer waits on anything with a probe command; and — only when the state is reachable *solely* through an MCP tool — a subagent on a small, cheap model scoped to polling and reporting.

**How to spot it.** Find where the skill waits. Then ask, in order: does the tool have a blocking flag? Is there any command that observes the state and exits 0/1? If yes to either, the loop should not be model turns at all. Only if the state lives behind an MCP tool with no CLI or HTTP path is a loop justified, and then it belongs in a cheap subagent, not the main conversation. A loop inside a subagent is a partial fix, not a pass: fire at Minor when a probe command existed and the author reached for a subagent instead of a shell-side wait.

**Severity.** **Major by default** when the loop runs in the main conversation. **Minor** when it runs in a subagent but a probe command was available, or when the loop is capped at a handful of ticks. No Critical — this is cost, not correctness.

**Not this finding.** A `sleep` inside a *single* Bash call is correct and costs nothing (`for i in $(seq 1 40); do docker info && break; sleep 3; done`, `gh pr checks --watch`, a blocking watcher script). So is an interactive "repeat until the user approves" loop — that waits on a human, and a human reply is a model turn by definition. So is a retry-with-fix loop where each iteration does real work (edit, push, re-check); the defect is a tick that produces nothing.

**Deterministic.** No (`deterministic: false`) — the textual sleep-then-recheck shape is easy to match, but deciding *which* wait mechanism applies, and whether a probe command exists at all, is judgment.

**Beware the live-updates justification.** The usual defence for a foreground loop is that the user must see progress as it happens and a background agent can only return a final result. That is false on the mechanics — Monitor notifications and subagent progress both surface as they arrive — and it is the single most common reason a poll loop ends up in the main conversation. Treat it as a tell, not a reason.

**Example instance.** A deployment-watching skill mandated "Run this loop directly in the foreground conversation, NOT in a background agent. Use `sleep 30`", unbounded until the pipeline reached a terminal state, at three MCP calls per tick. A 40-minute rollout cost ~80 model turns whose only product was "still going".

### MCP result-size nudges (`num_results`, `limit`, depth) (`finding_type`: `mcp-result-size-nudge`)

**Anti-pattern.** Skill calls an MCP tool that supports a size-limiting parameter (a search tool's `num_results`; a SQL tool's row limit; a chat-read tool's message depth), but the skill doesn't tell Claude to set one. Default result sets are often large.

**Fix.** Add explicit guidance in the skill: "When calling X, set `num_results` to 5 unless you specifically need more." For tools whose defaults return large payloads on every call, this is the single biggest lever.

**How to spot it.** Identify the MCP tools the skill calls. For each, check the tool's schema (do its inputs include limit/depth/result-size params?) and check the skill's prose — does it mention a sensible default for that parameter, or leave it implicit? Not for a query whose result size is already bounded by its own aggregation or filters (e.g. a monthly `GROUP BY` per customer); only for calls whose default result set can be large.

**Severity.** Minor.

**Deterministic.** No — requires judging which tool calls in the skill are high-volume enough to warrant a size nudge.

### Field selection / projection — ask for less (`finding_type`: `field-selection`)

**Anti-pattern.** Skill calls an MCP that returns full entity payloads when only 3–4 fields are needed. Output tokens are dominated by JSON the LLM reads and then paraphrases.

**Fix.** Two-sided: (1) tell Claude to request only the fields it needs in the skill prose; (2) push the MCP server itself to support field projection (companion change in the server's repo). Either side alone helps; both together compound.

**How to spot it.** Read example tool calls in the skill. Do they ask for specific fields, or fetch defaults? If the MCP supports projection and the skill doesn't use it, flag.

**Severity.** Minor.

**Deterministic.** No — requires judging which fields the skill actually consumes downstream.

### Frontier-model instruction anti-patterns

These are body lines written to patch weaknesses an older Claude generation had. A frontier model reads them literally and pays for it at runtime — in duplicated work, extra tool calls, and verbosity. They are Cost findings because the body prose is re-read and acted on every session, so the waste is paid per run rather than once at authoring time.

#### Verification rituals (`finding_type`: `verification-ritual`)

**Anti-pattern.** A generic instruction to re-do work already done — "double-check your work," "verify twice before responding," "re-read the file to confirm," "always confirm before answering." A frontier model takes it literally and repeats the lookup.

**Fix.** Delete it. When a *specific* verification is load-bearing, state it as a named checkable step against a named source ("confirm the resource name against `main.tf` before applying") — that's project context, not a ritual.

**How to spot it.** Look for a repeat-the-check instruction with no named artefact and no named failure mode attached — the verb is generic ("verify," "double-check," "confirm") and the object is "your work" or "the answer," not a specific file, table, or claim.

**Severity.** Minor by default. **Escalate to Major when both:** the skill is widely shared AND the ritual sits on a path that makes tool or MCP calls — there it duplicates calls, not just reasoning.

**Deterministic.** No — judging whether a "verify" line is a ritual or a load-bearing check tied to a named artefact requires judgment.

**Guardrails — do NOT flag:** a verification tied to a named artefact and a named failure ("re-read the migration after the generator writes it — the generator drops a required option"); a verification the skill's own contract requires (a review skill's verify pass); idempotency checks that exist for correctness rather than reassurance.

#### Emphasis and thoroughness boosters (`finding_type`: `emphasis-inflation`)

**Anti-pattern.** Emphasis used as a booster rather than to mark a real prohibition — "be maximally thorough," "CRITICAL: YOU MUST ALWAYS…," shouty caps and bold stacked on a line that already states its own rule, or several competing markers in one body. Frontier models respond to boosted prose with verbosity and extra tool calls.

**Fix.** Delete the booster and keep the underlying rule in plain declarative form. When the rule is a real guardrail, one clear prohibition is the target form (see Content Quality's `form-mismatch`) — not emphasis stacked on top of it.

**How to spot it.** Count distinct emphasis markers (all-caps words, "CRITICAL," "YOU MUST," repeated bold or exclamation) in the body and check whether each marks a real prohibition or just restates a rule that would hold without it.

**Severity.** Minor by default. **Escalate to Major when both:** the skill is widely shared AND the body carries ≥5 distinct boosters, which compete and dilute each other.

**Deterministic.** No — counting the markers is mechanical; judging a marker as inflation rather than a real prohibition is not.

**Guardrails — do NOT flag:** a genuine prohibition stated once ("never force-push to `main`") — that is the target form, not the defect; a single `IMPORTANT:` or bolded line marking one load-bearing fact in a long body; caps that are a literal value the skill quotes (an env var, an API constant, a log level).

#### Reasoning scaffolds (`finding_type`: `reasoning-scaffold`)

**Anti-pattern.** The skill prescribes *how to think* rather than what to know — "think step by step in a scratchpad," a `<thinking>` template to fill in, a numbered reasoning procedure, "before you begin, list your assumptions." This stacks scaffolding on top of the native reasoning a frontier model already does.

**Fix.** Delete the scaffold. Keep any project-specific facts it was smuggling (what to check, which source is authoritative) as declarative context.

**How to spot it.** Look for instructions that prescribe the *shape of Claude's reasoning* rather than a fact or a decision rule — a scratchpad, a thinking template, an enumerated reasoning ritual — especially one sitting between the skill's prose and a tool or MCP call.

**Severity.** Minor by default. **Escalate to Major when** the scaffold sits between Claude and a tool call — the measured failure is the model writing the call inside its reasoning and never executing it, so this is a correctness risk, not only a cost one.

**Deterministic.** No.

**Guardrails — do NOT flag:** an *output* template (the shape of the answer the user receives) — that is a positive output contract and the target form under `form-mismatch`; a genuinely non-obvious ordering constraint with a stated reason.

**Boundary with Content Quality's `procedure-smell-with-consequence`.** Procedure smell is over-prescribed *domain steps* Claude could derive (open the tool, select the dataset). `reasoning-scaffold` is prescribed *cognition* (think step by step, fill this scratchpad). A skill can carry both; file each once in its own category.

#### Stale few-shot examples (`finding_type`: `stale-few-shot-example`)

**Anti-pattern.** A worked example that models a long reasoning chain, an exhaustive enumeration, or verbose narration — written when a weaker model needed the demonstration. A frontier model imitates the shape on requests that don't need it.

**Fix.** Trim the example to the part carrying project-specific shape (the exact query, the field names, the output contract) and drop the demonstrated deliberation.

**How to spot it.** Read each worked example and ask whether its length carries project-specific payload or carries a demonstrated *chain of thought* — the tell is narrated deliberation ("first I'll check X, then reason about Y…") rather than a terse worked artefact.

**Severity.** Minor.

**Deterministic.** No.

**Guardrails — do NOT flag:** an example whose length IS the payload (a full SQL query, a complete Terraform block, a JSON schema); an example of a failure case the skill needs to name.

---

## Severity Rollup for Cost Patterns

The per-pattern severity blocks above name each predicate explicitly. This rollup table is the canonical view; the per-pattern blocks are authoritative.

| Pattern                          | Default | Severity moves when                                                                                          |
| --------------------------------- | ------- | -------------------------------------------------------------------------------------------------------------- |
| Script-extractable orchestration | Major   | — (no downgrade; a single extractable chain in an otherwise judgment-rich skill is `scriptable-bash-chain` instead, not this finding type) |
| In-context poll loop              | Major   | Minor: the loop runs in a subagent though a probe command was available, or it is capped at a handful of ticks |
| Scriptable bash chains            | Minor   | Major: widely-shared skill AND ≥3 chained bash blocks                                                          |
| MCP result-size nudges            | Minor   | — (case-by-case only)                                                                                           |
| Field projection                  | Minor   | — (case-by-case only)                                                                                           |
| Verification rituals              | Minor   | Major: widely-shared skill AND ritual sits on a tool/MCP-call path                                              |
| Emphasis/thoroughness boosters    | Minor   | Major: widely-shared skill AND ≥5 distinct boosters in the body                                                 |
| Reasoning scaffolds               | Minor   | Major: scaffold sits between Claude and a tool call                                                             |
| Stale few-shot examples           | Minor   | — (case-by-case only)                                                                                           |

If you file a pattern at anything other than its default, cite the predicate explicitly per the escalation rule in the parent severity rubric — a silent move is not allowed in either direction.

---

## Out of Scope / False-Positive Guardrails

- **Worked examples (one bash block) are not the bash-chain pattern.** The anti-pattern is the _chain_ of 3+ blocks forming a sequential runbook.
- **Body↔references duplication is NOT a Cost finding.** Same byte saved, but it's a body-shape concern. Lives in [`structural.md`](./structural.md).
- **Flat reference list is NOT a Cost finding.** Same reasoning — body-shape concern. Lives in [`structural.md`](./structural.md).
- **A missing Response Style section is NOT a Cost finding.** Output-style guidance comes from the harness and the user's own settings, not from every skill restating it. Do not flag a skill for lacking narration guidance, and do not suggest adding a `## Response Style` section. A skill that already has one is free to keep it.
- **Tool steering / cheaper-tool selection** is too situational to live as a catalog pattern. Surface case-by-case in specific reviews, not as a Cost finding.
- **Cost-aware _guardrails_** (session-cost triggers, subagent fan-out warnings) are hook-level concerns, not per-skill review concerns. A skill that hands sequential work to a subagent is Content Quality's [`unjustified-subagent-handoff`](./content-quality.md), not a Cost finding.
- **Placement and similar-skill duplication are NOT Cost findings**, even though duplicate skills waste both context budget and engineering time. They live in [`convention.md`](./convention.md) — they're placement/structure concerns.

## Rewrite Policy

**Do not produce a suggested rewrite for Cost findings.** Point at the anti-pattern instance (line range or section name), name the lever (script extraction, `num_results` nudge, field projection, deleting a ritual/booster/scaffold, trimming an example), and let the author apply the lever. The fix is structural (extract to script, add a sentence, restructure tool prose, delete a line) — the author owns where and how. Format spec for the (unused-here) rewrite block lives in [`suggested-rewrites.md`](./suggested-rewrites.md).

## Notes for Implementers

- The escalation predicates are calibrated against fleet data — ≥3 chained bash blocks (for the bash-chain pattern) and ≥100 lines of total substantive content (for the orchestration floor) are the thresholds at which each cost mechanism compounds measurably across thousands of sessions. Don't loosen them without new evidence.
- Cost is the most likely category to grow new finding types over time (new MCP servers, new model behaviors). Each new pattern needs evidence of the cost mechanism before it lands in this rubric: either a concrete example from review, or published measurement of the mechanism on current models — the frontier-model instruction anti-patterns land on the latter. The out-of-rubric channel collects candidates with neither, for periodic review.
