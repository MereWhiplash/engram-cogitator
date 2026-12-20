#!/usr/bin/env bats
# Structural smoke test for writing-plans' proving task template.
# Run from the repo root: bats cogitation/skills/writing-plans/writing-plans.bats

@test "writing-plans has a proving task template keyed to spec clauses" {
  run cat cogitation/skills/writing-plans/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"@proving"* ]]
  [[ "$output" == *"checkCommand"* ]]
  [[ "$output" == *"Spec:"* ]]
  [[ "$output" == *"zero escapes"* ]]
}
