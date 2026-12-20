# Proof Methodology for Cogitation

**Status:** approved 2026-12-20
**Plan:** See: docs/plans/2026-12-20-proof-methodology.md

## Summary

Add a spec-driven formal verification path to the cogitation plugin. A human
approves a **spec** (properties that must hold for every input), an agent writes
the code and a **proof**, and a mechanical **checker** (Lean, Dafny, Gobra, ...)
accepts or rejects it. Where a proof exists it replaces the unit tests that
check what the code computes. A small set of **spec tests** stays, to check that
the spec says what the human meant.

Why: agents write code faster than humans can review it. Proofs move review of
*correctness* to a small, dumb, trustworthy checker. Human review moves to the
one thing a checker cannot judge: whether the spec is right.

## Goals

- A spec step in brainstorming / sketching / writing-plans that produces
  numbered, human-approved spec clauses.
- A new rigid `proving` skill: spec → failing check → code + proof → checker
  accepts with zero escape hatches → spec tests pass.
- A spec guard: agents never change an approved spec without explicit user
  sign-off, and never change a spec and its proof in the same step.
- Tool-agnostic: skills name no prover. Each project sets its tool in config.
- Reuses the existing customisation machinery (enabled / rigidity per skill).

## Non-goals

- Converting this repo's own Go or bats tests to proofs (later, separate work).
- Shipping or installing any prover. Projects bring their own toolchain.
- Proving I/O, network, DB, UI glue. Those keep tests via `tdd`.
- An enforcement hook that blocks spec edits (skill-level rule first; revisit
  if it gets violated in practice).

## Concepts

| Term | Meaning |
|---|---|
| Spec clause | One property, plain English plus a formal statement, ID'd `<topic>#S<n>`. |
| Proof | Machine-checkable argument that code satisfies one or more clauses. |
| Checker | The project's `proofs.checkCommand`. Exit 0 = accepted. |
| Escape hatch | Anything that makes the checker accept without proving: Lean `sorry`/`admit`/`axiom`, Dafny `assume`/`{:axiom}`/`{:verify false}`, Gobra `assume`/`trusted`. Counted as failure. |
| Spec test | A few concrete examples run against the code to sanity-check that the spec means what the human intended. |

## Config

New optional block in `.cogitation/config.json` (omitted = off, matching the
existing conservative defaults):

```json
"proofs": {
  "enabled": true,
  "tool": "dafny",
  "checkCommand": "dafny verify src/**/*.dfy",
  "specDir": "docs/specs",
  "escapePatterns": ["assume ", "{:axiom}", "{:verify false}"]
}
```

`escapePatterns` defaults from a per-tool preset table in the `proving` skill;
set it only to override. `proving` can still be loosened or disabled through
`workflow.skills.proving` like any other skill.

## Workflow changes

**Specs (brainstorming, sketching, writing-plans).** When proofs are enabled,
the design doc (FULL) or combo doc (MEDIUM) gains a Spec section. Clauses are
written to `docs/specs/<topic>.md` with status `approved` once the user signs
off via AskUserQuestion. Brainstorming pushes back on vague or untestable
clauses the same way it pushes back on design gaps. Plan tasks reference clause
IDs and use a `@proving` task template instead of `@tdd` where a clause applies.

**proving (new, rigid).** The cycle mirrors TDD:
1. Load the approved clause(s). Never edit them.
2. Write the formal statement / signature with no body or proof. Run checker:
   it must fail (red). Passing means the statement is vacuous; fix it.
3. Write code + proof. Run checker: accepted, and grep for escape patterns
   finds none (green).
4. Write or run spec tests (2-3 examples per clause). They must pass.
5. Refactor with checker green.
If a proof cannot be found, stop and report. Never weaken the statement to make
it go through; that is a spec change and needs the user.

**tdd.** Unchanged, still the route for anything without a provable clause.
Gains one line: when proofs are enabled and the unit has an approved clause,
route to `proving`.

**verifying.** New claim row: "Property holds" requires fresh checker output,
exit 0, zero escapes. "Tests pass" for proven code means spec tests.

**Review (requesting-review, receiving-review).** Reviewers read the spec diff
and the escape-hatch scan, not proof internals. Any spec change in a diff
without a recorded approval is a blocking finding.

**debugging.** A bug in proven code is a spec gap: the spec allowed the wrong
behaviour. Amend the spec (with sign-off) first, then re-prove.

**using-cogitation.** Routing table gains `proving`. Rigid list gains
`proving`. Red flag: "I'll tweak the spec so the proof goes through."

**cog-init / customising / config.** cog-init asks whether to enable proofs and
which tool. customising treats `proving` like `tdd` (advocate-then-yield).
config documents the `proofs` block.

**values.md.** `prove-before-claiming` lists `proving`; the pitch gains
"a checker-accepted proof shows it holds for every input, not just the examples."

**EC memory.** Store reusable lemmas and proof patterns as `type: pattern,
area: proofs`; store spec amendments as `type: decision`.

## Security considerations

No new data, endpoints or secrets. The main integrity risk is an agent
silently weakening a spec or using an escape hatch to fake a pass; addressed by
the spec guard, the escape scan, and review blocking on unapproved spec diffs.

## Decisions log

- Plugin first; this repo's own tests untouched for now. (User, 2026-12-20)
- Tool-agnostic skills; project picks tool via config. (User, 2026-12-20)
- Proofs off by default, opt-in via config. Matches existing "everything off"
  config stance; a project without a prover must not be blocked.
- Keep `tdd` rather than replace it: most code (I/O, glue) has no provable
  clause. `proving` takes precedence where one exists.
- Specs in their own files (`docs/specs/`) rather than only inside design
  docs, so the guard and review have a stable target.
- Spec guard as a skill rule, not a hook, for now (keep-it-simple).

## Implementation order

1. values.md + config skill: `proofs` block documented; bats updated.
2. `proving` skill + bats structural test.
3. Spec step: brainstorming, sketching, writing-plans (+ `@proving` template).
4. executing-plans, verifying, requesting-review, receiving-review, debugging.
5. using-cogitation routing, cog-init, customising.
6. README skills table, plugin + marketplace version bump to 0.8.0.
