#!/usr/bin/env bats
# Structural smoke test for the proving skill (spec-driven formal verification).
# Run from the repo root: bats cogitation/skills/proving/proving.bats

@test "proving skill has frontmatter, config gate, and the checker cycle" {
  run cat cogitation/skills/proving/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"name: proving"* ]]
  [[ "$output" == *"proofs.enabled"* ]]
  [[ "$output" == *"checkCommand"* ]]
  [[ "$output" == *"vacuous"* ]]            # red step: passing statement is suspect
  [[ "$output" == *"escape"* ]]             # escape-hatch scan
  [[ "$output" == *"spec test"* ]]          # spec tests remain
  [[ "$output" == *"ec_add"* ]]
}

@test "proving skill enforces the spec guard" {
  run cat cogitation/skills/proving/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"Never edit an approved spec"* ]]
  [[ "$output" == *"same step"* ]]          # never spec + proof together
  [[ "$output" == *"AskUserQuestion"* ]]    # amendment needs sign-off
}

@test "proving skill ships escape-hatch presets for lean, dafny, gobra" {
  run cat cogitation/skills/proving/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"sorry"* ]]
  [[ "$output" == *"{:verify false}"* ]]
  [[ "$output" == *"trusted"* ]]
}

@test "proving skill warns that dafny RED depends on warnings-as-errors" {
  run cat cogitation/skills/proving/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"--allow-warnings"* ]]
  [[ "$output" == *"load-bearing"* ]]       # escape scan is not optional
}

@test "proving skill covers spec strength and proof hygiene" {
  run cat cogitation/skills/proving/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"mutant"* ]]              # mutate code, spec must notice
  [[ "$output" == *"One property per lemma"* ]]
  [[ "$output" == *"opaque"* ]]
  [[ "$output" == *"--resource-limit"* ]]    # deterministic, not time-based
  [[ "$output" == *"--isolate-assertions"* ]]
  [[ "$output" == *"three repair"* ]]        # stop thrashing
}
