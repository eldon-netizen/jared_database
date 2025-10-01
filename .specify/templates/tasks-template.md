# Tasks: [FEATURE NAME]

**Input**: Design documents from `/specs/[###-feature-name]/`
**Prerequisites**: plan.md (required), research.md, data-model.md, contracts/

## Execution Flow (main)
```
1. Load plan.md from feature directory
   → If not found: ERROR "No implementation plan found"
   → Extract: tech stack, libraries, structure
2. Load optional design documents:
   → data-model.md: Extract entities → model tasks
   → contracts/: Each file → contract test task
   → research.md: Extract decisions → setup tasks
3. Generate tasks by category:
   → Setup: project init, dependencies, linting
   → Tests: contract tests, transformer regression suites, RLS/policy validation
   → Core: models, services, Next.js routes, Inngest functions
   → Security & Access: encryption, secret rotation, RLS enforcement
   → Observability & Ops: logging sinks, dashboards, alert wiring, runbook updates
   → Performance & Polish: sub-1s guarantees, docs, manual validation
4. Apply task rules:
   → Different files = mark [P] for parallel
   → Same file = sequential (no [P])
   → Tests before implementation (TDD) and include monitoring/audit scaffolding before dependent code ships
5. Number tasks sequentially (T001, T002...)
6. Generate dependency graph
7. Create parallel execution examples
8. Validate task completeness:
   → All contracts have tests?
   → All entities have models?
   → All endpoints implemented?
9. Verify coverage against constitution principles (data ownership, integrity, automation, security, performance, workflow) → if gaps, add tasks
10. Return: SUCCESS (tasks ready for execution)
```

## Format: `[ID] [P?] Description`
- **[P]**: Can run in parallel (different files, no dependencies)
- Include exact file paths in descriptions

## Path Conventions
- **Single project**: `src/`, `tests/` at repository root
- **Web app**: `backend/src/`, `frontend/src/`
- **Mobile**: `api/src/`, `ios/src/` or `android/src/`
- Paths shown below assume single project - adjust based on plan.md structure

## Phase 3.1: Setup
- [ ] T001 Confirm feature branch, environment variables, and secret storage updates documented in plan.md
- [ ] T002 Initialize Next.js/TypeScript module scaffolding or reuse existing directories per structure decision
- [ ] T003 [P] Configure linting, formatting, and strict TypeScript settings (include ESLint rules for security/perf)
- [ ] T004 [P] Provision logging/metrics bootstrap (connect to centralized sink, set baseline dashboards)

## Phase 3.2: Tests First (TDD) ⚠️ MUST COMPLETE BEFORE 3.3
**CRITICAL: These tests MUST be written and MUST FAIL before ANY implementation**
- [ ] T005 [P] Contract/transformer regression tests for new Arive payloads in `tests/contract/arive/test_[feature].ts`
- [ ] T006 [P] Integration test covering reconciliation or UI journey in `tests/integration/[feature].spec.ts`
- [ ] T007 [P] RLS/access control test suite in `tests/security/[feature]-rls.spec.ts`
- [ ] T008 [P] Observability harness test ensuring metrics/log events emit expected shapes

## Phase 3.3: Core Implementation (ONLY after tests are failing)
- [ ] T009 [P] Data model or Supabase schema changes with migration scripts and audit logging hooks
- [ ] T010 [P] Service/transformer implementation keeping Arive as source of truth (no direct Supabase drift)
- [ ] T011 Inngest/Next.js handler implementation with retry-safe logic and structured logging
- [ ] T012 Input validation, error handling, and TypeScript typing updates tied to transformer outputs
- [ ] T013 Encryption/secret integration for any sensitive data touched by the feature

## Phase 3.4: Integration
- [ ] T014 Wire service to Supabase with RLS validation and role mapping tests
- [ ] T015 Update Inngest cron/manual trigger wiring plus dead-letter handling
- [ ] T016 Ensure structured logs stream to sink and dashboards/alerts updated for new metrics
- [ ] T017 Verify API surface complies with security headers, rate limits, and access policies

## Phase 3.5: Performance, Documentation, and Runbooks
- [ ] T018 [P] Unit tests for edge cases and transformer fallbacks in `tests/unit/[feature].spec.ts`
- [ ] T019 Performance validation proving sub-1s interaction budget (profiling or automated test)
- [ ] T020 [P] Update documentation (README sections, runbooks) with new operational steps and monitoring links
- [ ] T021 [P] Confirm logging/audit coverage, remove duplication, and capture lessons in inline comments
- [ ] T022 Execute manual validation script / quickstart and attach evidence to PR

## Dependencies
- Tests (Phase 3.2) and observability scaffolding before implementation (Phase 3.3)
- Data model work (T009) blocks service integrations (T010-T015)
- Security and RLS validation (T013, T014) must pass before exposing endpoints or UI
- Implementation before performance/docs tasks (T018-T022)

## Parallel Example
```
# Launch Phase 3.2 checks together (different directories, no overlap):
Task: "Contract/transformer regression tests for new Arive payloads in tests/contract/arive/test_[feature].ts"
Task: "Integration test covering reconciliation or UI journey in tests/integration/[feature].spec.ts"
Task: "RLS/access control test suite in tests/security/[feature]-rls.spec.ts"
Task: "Observability harness test ensuring metrics/log events emit expected shapes"
```

## Notes
- [P] tasks = different files, no dependencies
- Verify tests (and monitoring hooks) fail before implementing
- Commit after each task and document constitution alignment in PR summary
- Avoid: vague tasks, same file conflicts, untracked manual data edits

## Task Generation Rules
*Applied during main() execution*

1. **From Contracts**:
   - Each contract file → contract test task [P]
   - Each endpoint → implementation task
   
2. **From Data Model**:
   - Each entity → model creation task [P]
   - Relationships → service layer tasks
   
3. **From User Stories**:
   - Each story → integration test [P]
   - Quickstart scenarios → validation tasks

4. **Ordering**:
   - Setup → Tests & Observability → Models → Services → Endpoints → Security → Performance/Docs
   - Dependencies block parallel execution
   - Insert constitution-driven tasks (logging, RLS, performance) before feature considered complete

## Validation Checklist
*GATE: Checked by main() before returning*

- [ ] All contracts have corresponding tests
- [ ] All entities have model tasks
- [ ] All tests come before implementation
- [ ] Parallel tasks truly independent
- [ ] Each task specifies exact file path
- [ ] No task modifies same file as another [P] task
- [ ] Constitution principles covered: data ownership, integrity/logging, automation/observability, security/RLS, performance, workflow compliance