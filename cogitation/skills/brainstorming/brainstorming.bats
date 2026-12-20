#!/usr/bin/env bats
# Structural smoke test for brainstorming's spec step.
# Run from the repo root: bats cogitation/skills/brainstorming/brainstorming.bats

@test "brainstorming writes approved spec clauses when proofs are enabled" {
  run cat cogitation/skills/brainstorming/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"proofs.enabled"* ]]
  [[ "$output" == *"docs/specs/"* ]]
  [[ "$output" == *"#S1"* ]]                 # clause ID format
  [[ "$output" == *"status: approved"* ]]
  [[ "$output" == *"@proving"* ]]            # handoff mentions proving
}

@test "brainstorming asks what wrong implementation still passes a clause" {
  run cat cogitation/skills/brainstorming/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"wrong implementation"* ]]
}
