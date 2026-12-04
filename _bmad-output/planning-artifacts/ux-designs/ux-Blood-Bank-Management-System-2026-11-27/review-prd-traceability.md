# PRD–UX Traceability Review

**Scope:** Read-only comparison of `DESIGN.md` and `EXPERIENCE.md` (2026-11-27) with the PRD (2026-11-18) and `SPEC.md`. Source documents were not edited; this is a document review, so no tests were run.

## Coverage snapshot

- **Roles:** `EXPERIENCE.md:25–34` names all eight PRD roles and gives each a role-specific surface. That establishes navigation coverage, not complete end-to-end acceptance coverage.
- **Functional requirements:** The UX gives useful behavioral coverage for authorization boundaries, camp approval, core request/issue, human-reviewed call-ups, and dashboards. Traceability remains partial across **FR-01–FR-46**: account lifecycle, exact inventory/request transitions, several Should features, audit/recovery, and settings lack complete UX or explicit deferral.
- **Scope and safety:** Synthetic-only use, non-clinical decisions, privacy boundaries, and many hard blocks are stated. Several Should features are nevertheless listed as surfaces without clear release status; the WCAG target also risks expanding scope.
- **Business rules:** PRD §§5.1–5.4 are reflected in the availability, queue, camp, and campaign patterns, but the uncovered edges below include rule-version fail-closed behavior, exact reservation lifetime, terminal transitions, and sponsorship withdrawal.
- **Acceptance criteria:** The UX has useful flow/state coverage, but generally not enough screen-level detail to verify every PRD criterion. The matrices below distinguish explicit, partial, and missing UX coverage.

## Requirement trace

| PRD FR | UX evidence and trace result |
|---|---|
| FR-01 | Partial — role surfaces/logout (`EXPERIENCE.md:27,73`); complete authentication/reset flow absent (`:38`). |
| FR-02 | Partial — Admin/account scope (`:34`); recovery, disablement, provisioning details incomplete (`:27,38,93`). |
| FR-03 | Covered in principle — server-side scope for views, direct IDs, search, exports and mutations (`:17,74,92`). |
| FR-04 | Partial — synthetic/no patient identity (`:19,151`); request-reference allowance needs a safe definition. |
| FR-05 | Covered in principle — preference, consent source/time, opt-out, suppression and recheck (`:83,203–207`). |
| FR-06 | Partial — design requires synthetic labels (`DESIGN.md:106,175`); applied labels across screens unresolved (`EXPERIENCE.md:158`). |
| FR-07 | Covered in role IA (`EXPERIENCE.md:27,31`); donor self-service is described. |
| FR-08 | Covered in role IA and camp flow (`:32,188–197`). |
| FR-09 | Covered — approval, rejection, material-change reapproval, terminal outcomes (`:104–105,188–197`). |
| FR-10 | Partial/Should — duplicate/full state, but no complete preregistration/capacity interaction (`:39,106`). |
| FR-11 | Covered in sponsor surface and flow (`:28,47,194–195`). |
| FR-12 | Partial — Proposed/Accepted/Declined/Fulfilled covered; Accepted→Withdrawn unresolved (`:107,194–195`). |
| FR-13 | Partial — technician donation operations named; donation capture details not specified (`:30,71–80`). |
| FR-14 | Partial — screening states and synthetic limitation appear (`:96,181–186`); record/source fields not detailed. |
| FR-15 | Partial — unit operations named; required unit fields and validation not detailed (`:30,76,80`). |
| FR-16 | Partial — availability predicates are referenced (`:77,96`); named version and unknown-rule fail-closed result for stock need clarity. |
| FR-17 | Partial — legal transitions/terminal states mentioned (`:78,96–98`); correction/revalidation flow incomplete (`:43,156`). |
| FR-18 | Covered in principle — aggregate assigned-bank stock, warnings, freshness and availability predicate (`:29,77,172`). |
| FR-19 | Covered — FEFO only within a human-selected set (`:80,173`). |
| FR-20 | Covered in principle — atomic reservation and rechecks (`:79,174`). |
| FR-21 | Partial — expiry/countdown and server time (`:59,80,98,120`); PRD’s 30-minute prototype default is not stated. |
| FR-22 | Partial — discard is named, but reason/history/confirmation needs a complete operator flow (`:43,79,156`). |
| FR-23 | Missing as an optional workflow — no donor deferral record/history surface (`:25–34,199–208`). |
| FR-24 | Partial/Should — in-transit constraint is present, transfer lifecycle is not (`:33,108`). |
| FR-25 | Covered in principle — scoped assigned-bank request, non-identifying reference, group/component/quantity/urgency (`:29,169–172`). |
| FR-26 | Partial — quantity values are displayed (`:76`); quantity invariant/validation is not explicit. |
| FR-27 | Partial — status, remaining quantity and cancellation are referenced (`:76,98–99,157`); full lifecycle absent. |
| FR-28 | Covered — High-first/FIFO and tier ordering described (`:61,173`). |
| FR-29 | Partial — override reason and queue position explicitly noted as missing (`:45,154`). |
| FR-30 | Covered in principle — partial remainder stays active and retains tier position (`:98–99`). |
| FR-31 | Partial — expiry and reservation states shown (`:80,98`); creator/release details incomplete. |
| FR-32 | Covered — distinct initiator/confirmer, final recheck, hard blocks (`:80,100,178–186`). |
| FR-33 | Partial — priority override and reservation release authorization not fully specified (`:45,79,154`). |
| FR-34 | Covered in principle — immutable issue, reconciled quantities and both actors in history (`:185–186`). |
| FR-35 | Missing as a request-participant flow; only camp/call-up notices appear (`:83,109,188–208`). |
| FR-36 | Covered in principle — named rule set and candidate filters (`:201–203`). |
| FR-37 | Covered in principle — human confirmation and current opt-out/suppression (`:203–205`). |
| FR-38 | Covered in principle — simulated delivery and truthful message states (`:109,205–208`). |
| FR-39 | Covered in principle — idempotent retries and consent recheck (`:119,207–208`). |
| FR-40 | Partial/Should — manager reports listed; exports and their access controls not designed (`:33,47–49`). |
| FR-41 | Covered in principle — operational dashboards, freshness and committed-state refresh (`:77,89,103`). |
| FR-42 | Partial — critical mutation/audit coupling stated; required event details are acknowledged missing (`:82,101,162`). |
| FR-43 | Partial — read-only audit is listed; read/export logging and audit detail remain unresolved (`:34,162`). |
| FR-44 | Missing from UX states/flows; recovery/restore is acknowledged as absent (`:48`). |
| FR-45 | Partial/Should — rule settings listed, versioning/history absent (`:34,201–203`). |
| FR-46 | Partial/Should — accessibility baseline exists, but optional enhancement scope is ambiguous (`:123–135`). |

### Acceptance-criteria trace

| PRD acceptance criteria | UX trace result |
|---|---|
| AC-01 | Partial — role/logout and disabled-account pattern; reset flow incomplete (`EXPERIENCE.md:27,38,93`). |
| AC-02–03 | Partial — server authorization/scope stated; role-denial examples and two-bank/two-hospital test scenario not surfaced (`:17,74,92`). |
| AC-04–05 | Covered in principle — hospital aggregate-only visibility and own-record role boundaries (`:27–34,63–65`). |
| AC-06–07 | Partial — camp and sponsorship flows present; preregistration and accepted-offer withdrawal need resolution (`:104–107,188–197`). |
| AC-08–10 | Partial — inventory predicates/states present; correction, discard and conflict operator flows incomplete (`:43,77,96–98,155–156`). |
| AC-11–13 | Partial — FEFO and expiry behavior present; 30-minute default and cancellation edge flow missing (`:59,80,98,173`). |
| AC-14–17 | Partial — queue, remainder and two-person issue represented; manager overrides/releases and complete cancellation consequences missing (`:45,98–100,154,178–186`). |
| AC-18–19 | Partial — active rule, review, suppression and simulated message states; donor deferral option and surface labels need resolution (`:109,201–208`; `DESIGN.md:175`). |
| AC-20–21 | Partial/missing — audit failure pattern stated; read/export audit details and restore verification absent (`EXPERIENCE.md:48,82,101,162`). |
| AC-22–23 | Partial — dashboard freshness and synthetic-only guardrails stated; full reconciliation test and universal labels not mapped (`:77,103,158`; `DESIGN.md:106,175`). |
| AC-24–26 | Partial/Should — preregistration, deferral and transfer are incomplete or not surfaced (`EXPERIENCE.md:39,106,108,197`). |
| AC-27–28 | Partial/missing — optional export scoping and rule versioning are not designed (`:34,47–49`). |
| AC-29 | Partial/conflicting — WCAG 2.2 AA target versus separately agreed optional enhancements (`:127,135`). |

## Findings

1. **Technology is presented as a decision despite source constraints.** `EXPERIENCE.md:15` states React and Ruby on Rails as implementation constraints. The PRD §0 says it does not choose a stack, and `SPEC.md:38–42` likewise selects no framework or architecture. Mark these as proposals or remove them; otherwise downstream teams may treat an unapproved choice as binding. *(PRD §0; SPEC §Constraints.)*

2. **Account lifecycle is not a complete user flow.** `EXPERIENCE.md:27,38,93` lists an account-recovery entry and generic disabled-account treatment, while also acknowledging that recovery and disabled-account states are incomplete. It does not specify reset steps, confirmation, or how a disabled account is handled at login and on the next protected action. Add those states or explicitly defer them. *(FR-01–02; AC-01–03; PRD §7.1.)*

3. **“Find eligible donors” conflicts with the human-review guardrail.** The Medical Officer surface is named “Find eligible donors” at `EXPERIENCE.md:31`, although `:153` itself says to replace that wording. Resolve the navigation label to candidate/review language; otherwise the interface implies a final eligibility decision. *(FR-36–37; AC-18; PRD §10.5.)*

4. **The permitted hospital reference is underspecified.** `EXPERIENCE.md:151` allows a hospital-internal, non-identifying request reference “if” it contains no patient identity and is allowed by account scope, while the PRD allows only an optional non-identifying note and prohibits patient identifiers/narratives. Define and validate a safe reference format, or omit the field; a hospital-local code can still identify a patient. *(FR-04, FR-25; AC-04, AC-23; SPEC §Constraints.)*

5. **Synthetic labeling is specified but not resolved at the surface level.** `DESIGN.md:106,175` requires clear synthetic/simulated labels, but `EXPERIENCE.md:158` says the exported frames lack a universal label across relevant screens. Identify where stock, records, campaign status, and delivery labels appear; otherwise users can mistake prototype data or simulated delivery for real activity. *(FR-06, FR-38; AC-19, AC-23; PRD §10.5.)*

6. **Inventory state changes lack complete operator flows.** `EXPERIENCE.md:43,96–98,155–156` identifies missing discard reason, quarantine/correction history, and terminal-state conflict screens; the generic state table does not supply the required decision and confirmation details. Specify reason capture, revalidation (never direct reactivation), reservation invalidation, and conflict outcomes. *(FR-14–17, FR-22; AC-08–10; PRD §§5.1–5.2, 9.)*

7. **Camp preregistration is only a high-level state.** `EXPERIENCE.md:39,106,197` mentions duplicate/full handling, but not the capacity decision or the user-facing result and cancellation path. Specify the optional flow or mark it deferred; do not make a Should feature look like a delivered Must. *(FR-08, FR-10; AC-06, AC-24; PRD §10.2.)*

8. **Deferral management is not surfaced as an optional feature.** Donor deferrals appear in neither role surface (`EXPERIENCE.md:25–34`) nor the campaign flow (`:199–208`); “suppression” is not a substitute for the recorded deferral history and controls. Add the optional workflow or explicitly defer it, including candidate suppression when enabled. *(FR-23; AC-18, AC-25; PRD §10.2.)*

9. **Sponsorship omits withdrawal after acceptance.** `EXPERIENCE.md:194–195` covers sponsor withdrawal only before acceptance and then proceeds to fulfillment; `:107` leaves “permitted ... withdraw rules” ambiguous. State who may withdraw an Accepted offer and how its history changes, or prohibit that transition consistently. *(FR-12; AC-07; PRD §5.4.)*

10. **Request management omits key manager decisions and cancellation consequences.** `EXPERIENCE.md:45,154` acknowledges the missing priority-override reason dialog and queue position; `:44,98–100` does not fully specify manager release/cancellation of a still-valid unissued reservation or resulting request state. Add the actor, reason, tier re-entry, quantity, and issued-history outcomes. *(FR-26–34; AC-13–17; PRD §§5.3, 9.)*

11. **Request notifications have no defined recipient or state flow.** The UX describes simulated camp/call-up notices (`EXPERIENCE.md:83,109,188–208`) but not FR-35 notifications to request participants. Since this is Should, either mark it deferred or define the optional notification states and privacy-safe content. *(FR-35; AC-27; PRD §10.2.)*

12. **Transfers are represented only as a state, not a workflow.** The manager surface names unit transfers (`EXPERIENCE.md:33`), and `:108` says in-transit units are unavailable, but approval, dispatch, receipt, cancellation, and failure handling are not shown. Define that optional flow or explicitly defer it. *(FR-24; AC-26; PRD §10.2.)*

13. **Reports/exports lack defined scope and status.** Reports appear on the manager surface (`EXPERIENCE.md:33`), but `:47–49` lists missing export and export-logging behavior. Label reports/CSV/PDF as optional and define role/institution scope, minimized fields, and audit behavior before presenting them as available. *(FR-40, FR-43; AC-20, AC-27; PRD §10.2.)*

14. **Audit and restore requirements are not translated into operator-visible outcomes.** `EXPERIENCE.md:48,82,101,162` notes missing audit-read/export logging and backup/restore states; the generic “no success on audit failure” rule does not cover the required read-only review details or restore verification. Specify audit fields/outcomes and a recovery/restore status or clearly classify restore as an operational acceptance test rather than a user screen. *(FR-42–44; AC-20–21; PRD §§7.3, 9.)*

15. **Versioned rule administration is not explicit.** Admin has “Rule settings” (`EXPERIENCE.md:34`) and the campaign flow names a synthetic rule set (`:201–203`), but neither defines versions, activation, retained references, or the unavailable result when a rule is absent/unknown. Mark rule editing as Should and show the required version history or defer it. *(FR-16, FR-36, FR-45; AC-08, AC-18, AC-28; PRD §10.2.)*

16. **Accessibility scope is internally ambiguous.** `EXPERIENCE.md:127` says to target WCAG 2.2 AA, then `:135` calls enhancements beyond baseline Should/Could. The PRD makes accessibility improvements Should, requires separately agreed criteria if included, and makes no conformance claim. Separate the baseline behaviors from optional enhancements and avoid implying an unapproved conformance target. *(FR-46; AC-29; PRD §§8, 10.2–10.3.)*

17. **The prototype reservation duration is not stated.** `EXPERIENCE.md:59,80,120` describes an expiry countdown and server-time refresh but not the PRD’s 30-minute demonstration default. State the assumed duration (not an institutional policy) so the displayed countdown and timeout cases match acceptance expectations. *(FR-21; AC-13; PRD assumption A-1.)*

## PRD scope cross-check

The UX correctly reinforces the main Won’t guardrails (no real clinical decisions, real SMS, or actual blood issue: `DESIGN.md:106,173–175`; `EXPERIENCE.md:19,61–65,121`). The Should items that need explicit include/defer decisions are preregistration, deferrals, transfers, request notifications, reports/exports, rule editing, and accessibility/localization enhancements (FR-10, 23–24, 35, 40, 45–46). Could features and the remaining Won’t list are not given a dedicated UX disposition; avoid inferring that unmentioned features are part of v1. The source-level safety and privacy guardrails otherwise align with SPEC §§Constraints and Non-goals.
