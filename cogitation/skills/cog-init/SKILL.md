---
name: cog-init
description: Use when setting up a project for cogitation for the first time, or the user says "set up cogitation", "init", or "configure this project"
---

# Initialize Cogitation

First-time setup for a project. Creates the foundation for memory-enhanced workflows.

**Announce:** "I'm using the init skill to set up cogitation for this project."

## The Flow

```
Verify EC → Check Existing → Scaffold → Configure → Store
```

## Step 1: Verify EC Connection

Test that Engram Cogitator is running:

```
ec_search: test connection
```

**If EC unavailable:** Stop. Cogitation requires EC.

> "EC connection failed. Please ensure engram-cogitator is running. See: https://github.com/MereWhiplash/engram-cogitator"

## Step 2: Check for Existing Context

Search for prior initialization:

```
ec_search: project config
ec_search: cogitation initialized
```

**If found:** Ask before reinitializing.

```json
{
  "questions": [{
    "question": "This project already has cogitation context. What would you like to do?",
    "header": "Existing",
    "options": [
      { "label": "Keep existing", "description": "Exit without changes" },
      { "label": "Reconfigure", "description": "Update settings, keep memories" },
      { "label": "Fresh start", "description": "Clear all and reinitialize" }
    ],
    "multiSelect": false
  }]
}
```

## Step 3: Scaffold Directories

Create standard directories if they don't exist:

```bash
mkdir -p docs/designs docs/plans docs/sketches
```

If proofs get enabled in Step 6b, also `mkdir -p docs/specs`.

## Step 4: Detect Project Stack

Analyze the project to suggest defaults:

```bash
ls -la
```

Look for:
- `package.json` → Node/npm/pnpm/bun
- `go.mod` → Go
- `Cargo.toml` → Rust
- `pyproject.toml` / `requirements.txt` → Python
- `Makefile` → Make-based

## Step 5: Configure Commands

**Use AskUserQuestion** to confirm/customize commands:

```json
{
  "questions": [
    {
      "question": "What command runs your tests?",
      "header": "Test",
      "options": [
        { "label": "[detected]", "description": "Based on project files" },
        { "label": "pnpm test", "description": "pnpm package manager" },
        { "label": "npm test", "description": "npm package manager" },
        { "label": "go test ./...", "description": "Go testing" }
      ],
      "multiSelect": false
    },
    {
      "question": "What command checks types/lints?",
      "header": "Lint",
      "options": [
        { "label": "[detected]", "description": "Based on project files" },
        { "label": "pnpm lint", "description": "ESLint via pnpm" },
        { "label": "go vet ./...", "description": "Go vet" },
        { "label": "None", "description": "Skip linting" }
      ],
      "multiSelect": false
    },
    {
      "question": "What command builds the project?",
      "header": "Build",
      "options": [
        { "label": "[detected]", "description": "Based on project files" },
        { "label": "pnpm build", "description": "Build via pnpm" },
        { "label": "go build ./...", "description": "Go build" },
        { "label": "None", "description": "No build step" }
      ],
      "multiSelect": false
    }
  ]
}
```

## Step 6: Configure Branching

```json
{
  "questions": [{
    "question": "What branching convention do you use?",
    "header": "Branches",
    "options": [
      { "label": "feat/fix/chore", "description": "feat/<name>, fix/<name>, chore/<name>" },
      { "label": "feature/bugfix", "description": "feature/<name>, bugfix/<name>" },
      { "label": "Flat", "description": "Just descriptive names" }
    ],
    "multiSelect": false
  }]
}
```

## Step 6b: Formal Proofs (optional)

```json
{
  "questions": [{
    "question": "Use spec-driven formal proofs for provable logic? (off keeps plain TDD)",
    "header": "Proofs",
    "options": [
      { "label": "Off", "description": "Default. TDD for everything" },
      { "label": "Dafny", "description": "dafny verify" },
      { "label": "Lean", "description": "lake build" },
      { "label": "Gobra", "description": "Go verification via Gobra" }
    ],
    "multiSelect": false
  }]
}
```

If not Off, ask for the exact `checkCommand` (exit 0 = all proofs accepted),
then write the `proofs` block to `.cogitation/config.json` (see @config):

```json
"proofs": { "enabled": true, "tool": "<choice>", "checkCommand": "<cmd>", "specDir": "docs/specs" }
```

The prover toolchain is the project's responsibility; cogitation installs nothing.
Known setup gotcha: `dotnet tool install --global dafny` ships without a
solver; Dafny 4.x needs Z3 4.12.1 on PATH (`pip install z3-solver==4.12.1.0`).
Run `{checkCommand}` once before saving to confirm the toolchain works.

## Step 7: Store Configuration

Store the project configuration in EC:

```
ec_add:
  type: config
  area: project
  content: |
    test_command: <user choice>
    lint_command: <user choice>
    build_command: <user choice>
    branch_convention: <user choice>
  rationale: Project configuration for cogitation workflows
```

Mark initialization complete:

```
ec_add:
  type: pattern
  area: project
  content: Cogitation initialized for this project
  rationale: Marker for init detection
```

**Workflow gate:** if you write `.cogitation/config.json`, leave
`workflow.customized` **unset** — the first session then shows the one-time
default-profile nudge, and the silent gate handles the rest. Do not force
customization at init.

## Step 8: Summary

Present what was set up:

> **Cogitation initialized**
>
> - Test: `<command>`
> - Lint: `<command>`
> - Build: `<command>`
> - Branches: `<convention>`
> - Proofs: `<tool>` or off
>
> Directories created: `docs/designs/`, `docs/plans/`
>
> Ready to use cogitation skills. Try `@brainstorming` to start a feature.

## Handoff

Suggest next steps based on context:

- New feature idea → **Use @brainstorming**
- Existing bug → **Use @debugging**
- Want to understand workflows → List available skills
- Want to tailor the workflow now? → **Use @customising** (or say "customise"
  any time — the default profile works as-is)
