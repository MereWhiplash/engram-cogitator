#!/usr/bin/env bats
# Structural smoke test for the executing-plans skill.
# Run from the repo root: bats cogitation/skills/executing-plans/executing-plans.bats

@test "executing-plans routes @proving tasks and keeps the spec guard in subagent prompts" {
  run cat cogitation/skills/executing-plans/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"@proving"* ]]
  [[ "$output" == *"Never edit an approved spec"* ]]
}
