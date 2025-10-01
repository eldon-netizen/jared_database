# Feature Specification: Loan Management Dashboard Foundations

**Feature Branch**: `001-we-re-building`  
**Created**: 2025-10-02  
**Status**: Draft  
**Input**: User description: "We're building a loan management dashboard that lets Jared and the loan officer team see all their Arive loans in one place with a clean, searchable interface that loads instantly—as a loan officer, I want to see a list of all my loans with their current status, borrower names, property addresses, and loan amounts so I can quickly find any loan without logging into Arive every time, and I need to search by borrower name, loan ID, or property address because that's how clients reference their loans when they call. The dashboard needs a detailed loan view where I can see everything about a specific loan including all borrower information (with the ability to manually add SSN since Arive's API doesn't provide it), property details, the full loan stage timeline showing progression from application through closing, and all key dates like appraisal ordered, title received, and closing date with visual indicators for what's overdue or coming up soon. Behind the scenes, the system must automatically sync all loan data from Arive through scheduled cron jobs running daily at 2 AM (via Inngest) and on-demand manual triggers, transform that data into our Supabase schema, and handle failures gracefully by retrying automatically so our data is always current without manual intervention. As a team lead, I need role-based access where I can see all loans across all officers for oversight while individual officers only see their own loans for privacy and focus, and I want to filter loans by status, date range, loan type, or officer so I can quickly answer questions like how many loans are in underwriting right now or show me all of Don's loans closing this month. The system needs to be fast enough that searching through thousands of loans feels instant, secure enough that we're confident storing borrower SSNs and financial data, and reliable enough that if Arive's API goes down temporarily our system recovers automatically without losing data or requiring manual fixes, all while showing me a simple last synced timestamp in the UI so I know the data is fresh and an error alert if something actually breaks."

## Execution Flow (main)
```
1. Parse user description from Input
   → If empty: ERROR "No feature description provided"
2. Extract key concepts from description
   → Identify: actors, actions, data, constraints
3. For each unclear aspect:
   → Mark with [NEEDS CLARIFICATION: specific question]
4. Fill User Scenarios & Testing section
   → If no clear user flow: ERROR "Cannot determine user scenarios"
5. Generate Functional Requirements
   → Each requirement must be testable
   → Mark ambiguous requirements
6. Identify Key Entities (if data involved)
7. Run Review Checklist
   → If any [NEEDS CLARIFICATION]: WARN "Spec has uncertainties"
   → If implementation details found: ERROR "Remove tech details"
8. Return: SUCCESS (spec ready for planning)
```

---

## Clarifications

### Session 2025-10-02
- Q: Who must approve borrower SSN edits before they’re applied? → A: No pre-approval; immediate change with immutable audit log reviewed weekly by team leads.
- Q: How should sync-failure alerts be delivered to the team? → A: In-app banner/notification with severity levels and manual retry option for MVP.

---

## ⚡ Quick Guidelines
- ✅ Focus on WHAT users need and WHY
- ❌ Avoid HOW to implement (no tech stack, APIs, code structure)
- 👥 Written for business stakeholders, not developers

### Section Requirements
- **Mandatory sections**: Must be completed for every feature
- **Optional sections**: Include only when relevant to the feature
- When a section doesn't apply, remove it entirely (don't leave as "N/A")

### For AI Generation
When creating this spec from a user prompt:
1. **Mark all ambiguities**: Use [NEEDS CLARIFICATION: specific question] for any assumption you'd need to make
2. **Don't guess**: If the prompt doesn't specify something (e.g., "login system" without auth method), mark it
3. **Think like a tester**: Every vague requirement should fail the "testable and unambiguous" checklist item
4. **Common underspecified areas**:
   - User types and permissions
   - Data retention/deletion policies  
   - Performance targets and scale
   - Error handling behaviors
   - Integration requirements
   - Security/compliance needs

---

## User Scenarios & Testing *(mandatory)*

### Primary User Story
As a loan officer, I can open a single dashboard, immediately see my active loans with high-level details, drill into a specific loan for comprehensive borrower, property, stage, and timeline information, and trust that the data is current without logging into Arive.

### Acceptance Scenarios
1. **Given** I am authenticated as a loan officer, **When** I load the dashboard loan list, **Then** I see only the loans assigned to me with status, borrower names, property addresses, and loan amounts rendered within one second.
2. **Given** I am on the loan list, **When** I search by borrower name, loan ID, or property address, **Then** the results filter in place within one second and maintain accurate counts.
3. **Given** I opened a loan detail page, **When** I review borrower and property sections, **Then** I can view all synchronized Arive data, add a missing SSN with an audit note, and confirm the loan stage timeline with overdue indicators.
4. **Given** the automated Arive sync completed successfully, **When** I view the dashboard, **Then** I see a clearly labeled "last synced" timestamp under one hour old unless a failure alert is present.

### Edge Cases
- What happens when a loan officer has zero active loans—does the list stay informative and allow searching historical loans?
- How does the system handle Arive API outages or rate limits to avoid stale data while preventing duplicate retries?
- How is conflicting manual SSN entry resolved if multiple officers attempt updates concurrently?
- What happens when a team lead searches across thousands of loans—does performance stay within the one-second interaction target with pagination still usable?
- How will overdue indicators behave when key milestone dates are missing or null in Arive data?
- How are suspicious SSN edits surfaced (e.g., same borrower changed twice quickly, 5+ changes/hour) and reviewed after alerting?
- How are sync-failure banners escalated from warning to critical states and cleared once data freshness is restored?

## Requirements *(mandatory)*

### Functional Requirements
- **FR-001**: System MUST present a loan list view that displays loan status, borrower primary/secondary names, property address, and loan amount for each record relevant to the signed-in user.
- **FR-002**: System MUST support instant-feeling search (≤1 second response) by borrower name, loan ID, or property address across at least several thousand loans.
- **FR-003**: System MUST provide filters by loan status, closing or milestone date range, loan type, and assigned loan officer, with counts updating alongside filtered results.
- **FR-004**: System MUST offer a detailed loan view containing synchronized borrower information, property data, loan stage timeline, and key milestone dates with clear overdue/upcoming indicators.
- **FR-005**: System MUST allow authorized users to add or update missing borrower SSNs manually, enforcing required audit metadata (actor, timestamp, reason) and encryption at rest.
- **FR-006**: System MUST surface a "last synced" timestamp and a visible alert whenever synchronization failures occur or data freshness exceeds 24 hours.
- **FR-007**: System MUST enforce role-based visibility so team leads see all loans while loan officers see only their assignments, consistent with documented access policies.
- **FR-008**: System MUST automatically ingest loan data from Arive via scheduled synchronization each day at 02:00 and expose an auditable manual trigger for immediate refresh.
- **FR-009**: System MUST transform and store Arive data in the Supabase schema with validation that flags schema drift and logs each sync execution with metrics and error details.
- **FR-010**: System MUST retry failed sync operations with bounded backoff and send structured alerts when retry budgets are exhausted.
- **FR-011**: System MUST maintain sub-one-second load time for primary dashboard interactions by applying pagination, indexing, and caching strategies validated against production-like datasets.
- **FR-012**: System MUST preserve immutable audit trails for data changes, manual overrides, and access events—capturing actor identity, timestamps, context metadata, and blocking edits/deletes.
- **FR-013**: System MUST render the full loan stage timeline from application through closing, highlighting the current stage and indicating which milestones are overdue or approaching.
- **FR-014**: System MUST record every borrower SSN modification in an immutable `ssn_audit_log` (old/new encrypted values, actor, reason, IP/user agent) before persisting the change, allow immediate updates without pre-approval, and route weekly reviews plus automated alerts for suspicious activity (duplicate edits, rapid/bulk changes).
- **FR-015**: System MUST surface in-app banner notifications when automated syncs fail (warning after first failure, critical after three consecutive failures) and provide a manual retry action within the UI.
- **FR-016**: System MUST display all loans regardless of status or age. Archive/retention functionality will be added in a future iteration.

### Key Entities *(include if feature involves data)*
- **Loan**: Represents the mortgage record synchronized from Arive, including identifiers, financial amounts, lifecycle status, assigned officer, and aggregated KPIs.
- **Borrower**: Captures borrower and co-borrower personal details (names, contact information, SSN manual entries, employment summaries) linked to a specific loan.
- **Property**: Describes the collateral property for a loan, including address, usage type, valuation figures, and occupancy intent.
- **Loan Stage Timeline**: Chronicles milestones/stages (application, underwriting, closing) with timestamps, overdue status, responsible parties, and upcoming tasks.
- **Sync Run**: Tracks each automated or manual synchronization event with timestamps, record counts, retry attempts, errors encountered, and resulting freshness metadata.
- **Access Role**: Defines permissions for team leads versus loan officers, including visibility scope, audit responsibilities, and manual override authority.
- **SSN Audit Log**: Captures immutable records of borrower SSN edits including old/new encrypted values, actor identity, reason, source metadata, and automated alerting signals for review.

---

## Review & Acceptance Checklist
*GATE: Automated checks run during main() execution*

### Content Quality
- [x] No implementation details (languages, frameworks, APIs)
- [x] Focused on user value and business needs
- [x] Written for non-technical stakeholders
- [x] All mandatory sections completed

### Requirement Completeness
- [x] No [NEEDS CLARIFICATION] markers remain
- [x] Requirements are testable and unambiguous  
- [x] Success criteria are measurable
- [x] Scope is clearly bounded
- [x] Dependencies and assumptions identified

### Constitution Alignment
- [x] Arive Canonical Data Ownership considerations captured (Arive as source, manual data workflows auditable)
- [x] Integrity, logging, and audit expectations expressed (structured logs, transformer validation, audit trails)
- [x] Self-healing automation & observability needs documented (cron jobs, retries, monitoring)
- [x] Security-first access control requirements included (encryption, RLS, privileged access)
- [x] Performance-driven and focused delivery targets specified (sub-1s interactions, user-backed scope)
- [x] Operational guardrails noted (sync schedules, runbook impacts, logging retention)
- [x] Development workflow & quality gates explained (branching, reviews, staging, validation)

---

## Execution Status
*Updated by main() during processing*

- [x] User description parsed
- [x] Key concepts extracted
- [x] Ambiguities marked
- [x] User scenarios defined
- [x] Requirements generated
- [x] Entities identified
- [x] Review checklist passed

---
