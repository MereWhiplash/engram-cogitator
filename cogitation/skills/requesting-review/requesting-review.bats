#!/usr/bin/env bats
# Structural smoke test for the requesting-review skill.
# Run from the repo root: bats cogitation/skills/requesting-review/requesting-review.bats

@test "requesting-review blocks unapproved spec changes and checks escapes" {
  run cat cogitation/skills/requesting-review/SKILL.md
  [ "$status" -eq 0 ]
  [[ "$output" == *"docs/specs/"* ]]
  [[ "$output" == *"blocking"* ]]
  [[ "$output" == *"escape"* ]]
}
