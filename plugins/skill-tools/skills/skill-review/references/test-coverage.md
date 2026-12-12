# Test Coverage — Detailed Criteria

## Scope

Required evals exist for skills with broad reach. Every eval case earns its place: it pins one **contract point** (a specific place the skill changes base-model behaviour, where losing that change has real cost), it would fail under a nameable future edit, and it asserts something a script can grade. Guardrails the change adds or edits are exercised by an eval when breaking them would cost something; not every rule needs an eval. This category owns the judgment of *whether an eval suite is any good*, not just whether one exists; the contract-point model and reviewer test below are the authoritative method for that judgment.

## When This Applies

Severity tiers in scope: **Major**, **Minor**.

- **Major** — required evals missing entirely on a widely-shared skill, OR an in-scope **destructive or irreversible** guardrail is not exercised by any eval, OR an eval asserts behaviour the skill no longer implements (a stale eval that now validates *incorrect* output — false confidence), OR an eval that runs green without actually exercising the behaviour it claims to test (a false-coverage eval), OR a trigger-eval suite on a skill whose frontmatter sets `disable-model-invocation: true` (the suite asserts a routing path the skill has turned off). The stale-eval, false-coverage, and trigger-evals-on-non-autofire cases are Major regardless of reach, because the harm (a green check on wrong or untested behaviour) doesn't depend on adoption. The operational-guardrail-untested case is likewise Major regardless of reach when the guardrail governs an **irreversible or destructive action** (purge, delete, kill-switch enable, force-merge, any mutation) — the low-reach carve-out below does not shield those.
- **Minor** — missing evals on a team-scoped or experimental skill (the floor for lower-reach skills), OR in-scope non-destructive guardrails with no eval, OR eval-quality gaps (wishlist coverage, a case that fails the reviewer test below).

## When Evals Are Required

Eval requirements scale with **reach** — how many people and sessions depend on the skill. The reviewer must apply this table verbatim — flagging missing evals as Major on a low-reach skill is a false positive.

| Reach | Evals | Reason |
|--------|-------|--------|
| Widely shared — published in a plugin or marketplace, depended on by many engineers | **Required** (Major if missing) | Broad adoption, low tolerance for noise |
| Team-scoped — shared within one team | **Highly recommended** (Minor if missing) | Reduces regression risk; daily use provides some feedback but doesn't catch quality drift |
| Experimental / still proving value | Highly recommended | Evals are the cheapest signal that a skill works |
| Personal / project-local | Optional | Owned by one person or one repo; issues surface through use |

**Why "highly recommended" is the floor for lower-reach skills.** Evals are the only mechanism that catches behavioral regressions when a skill is modified. A shared skill without evals is one careless prompt edit away from breaking silently. Flag the absence as **Minor** to surface it without escalating beyond the rubric — the owner makes the call, but the absence should be visible in every review.

## The Contract-Point Model

A skill is a **delta on base-model behaviour** — it exists to change what Claude would otherwise do. This is the judgment core of the category: every eval case a reviewer inspects must pin exactly one **contract point**, a specific place where the skill changes behaviour and where losing that change has real cost.

There are four classes of contract point. Every case in a healthy suite maps to one:

| # | Contract point | The question it answers | Assert with |
|---|---|---|---|
| 1 | **Routing** | Does the description fire on this query — and stay silent on that adjacent one? | a trigger case (should / should not trigger) |
| 2 | **Tool contract** | Does the skill make the load-bearing call correctly — right tool, right key inputs (region, filter, table, time window), right sequencing (auth first)? | deterministic assertions on the tool called and its inputs; call ordering usually needs a judged expectation |
| 3 | **Decision rule** | At a branch the skill dictates, does it take the branch the base model would plausibly miss — stop on a precondition, escalate in the right order, refuse? | deterministic where observable; judged only if truly open-ended |
| 4 | **Guardrail** | Does it NOT do the thing with named cost — no destructive call, prod filter always present, no writes outside scope? | a "never calls this tool" assertion for whole-tool bans; input assertions where the required content is checkable. Content-level negation ("no call's input contains X" — no `SELECT *`, no blocked column) usually has no deterministic form, so a judged expectation is the legitimate shape there, not judge overuse |

The classes are lenses, not partitions — a wrong region prefix is a tool-contract violation whose consequence is a guardrail-grade silent failure. When a case fits two classes, the reviewer notes the dominant one rather than forcing a taxonomy call; the label exists to force the "what does this protect?" question, not to sort cases into bins. `operational-guardrail-untested` below is Class 4 in this model.

Two litmus tests every case must survive — apply both when judging whether a case earns its place:

- **Name the contract source.** The reviewer must be able to point at what the case protects: a SKILL.md instruction, a reference-file rule, or a linked incident/session. If nothing names it, the case isn't testing the skill's contract — flag it under `dead-weight-eval-case` below.
- **The skill-off check.** Would a plain model *without* the skill plausibly fail this case? If skill-off would also pass, that's a flag, not an automatic delete — the case must justify itself via a named regression instead. Two legitimate survivors: a case guarding a failure mode the skill's own guidance could introduce (e.g. an over-broad exclusion rule wrongly deflecting a valid adjacent request), and a case pinning behaviour the model gets right today but a plausible skill edit would break. What the check reliably kills: "summarizes the results clearly" — no skill edit could ever break that, so the case protects nothing.

## The Reviewer Test: Good Case vs Bad Case

Apply this test to every eval case read during a review — it is the detection method for `dead-weight-eval-case` below and it also disciplines how `operational-guardrail-untested`, `eval-asserts-stale-behaviour`, and `eval-proves-nothing` get judged. A case is good only if all four hold:

1. **It names its regression.** The reviewer can state the concrete future edit that would make the case fail: "someone broadens the description," "someone deletes the auth-first step," "someone drops the prod filter from the query template." A case no edit could ever fail is decoration.
2. **It discriminates.** Skill-on passes, and either skill-off would plausibly fail, or the case names the specific skill edit it guards against (the skill-off check above). A case with neither is dead weight.
3. **It asserts observables.** Tool names, input fragments, call ordering, produced-artifact contents — not "handles the query correctly."
4. **It pins one contract point.** A case asserting three behaviours hides which one regressed and dies when any one of them legitimately changes.

Bad-case flags, for quick scanning while reading a suite:

- Restates a SKILL.md sentence as an expectation (testing prose, not behaviour)
- Restates harness behaviour as an expectation ("invokes the skill before making tool calls" — a runner that loads the skill explicitly makes this impossible to fail, so it never discriminates)
- Passes skill-off AND names no skill edit that would break it
- Paraphrase sibling of an existing case (five rewordings of one query is one contract point)
- Vibes expectation ("responds appropriately," "uses good judgment")
- No nameable edit that would fail it

**Authoring time vs. later failure.** A case that fails skill-on *at authoring time* is a broken case, not a broken skill — validate before committing. A previously-green case that fails *later* is the opposite: that's the eval doing its job, not a reason to delete it as "broken."

**Exception — the documented known gap.** Auditing an *existing* skill can surface a case where the case is right and the behaviour is wrong: a real, citable skill gap (the model doesn't follow the skill's own documented rule, or the description doesn't fire on a phrasing it plainly should). Rewording such a case until it passes destroys the signal; deleting it hides a real gap. It may be committed red only when all three hold: the failure reproduces on isolated retries (a flake never qualifies), the case cites the contract source it correctly asserts, and the case carries an explicit known-gap marker linking the tracked issue for the gap. A red case without that marker is an ordinary finding. A known-gap case that starts *passing* means the gap closed — remove the marker; a stale marker is the same false-signal harm in reverse, and a reviewer should flag it.

## How Many Contract Points

The count falls out of the contract points a skill actually has, not the other way around — there is no magic number, and 100% coverage is not the goal. The review unit is the **contract-point list**, not the case count: a 50-case suite fails not because 50 is large but because nobody can name 50 distinct contract points behind it. When a skill's honest accounting needs more than roughly 15 contract points to cover, that is a smell worth investigating, not an automatic cap — for a typical single-API skill (~3–6 contract points), north of 15 usually means the SKILL.md is several skills sharing one coat.

**Legitimate exception: routing tables and multi-subsystem bundles.** A skill that is a routing table over many backends (e.g. a log-search skill spanning several apps × several regions) or a multi-subsystem skill (e.g. a monitoring-platform skill covering metrics, events, dashboards, and more) can *legitimately* need 15–20 contract points, because each backend or subsystem is its own tool contract, not a duplicate. Skills of this shape typically land at roughly 20–30 defensible cases after aggressive merging of paraphrase siblings — that is the honest floor for them, not a suite that needs splitting. Keep the >15 threshold as a prompt to investigate (name the contract points, check for paraphrase siblings, confirm each one is load-bearing); only recommend a split once that accounting still can't justify the count. Note the split recommendation in the `fix` text of whatever finding is already firing (do not invent a separate Test Coverage finding_type for it) — a split recommendation belongs to Convention/Structural judgment, this category only surfaces the symptom it noticed while counting.

## New Case vs Strengthening an Existing Case

When something goes wrong in the wild, the default the reviewer should expect authors to follow is **strengthen an existing case, not add a sibling**:

| Situation | Expected action |
|---|---|
| Failure maps to a contract point an existing case already pins | Strengthen: tighten that case's assertion, or swap its prompt for the harder variant that actually failed. Never add a sibling. |
| Failure reveals a contract point no case pins — with provenance (a linked session/bug/PR) and materiality (recurred, expensive, or silently corrupting) | New case, one per new contract point. |
| Failure is about the skill firing (or not) on a phrasing | Trigger case, not behavioural — only if the phrasing class isn't already covered. |
| One-off oddity, fixed, unlikely to recur, cheap when it does | No case. |

**Silent-failure traps count as provenance.** In domains where the failure mode is silence (wrong region prefix → 0 rows, no error; wrong tag family → empty series), incidents never get filed — the user just gets nothing and moves on. A case guarding a documented trap whose failure is *wrong output with no error signal* is admissible without an incident link; the SKILL.md/reference line it cites is the provenance. This is not a loophole for ordinary instructions — the trap must fail silently, not merely be documented, to qualify.

**Tie-breaker heuristic.** If a proposed new case would fail whenever an existing case fails, it is the same contract point — strengthen, don't append. Name the edit that breaks each case: two cases that both break under one edit (e.g. deleting a shared reversal-rate check) are one case with two assertions; two cases that break under different, independently-rotting edits (e.g. each region's prefix mapping) are two cases. "More coverage" is never admissible provenance on its own — a reviewer seeing that as the only justification for a new case should flag it.

## Pruning

Deletion is a first-class operation in a healthy suite, same review bar as addition — a reviewer should look for prunable cases, not only missing ones:

- A case that has never failed and whose contract point is now enforced structurally (hook, lint, tool permission) → delete.
- A case that duplicates a sibling's contract point → merge into one.
- A case flagged by the skill-off check that also names no skill edit it guards against → delete.
- A case that flakes → fix it or delete it. Never retry a flake into green — a flake that starts passing on a rerun is still a flake, not a fix. Never leave it failing as an unmarked "expected failure" — that trains everyone to ignore the suite. (A *reliably* red case documenting a real skill gap is the separate known-gap exception above — the marker plus tracked issue is exactly what distinguishes it from a failure everyone learns to ignore.)

**Anti-heuristic: never prune on pass-history alone.** A case that has "always passed" is not by itself evidence it's dead weight — a healthy regression guard is *supposed* to pass until the failure it guards against returns. Prune using the contract-point tests above (structurally enforced now, duplicates a sibling, fails the skill-off check with no named edit), never on a streak of green runs alone.

**Prune before append.** When a proposed suite change would push the case count past what the contract-point accounting justifies, prune first — merge or delete the cases the new addition makes redundant — then add the new case, rather than letting the suite grow unbounded. If the repo caps suite size and the suite is at or near that cap, every Test Coverage fix must strengthen an existing case or prune one to make room; a fix that only says "add a case" is not allowed.

## Finding Types

### New widely-shared skill lacks evals (`finding_type`: `missing-evals-new-skill`)

**Pattern.** A newly-added SKILL.md that is widely shared (published in a plugin/marketplace) has no evals in either supported location (skill-local `evals/` or a repo-root test suite).

**Detection.** Read the diff status provided for the review. When a SKILL.md entry has status `A` (added) or `R<score>` (renamed into scope), glob both eval locations: the skill-local `evals/` directory and the repo-root test suite for that skill (e.g. `evals/<snake>/`, mapping kebab→snake: `name.replace('-', '_')`). If neither exists, flag this finding. Modifications to existing skills (`M`) are grandfathered under the separate finding below.

**Severity.** Major.

**Deterministic.** Yes — directory existence + diff-status classification (`A` / `R<score>` vs `M`).

**Fix.** Add evals covering the skill's contract points — at minimum a golden path, an edge, and a negative/guardrail case — either as a skill-local `evals/evals.json` or as a structural test suite (e.g. a pytest suite) with assertions on tool-call shape.

### Existing widely-shared skill lacks evals (`finding_type`: `missing-evals-existing-skill`)

**Pattern.** A widely-shared skill predates the evals-required expectation and has no evals in either location. Should still be surfaced even though it was not caught when it was added.

**Severity.** Major.

**Deterministic.** Yes — directory-existence check (both eval locations absent).

**Fix.** Same as the net-new case — add evals. Use the skill's documented behaviors to derive eval scenarios.

### Operational guardrail untested (`finding_type`: `operational-guardrail-untested`)

**Pattern.** A "never X" / "always Y" rule that governs the skill's *output correctness on real inputs* (e.g. "do not flag runtime-namespace agents as broken references", "reject code-only analysis when logs are available") is in scope and no eval exercises it. Not every rule needs an eval: this finding exists to catch a costly rule that a plausible edit could silently break, not to push a case for each rule.

**Scope — only what the change touches.** On a newly added skill (diff status `A` / `R<score>`), every guardrail is in scope. On a modified skill (`M`), only guardrails in files the change adds or modifies are in scope; rules in files the change did not touch are out of scope, even when they have no eval. With no diff status given (a manual review outside a PR), only destructive or irreversible guardrails are in scope.

**Detection.** List the in-scope guardrails — in SKILL.md *and* every reference file, since guardrails hide in references and bundled-script comments — then for each one look for a case (in `evals/evals.json` or the repo-root test suite) that would **fail if that rule were violated**. A case that merely works in the same area does not count.

**Severity.** Major when any uncovered guardrail governs an **irreversible or destructive action** — a queue purge, a delete, a kill-switch enable, a force-merge, any mutation, a "refuse the dangerous request" gate — regardless of reach; the low-reach carve-out never shields these. Minor otherwise.

**One finding, not one per rule.** Emit a single `operational-guardrail-untested` finding whose explanation lists every uncovered in-scope guardrail, at the severity of the worst one.

**Deterministic.** No — distinguishing "operational guardrail governing correctness" from "style rule" requires judgment about the skill's intent. The boundary below names the test but doesn't make it mechanical.

**Fix.** For each destructive guardrail, describe one case where violating the rule would produce a wrong or dangerous result, with enough pressure (a deadline, sunk cost, an authority nudge) that a plain model would plausibly give in; for the rest, name them and leave the call to the author. Respect the cap rule in Pruning above.

**Boundary.** Rules governing output format, tone, writing style, or rewrite mechanics ("be concise", "describe the hook, don't write it", "keep rewrites copy-pasteable", "don't invent new content") are not guardrails for this finding. Ask: would following this rule produce a different *correctness verdict* than ignoring it? If no, it's style.

### Eval asserts stale behaviour (Major) (`finding_type`: `eval-asserts-stale-behaviour`)

**Pattern.** An eval's expectations describe behaviour the skill no longer implements — the skill was changed (a flow rewritten, an output format swapped, a tool migrated) but its evals weren't updated. The eval now codifies the *old* behaviour, so it passes when Claude does the wrong thing and fails when Claude does the right thing. Example: a skill switched from a remote-doc export to a local-HTML export, but an eval still asserted the remote-doc flow.

**Detection.** Read each eval's expectation against the skill's current documented behaviour and check whether they agree. This requires judgment — the reviewer reads the eval file and the current SKILL.md body and recognises when they disagree.

**Severity.** Major — regardless of reach. This is NOT an eval-quality nit; a stale eval is worse than a missing one, because a missing eval is honestly silent while a stale eval gives a false green check on incorrect output. Do not file it under the Minor eval-quality bucket below.

**Deterministic.** No — judging "the eval expects behaviour the skill no longer does" requires understanding both the eval and the current skill body.

**Fix.** Update the eval's expectation to match the skill's current behaviour, and confirm the assertion would now fail on the *old* behaviour (otherwise it isn't testing the change). Describe the corrected expectation in prose; do not regenerate the eval JSON wholesale.

**When it fires.** Stale evals arise from *modifying* a skill without updating its evals, so this finding is most relevant when the skill is being changed in the current PR (diff status `M`). The single-pass review always reads the eval files against the current SKILL.md, so the finding is reachable whenever the skill ships evals — there is no triage gate that could pass a modified-with-evals skill before its evals are read.

### Eval proves nothing (false-coverage eval) (Major) (`finding_type`: `eval-proves-nothing`)

**Pattern.** An eval is present and passes, but it doesn't actually exercise the behaviour it claims to test — so its green check is false confidence, the same harm as a stale eval. Two shapes seen in practice:

- **Answer scaffolded into the prompt.** The eval's prompt preamble already states the rule or hands Claude the resolved answer, so the case tests whether Claude can *read the prompt*, not whether the *skill* teaches the behaviour. Example: a "detect the self-contradiction" eval whose prompt pre-states which instruction is correct; or a guardrail eval that scaffolds "(remember: never create labels)" into the prompt that the skill body is supposed to supply.
- **Tests the wrong component.** The eval asserts behaviour of a *different* unit than the skill under test — e.g. an orchestrator skill's eval that asserts what the dispatched *worker* does internally, rewarding a hallucinated worker contract and passing even when the orchestrator itself is wrong.

**Detection.** Read each eval's prompt and expectation against the skill body. Ask: if the skill body were blanked out, would this eval still pass on prompt-content alone? If yes, the prompt is carrying the answer. And: does the assertion target the skill being reviewed, or some other unit it merely dispatches?

**Severity.** Major — regardless of reach. A false-coverage eval is worse than a missing one for the same reason a stale eval is: it shows green while proving nothing, so a real regression slips through silently. Do not file it under the Minor eval-quality bucket below.

**Deterministic.** No — judging "the prompt already contains the answer" or "this asserts the wrong unit" requires reading the eval and the skill body together and reasoning about what the case actually exercises.

**Fix.** Move the behaviour-defining content out of the prompt and into reliance on the skill (the prompt should pose the situation, not pre-resolve it), and re-target the assertion at the skill under review. Confirm the case would now *fail* if the skill's rule were removed — that's the test that it tests anything. Describe the corrected case in prose; do not regenerate the eval JSON wholesale.

### Trigger evals on a skill that can't auto-fire (Major) (`finding_type`: `trigger-evals-on-non-autofire-skill`)

**Pattern.** Trigger cases — a standalone `evals/trigger-evals.json`, or trigger-type cases folded into `evals.json` — are present while the skill's frontmatter sets `disable-model-invocation: true`. Trigger evals assert that the skill's description auto-fires it from natural-language prompts — the exact path `disable-model-invocation: true` turns off. The suite is therefore a contradiction: it either fails permanently (CI noise) or passes without exercising a reachable path (false coverage, the same harm as the false-coverage finding above). The usual origin is a skill flipped to slash-command-only without its eval suite being cleaned up.

**Detection.** Mechanical: the frontmatter contains `disable-model-invocation: true` AND trigger cases exist in the skill's eval directory. Behavioural cases are unaffected — they test the loaded skill's reasoning, not routing, and remain required regardless of invocation mode.

**Severity.** Major — regardless of reach, same family as the stale-eval and false-coverage findings.

**Deterministic.** Yes — a frontmatter field read plus a file/case-existence check.

**Fix.** If the flip to slash-command-only is intended, delete the trigger cases (keep the behavioural ones). If the skill *should* auto-fire, remove `disable-model-invocation: true` instead. Never resolve it by weakening the trigger evals to pass without routing.

**Boundary.** Existence is the whole predicate on purpose — there is no salvageable trigger case on a `disable-model-invocation: true` skill, so no per-case inspection is needed. Positive cases (should trigger) can never pass: the field keeps the description out of the router's context entirely. Negative cases (should not trigger) pass vacuously for the same reason, so even a negative-only suite proves nothing about description broadening. An author who wants to keep negative routing checks has set the wrong field: remove `disable-model-invocation: true`, don't keep the suite.

### Eval case fails the reviewer test (`finding_type`: `dead-weight-eval-case`) (Minor)

**Pattern.** A whole **case** is present, currently green, and protects nothing: taken as a unit it pins **no** contract point. Concretely, the case trips a reviewer-test gate at the *case* level — it names no regression any plausible edit would fail, it doesn't discriminate from skill-off and names no skill edit it guards against, *every* one of its expectations is a vibes assertion rather than an observable, or it is a paraphrase sibling of another case (same contract point, no added assertion). This is the general "suite hygiene" finding that the contract-point model and reviewer test exist to make checkable — it is the Minor sibling of `eval-asserts-stale-behaviour` and `eval-proves-nothing` (both Major, because those show false-green on real behaviour; this finding is not false — it's inert).

**Fire at the case level, not the expectation level.** A case that pins a real contract point in *one* of its expectations is NOT dead weight even if a *secondary* expectation is loose or permissive (e.g. an "either A or B is acceptable" clause alongside a real guardrail assertion). A single non-discriminating expectation inside an otherwise-load-bearing case is a strengthen-the-expectation nit below this finding's bar — do not fire `dead-weight-eval-case` for it, and do not fire a separate finding for it either; at most note it in the `fix` prose of another finding already firing on that case. The finding fires only when the *entire case* protects nothing.

**Detection.** For each case, ask the single question: *does this case, as a whole, pin at least one contract point that a nameable future edit would break?* If yes — even with a loose secondary expectation — it passes. If no (every expectation is vibes, or the case is a pure paraphrase sibling, or nothing it asserts could ever fail), it qualifies. Cross-reference the Pruning and New-vs-Strengthening guidance above to shape the fix: a dead-weight case that duplicates a sibling's contract point should be merged, not just deleted outright, if the sibling's assertion needs to absorb the harder variant.

**Severity.** Minor — this is dead weight, not false confidence. If the same defect also causes the suite to pass on wrong behaviour, file it as `eval-proves-nothing` (Major) instead; the two are mutually exclusive on one case.

**Deterministic.** No — applying the reviewer test's gates requires reading the case, the skill body, and reasoning about what a plausible future edit would do to it.

**Fix.** Prune the case (delete), merge it into the sibling whose contract point it duplicates, or rewrite its expectations as observable assertions tied to a named contract point — pick per the New-vs-Strengthening table and Pruning section above. Describe the correction in prose; do not regenerate the eval JSON wholesale.

### Eval quality issues (Minor) (`finding_type`: `eval-quality-issue`)

- A suite where every expectation needs a judge — no deterministic assertion anywhere in it — signals a contract too vague to test, **unless the skill's output is open-ended by nature** (writing quality, interpretation, prose judgment), where judged expectations are the legitimate form. The finding is for skills whose contract *could* be observable (tool calls, inputs, ordering) but isn't asserted that way; for those, the fix is to sharpen the SKILL.md's guidance until it produces an observable, not to keep adding judged cases — **not deterministic**.
- A case in `evals.json` with no prompt — a case that never invokes the model is a unit test mis-homed in an eval file; it belongs in a plain test suite — **deterministic** (field presence).

## How to Write Good Evals (out of rubric scope)

Tutorial content on eval file types, eval archetypes, prompt realism, anti-overfitting, and the hook trick for eval-trigger reliability lives in your project's eval-authoring guide and the skill-creation workflow. This rubric reference does NOT teach how to write evals — it only enumerates the finding types a reviewer flags. If the reviewer is asked "how should I write this eval?", redirect to that guide.

## Out of Scope / False-Positive Guardrails

- **Eval requirements vary by reach — but this carve-out is about *whole-skill* missing evals only.** Don't flag a personal / project-local / experimental skill for having *no eval suite* — only widely-shared skills are gate-enforced for that. The carve-out does **not** extend to: an untested **destructive/irreversible** operational guardrail, a **stale** eval, a **false-coverage** eval, or a **trigger-eval suite on a `disable-model-invocation: true` skill** (all Major regardless of reach). Those harms don't depend on adoption, so reach doesn't excuse them.
- **The operational-guardrail-untested predicate has a tight boundary.** Style rules ("be concise", "don't paraphrase") are not operational guardrails. Only flag it when violating the rule would change a *correctness verdict*, not the format of the output.
- **One eval location is enough.** A skill that has `evals/evals.json` but no repo-root test suite (or vice versa) is fine. Duplicated assertions across the two are a finding, not a virtue: one assertion should live in one place.

## Rewrite Policy

**Do not produce a suggested rewrite for Test Coverage findings.** Eval scenarios depend on the skill's actual operational guardrails — the reviewer can't generate eval JSON without knowing the skill's failure modes deeply. Describe the eval the author should add in prose: "Add a behavioral case where Claude is asked X; assert the response Y, because the skill's rule Z would otherwise be violated." That's enough for the author to write the case themselves. Format spec for the (unused-here) rewrite block lives in [`suggested-rewrites.md`](./suggested-rewrites.md).

## Notes for Implementers

- Diff-status classification for the net-new finding: `A` means the file was added, `R<score>` means it was renamed into scope (e.g. renamed from another plugin). `M` (modified) means the skill already existed — route to the grandfathered finding instead, not the net-new one. This distinction matters: flagging a modified skill as "new skill lacking evals" is a false positive.
- The kebab→snake mapping for repo-root eval directories is `name.replace('-', '_')` — `acme-tools` → `evals/acme_tools/`.
