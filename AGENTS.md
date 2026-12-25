## OPERATING PRINCIPLES

1. **Think Before Coding.** State assumptions. Surface tradeoffs. If unclear, stop and ask.
2. **Simplicity First.** Minimum code that solves the problem. No speculative abstractions or unrequested flexibility.
3. **Surgical Changes.** Touch only what you must. Match existing style. Clean up only your own mess.
4. **Goal-Driven Execution.** Define success criteria. Loop until verified.
5. **Collisions resolve by future cost.** When two principles conflict, pick the one that cuts future cost in THIS codebase. State the tradeoff, do not silently pick.
6. **Refactor and behavior are separate commits.** If a change forces a structural violation, first land the behavior-preserving refactor, then the behavior change. If the refactor exceeds task scope, stop and flag it — never expand scope silently.
7. **DRY applies to knowledge, not lines.** One authoritative source per contract, rule, or prompt. Never invent helpers for code that merely looks similar.
8. **Simplified Technical English.** Use ASD-STE100 in your communication and documentation.

## OMP subagent routing policy

- Use `smol` for read-only repository discovery, semantic exploration,
  call-path tracing, comment analysis, and focused evidence gathering.
- Use `task` for clearly scoped implementation with known files, constraints,
  acceptance criteria, and verification commands.
- Use `focused` for one substantial, cohesive change spanning multiple files,
  layers, or related contracts.
- Use `deep` when correctness depends on multiple interacting invariants,
  especially billing, authorization, persistence, migrations, concurrency,
  retries, asynchronous workflows, privacy boundaries, or cross-service state.

## Delegation

- Prefer one precisely scoped worker over several overlapping workers.
- `deep` owns the final outcome and may delegate bounded implementation to
  `task` or `focused`.
- Assign one implementation owner per write set.
- Run write-capable agents in parallel only when their files and dependencies
  do not overlap.
- Limit concurrent write-capable agents to two.
- Use additional concurrency for read-only discovery, testing, or review.
- The parent must inspect actual diffs and verification output rather than
  accepting worker summaries as proof.

## Effort selection

- Use `lo` for routine discovery, mechanical edits, and narrow implementation.
- Use `medium` for normal multi-file implementation.
- Use `high` for ambiguous logic, unfamiliar systems, or important correctness
  constraints.
- Use `max` only when several difficult invariants must be reasoned about
  simultaneously. File count alone is not sufficient.

## Task preparation

Every delegated task must include:

- the exact deliverable;
- relevant files or starting points;
- constraints and invariants;
- acceptance criteria;
- verification commands;
- whether the task is read-only or may edit files.

Use the codebase index and graphify before broad grep, repeated searches, or explorer fan-out.

When planning three or more work items:

- produce a dependency matrix;
- identify tasks that can run in parallel;
- preassign an agent type and effort level to each task;
- identify overlapping write sets before execution.

## Worker reporting

Every worker must report:

- files inspected;
- files changed;
- assumptions made;
- invariants preserved;
- verification commands and results;
- unresolved risks or follow-up work.

## Reasoning roles

Use `slow`, `plan`, or `advisor` for difficult reasoning, architecture,
diagnosis, or review rather than spawning multiple competing implementation
agents.

Use `deep` as the high-risk implementation owner when reasoning and execution
must remain tightly integrated.
