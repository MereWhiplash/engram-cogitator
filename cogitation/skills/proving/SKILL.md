---
name: proving
description: Use when writing code for a unit that has an approved spec clause and proofs are enabled — spec, failing check, code plus proof, checker accepts with zero escape hatches
---

# Proving

A test checks the examples you picked. A proof shows the property holds for
every input. The checker is small and mechanical: it accepts or it doesn't, so
you never have to trust whoever (or whatever) wrote the proof. What it cannot
judge is whether the spec is right. That stays with the human.

**Announce:** "I'm using the proving skill for this implementation."

## Step 0: Gate and Context

Read `.cogitation/config.json`. If `proofs.enabled` is not `true`, stop and use
**@tdd**. Otherwise note `checkCommand`, `tool`, `specDir` (default
`docs/specs`) and `escapePatterns` (or the preset below).

```
ec_search:
  query: proof pattern [area]
  type: pattern
```

Load the approved clause(s) for this unit from `{specDir}/<topic>.md`. No
approved clause means this unit is not provable yet: get one via the spec step
(@sketching / @brainstorming) or use **@tdd**.

## The Spec Guard

- **Never edit an approved spec** clause. Not to fix a typo, not to make a
  proof go through.
- Never change a spec and its proof in the same step.
- If the clause is wrong or unprovable, stop and propose an amendment with
  **AskUserQuestion**: old text, new text, why. Only after approval, update the
  clause, add an `amended: YYYY-MM-DD` line under it, and `ec_add` a decision.

## The Cycle

```
STATE → RED → PROVE → GREEN → SPEC TESTS → MUTATE → REFACTOR
```

### STATE: Formal statement

Write the formal statement of the clause (signature with `requires`/`ensures`,
theorem statement, contract) with no body or proof. Tag it with the clause ID
in a comment: `spec: <topic>#S3`.

### RED: Watch the check fail @verifying

```bash
{checkCommand}
```

It must fail because the proof or body is missing. **If it passes, the
statement is vacuous** (e.g. `ensures true`, an unsatisfiable precondition).
Fix the statement, and check it still matches the clause.

**Dafny:** a bodyless method is only a *warning*; RED fails because Dafny treats
warnings as errors by default. Never put `--allow-warnings` in `checkCommand`,
or RED silently stops working (and `assume` stops being flagged).

### PROVE: Code plus proof

Write the simplest code and the proof that it meets the statement. Search EC
for lemmas first. Don't add behaviour the clause doesn't ask for.

### GREEN: Checker accepts, zero escapes @verifying

```bash
{checkCommand}
grep -rnF -e '<pattern1>' -e '<pattern2>' <proof files>
```

Both must hold: the checker exits 0, and the escape scan finds nothing. An
escape hatch is a failure even when the checker is green. The scan is
load-bearing, not a nicety: a bug hidden behind `assume` verifies cleanly
under a lenient checker flag, and only the scan catches it.

| Tool | Escape preset |
|---|---|
| lean | `sorry`, `admit`, `axiom `, `native_decide` |
| dafny | `assume `, `{:axiom}`, `{:verify false}`, `{:extern}` |
| gobra | `assume `, `trusted` |
| other | set `escapePatterns` explicitly; no preset |

### SPEC TESTS: Check the spec means what was meant

Write 2–3 concrete example tests per clause, run with `{test_command}`. They
are not there to prove correctness (the checker did that). Each spec test is a
cheap check that the clause says what the human intended. A spec test that
fails while the checker passes means the spec is wrong: go to the spec guard.

### MUTATE: Check the spec is strong, not just true

A proof only shows the code meets the spec. The common failure is a spec that
is true but loose (checks types, ranges or one special case). Break the code
2–3 small ways (off-by-one, drop an element, return the input unchanged) and
run the checker. Each mutant must fail. A surviving mutant means the spec is
weak: go to the spec guard. (Occasionally a mutant is equivalent to the
original; note it and move on.) Revert the mutants.

### REFACTOR

Clean up code and proof. Checker stays green, escapes stay at zero.

## Proof Hygiene

- **One property per lemma.** Prefer explicit lemmas over piling up
  postconditions or relying on the solver to find facts.
- **Keep the solver's context small.** Hide bodies it doesn't need (Dafny:
  `opaque function`, `reveal` where used). Big contexts are the main source of
  slow and flaky proofs.
- **Split, don't raise limits.** A proof that needs a bigger limit wants
  smaller lemmas. Put a deterministic `--resource-limit` in `checkCommand`
  rather than relying on time limits, so brittleness fails in CI, not later.
- **Diagnose before guessing.** Dafny: `--isolate-assertions` and
  `--filter-position` to find the expensive goal; `measure-complexity` for
  flakiness. Use `--standard-libraries` lemmas (nonlinear, bitwise) before
  writing your own.
- **Repair from the exact error.** Feed the checker's message back verbatim.
  Most fixes land in the first few tries: after three repair attempts on the
  same goal, stop and report instead of thrashing.

## When Stuck

| Problem | Do |
|---|---|
| Proof won't go through | Strengthen invariants, add lemmas. Never weaken the statement. |
| Clause unprovable as written | Spec guard: propose an amendment. |
| Unit is I/O, network, UI | Not provable here. Use **@tdd** and say so. |
| Checker slow | Narrow `checkCommand` to touched files while iterating; full run before claiming. |

If no proof is found after a real attempt, stop and report. Do not reach for
an escape hatch.

## Store Patterns

```
ec_add:
  type: pattern
  area: proofs
  content: [Reusable lemma, invariant, or proof shape, and when it applies]
```

## The Rule

```
No claim that a property holds without a checker-accepted proof and zero escapes.
```
