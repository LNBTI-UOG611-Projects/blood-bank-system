---
name: Blood Bank and Donor Management System
status: final
sources:
  - {planning_artifacts}/prds/prd-blood-bank-management-system-2026-11-18/prd.md
  - {planning_artifacts}/../specs/spec-blood-bank-management-system/SPEC.md
  - imports/figma-pdfs
  - imports/figma-png
updated: 2026-11-27
---

# Experience Spine

## Foundation

Responsive web application. The implementation constraint is React on the frontend with Ruby on Rails on the backend; no framework or component-library visual decisions are included here. The wireframes establish role-specific desktop sidebars and a light operational surface. `DESIGN.md` owns visual identity.

One authenticated account has an explicit role and institution scope. UI role navigation is a convenience; Rails authorization and institution checks remain authoritative for every view, mutation, export, direct ID, search, and background result.

Synthetic data is the only valid demonstration data. The interface must not contain patient identity fields or suggest real clinical use.

## Information Architecture

The wireframes cover 43 numbered surfaces plus 8 role-label exports. Preserve their role navigation unless a conflict is listed below.

| Role | Existing wireframe surfaces | Required UX surface/behavior |
|---|---|---|
| Donor | Landing/Login/Register, Upcoming camps, Donation history and SMS, Dashboard, Profile | Own profile and consent, own donation history, published camps, call-up response, logout/account recovery entry |
| Sponsor | Offer sponsorship, Dashboard, My sponsorships, Upcoming camps, Organisation profile | Own profile, published camps, own offers and status history |
| Hospital Requester | Request blood, Track requests, Dashboard, Blood stock, Profile | Own request creation/tracking, aggregate assigned-bank stock, account/profile; no staff internals |
| Blood Bank Technician | Pre-check and donation, Blood units, Issue units, Deferrals, Dashboard | Donation/screening/unit operations, issue initiation/confirmation handoff, discard/quarantine/correction states |
| Medical Officer In-Charge | Call-up campaign, Approve camps, Dashboard, Donor records, Find eligible donors | Human-reviewed donor candidates, campaign consent, camp approval/rejection, minimum permitted donor management |
| Camp Manager | Plan camp, Registrations, Camp SMS, Camp outcomes, Dashboard, Sponsors | Draft/approval lifecycle, registrations where enabled, outcome, simulated notices, sponsorship coordination |
| Blood Bank Manager | Dashboard, Inventory, Hospital requests, Unit transfers, Camps, Reports | Stock/risk, scoped queue, priority override, reservation release/cancellation, transfer approval, reports |
| Admin | Users and settings, Banks and hospitals, Rule settings, Audit log | Account/institution/rule administration, read-only audit, role/scope audit |

The wireframe set is strong for role dashboards and core screens. It has no complete:

- account recovery/password-reset and disabled-account states;
- donor camp-preregistration surface or duplicate/capacity feedback;
- call-up response screen for a donor;
- camp approval material-change/rejection history screen;
- explicit two-technician issue confirmation handoff;
- unit discard/quarantine/correction history and terminal-state conflict dialogs;
- reservation expiry/release/cancellation and partial-issue/cancellation flows;
- manager priority-override reason dialog;
- campaign delivery/suppressed/failed/replied detail;
- sponsor offer accept/decline/withdraw/fulfilment history detail;
- cross-institution denial/403, stale-data, audit-failure, backup/restore, or offline states;
- responsive layouts and accessibility annotations.

→ Existing visual references: `imports/figma-png/` for all 43 exported frames and `imports/figma-pdfs/` for source PDFs. `DESIGN.md` and this spine win if the source image conflicts with requirements.

## Voice and Tone

Use short, operational, explicit copy.

| Do | Don't |
|---|---|
| "Reservation expires in 12 minutes" | "Held for you" |
| "Candidate list — human review required" | "Eligible donors" |
| "High" / "Standard" | "Emergency" / "Routine" where urgency must follow PRD |
| "Simulated SMS — not delivered" | "SMS sent" |
| "This unit is unavailable: screening is Pending" | "Unavailable" without reason |
| "Synthetic data — prototype only" | Real-blood or real-facility language |
| "Request includes 2 units reserved" | A final-issued or compatible claim |

## Component Patterns

Behavioral. Visual specifications live in `DESIGN.md.Components`.

| Component | Use | Behavioral rules |
|---|---|---|
| app-sidebar / Role sidebar | Every authenticated staff/public-role screen | Render only authorized role surfaces. Account logout remains persistent. Mobile becomes drawer/sheet. |
| Search | Header on staff surfaces | Scope to role and institution. Direct-ID and export checks use the same authorization. |
| Data table | Inventory, requests, camps, users, audit | Preserve visible context, pagination, sort, filter, and row detail. Never make a blocked state color-only. |
| Request card/detail | Hospital, technician, manager | Show quantity requested, reserved, issued, remaining, urgency, lifecycle, hospital/bank scope. |
| Stock card | Hospital/manager/dashboards | Count only Available units under the shared availability predicate; show last-updated time. |
| Unit action menu | Technician/Blood Bank Manager | Show only legal transitions. Hard blocks cannot expose enabled overrides. |
| Confirmation dialog | Reject/approve/discard/issue/release/priority/transfer | State consequence, require reason where mandated, show server conflict, preserve prior state on failure. |
| Issue panel | Technician issue flow | Human-selected request and candidates, FEFO presentation, reserved-unit expiry, initiating/confirming identity separation. |
| status-success / status-warning / status-danger / Status chip | Every lifecycle and unit state | Text label plus accessible icon where useful. Use neutral/gray for Pending. Include Passed explicitly only after all availability checks are independently valid. |
| Toast/inline alert | Global mutations | A mutation appears successful only after server commit and audit commit. Inline detail remains on failure. |
| Consent preference | Donor profile/campaign | Show communication preference, consent source/time, opt-out and suppression; recheck immediately before each attempt. |

## State Patterns

| State | Surface | Treatment |
|---|---|---|
| Cold load | Every surface | Skeleton matching page structure; report current refresh only after committed data loads. |
| Empty | Table/detail surfaces | Text explains that this institution or account has no records and the permitted next action. |
| Passed screening | Unit/donation/detail | Available only after required fields, named rule set, current expiry, lifecycle state, and no active block/reservation all pass. |
| Validation error | Forms/dialogs | Field-level plain-language errors; retain entered values; no success toast. |
| Unauthorized | Direct URL/shared link | Generic denied message, no protected record or institution value. |
| Disabled account | Protected action/login | Deny next operation and log security event; do not reveal credential. |
| Stale record | Edit/reserve/issue/approve/cancel | Refreshable conflict; show current state and no silent overwrite. |
| Concurrent allocation loser | Issue/reserve | "Unit changed or was reserved first. Refresh and reselect." No partial mutation. |
| Screening Pending/Failed | Unit/donation/reservation | Exclude from Available; show safe reason and authorized correction path only. |
| Expired/discarded/quarantined | Unit detail/stock | Terminal or block state; no override or reactivation. |
| Reservation expired | Request/unit detail | Release only if still valid; preserve audit and show remaining quantity. |
| Partial fulfillment | Request/issue | Preserve remainder and current priority/tier-entry time. |
| Two-person issue | Issue unit | Initiator starts; separate technician confirms; first action remains pending and neither account can self-confirm. |
| Audit write failure | Any critical mutation | Roll back dependent mutation and show explicit failure; never success-shaped. |
| Offline/network failure | All mutating surfaces | Preserve draft locally only if safe; explain retry and no duplicate logical operation. |
| Optimistic stale alert | Dashboard | Recalculate current committed data and show last-updated time. |
| Camp rejected | Camp detail | Return to Draft with reason and reapproval requirement. |
| Camp materially changed after approval | Camp edit | Prevent publication until renewed approval. |
| Preregistration duplicate/full | Donor camp flow | Reject duplicate/capacity conflict and retain existing registration. |
| Sponsor offer terminal | Offer detail | Withdrawn, Declined, or Fulfilled is read-only except permitted audit/withdraw rules. |
| Transfer in transit | Transfer/unit | Unavailable at origin and destination; preserve one inventory location. |
| Notification suppressed/failed | Campaign detail | Show Suppressed, Failed, Queued, SimulatedDelivered, or Replied truthfully. |

## Interaction Primitives

- **Navigation:** persistent sidebar for desktop; drawer/sheet for tablet/mobile. Use a clear selected state and page title.
- **Actions:** primary action at end of form/card; cancel/secondary action adjacent. Destructive actions require confirmation and reason where required.
- **Tables:** entire row navigates to detail where appropriate, but primary actions remain explicit buttons. Touch targets are at least 44px on mobile.
- **Filters:** filters update the current institution-scoped view and expose active criteria. Do not use hidden global filters.
- **Refresh/conflict:** stale reads offer refresh/review rather than overwrite. Server conflict wins.
- **Keyboard:** logical tab order, visible focus, Enter submits only a focused form/action, Escape closes the topmost dialog/drawer, and no action depends on hover.
- **Retries:** every logical mutation and simulated message has idempotency behavior. Retrying is not a second request or logical send.
- **Time:** timestamps use Asia/Colombo display with UTC retained in system data. Reservation countdown refreshes from server time.
- **Banned:** hover-only actions, drag-to-reorder clinical/operational selections, bulk indiscriminate send, auto-final eligibility, automatic compatibility selection, and modal stacks.

## Accessibility Floor

Because the PRD does not claim conformance, this is the implementation baseline, not a conformance claim:

- Target WCAG 2.2 AA behavior for the responsive web interface.
- Every input has a persistent visible label and accessible name. Errors identify the field and are announced.
- Color contrast supports normal and large text; text status is available independently of color.
- All actions are keyboard and touch operable. Focus is visible and not trapped outside dialogs/drawers.
- Dialog names and descriptions are announced; focus moves into the dialog and returns to the triggering control after close.
- Table structure uses headers and accessible row context; on mobile, cards preserve the same labels and values.
- Navigation announces page/surface title. Status changes use restrained `aria-live` updates.
- Donor-facing phone text is readable at 200% zoom and reflows without horizontal page scrolling.
- Accessibility/localization enhancements beyond baseline English remain Should/Could and require agreed criteria.

## Responsive & Platform

| Breakpoint | Behavior |
|---|---|
| Large desktop | Preserve the wireframe fixed sidebar and two-column dashboard/detail layouts. |
| Tablet | Collapse sidebar to icon/drawer; keep tables but permit horizontal review within a region, never page-wide for mobile. |
| Mobile | Use drawer navigation, single-column cards, full-width forms/actions, and stacked table records with labels. |

React should implement reusable role shells and table/card patterns. Rails serves the same invariant-preserving APIs and HTML semantics; it must not rely on CSS hiding for authorization.

## PRD Conflict and Gap Register

The following wireframe issues require correction before implementation acceptance:

1. **Patient reference in Hospital Request:** the wireframe fields include “Patient ref code”/“Patient ref”. The PRD has no patient identifier field. Replace with a hospital-internal, non-identifying request reference only if the identifier contains no patient identity and is allowed by the hospital account scope.
2. **Urgency vocabulary:** wireframes show Emergency and Routine. PRD permits only initial `High` or `Standard` and later request lifecycle priority.
3. **Call-up eligibility wording:** wireframes use "Find eligible donors" and "Eligible" in campaign context. Change to candidate/found for human review and preserve the no-final-eligibility guardrail.
4. **Manager request details:** wireframes show approval/rejection and “Emergency” but do not show the PRD queue state, remaining quantity, High/Standard override reason, or audited tier-entry position.
5. **Issue flow:** wireframes show human unit selection but no separate confirming technician, no reserved expiry countdown, no hard-block state, and no failed confirmation/retry state.
6. **Unit flow:** no discard reason, quarantine, correction history, pending/failed state, or terminal-state explanation is explicit in the exported frames.
7. **Hospital tracking:** no complete status/remaining quantity/partial fulfillment/cancellation/closed-partially-fulfilled pattern is visible.
8. **Synthetic/delivery safety:** no universal label clearly marks synthetic stock, records, or simulated SMS/delivery in every relevant frame.
9. **Camp lifecycle:** no explicit Draft/PendingApproval/Published/Completed/Cancelled transition, rejection reason, or material-change reapproval detail.
10. **Sponsor lifecycle:** no complete Proposed/Accepted/Declined/Withdrawn/Fulfilled history and permitted actor actions.
11. **Consent:** profile and campaign text is present, but a unified opt-out, consent-source/time, and suppression explanation is not specified across surfaces.
12. **Audit:** visible list lacks outcome, reason, role/institution scope, safe old/new values, audit-read logging, and export logging.
13. **Responsive/accessibility:** wireframes do not demonstrate mobile layouts, 200% zoom, focus, keyboard, screen-reader, or contrast states.

## Key Flows

### Flow 1 — Hospital request and technician reservation (Naduni, Hospital Requester; then Sachini, Technician)

1. Naduni opens “New blood request,” selects an assigned bank and the ward/request purpose using a non-identifying reference.
2. She chooses the blood group, component, positive whole-number quantity, and initial High or Standard urgency.
3. The stock panel shows aggregate assigned-bank counts only. Naduni submits and receives a request ID and lifecycle status.
4. Sachini opens the scoped request queue. High precedes Standard; FIFO inside the tier is server-ordered.
5. Sachini reviews the request and a human-selected candidate set. The UI orders valid candidates FEFO for review but never interprets compatibility.
6. The selected units are reserved atomically after rechecking scope, quantity, state, screening, expiry, and active reservations.
7. **Climax:** Naduni sees the request status and remaining quantity; Sachini sees the reservation expiry countdown and initiating issue state.
8. Failure: stale, expired, over-allocated, or concurrently reserved unit → explicit conflict and refresh; no success, partial, or invented stock claim.

### Flow 2 — Two-technician confirmed prototype issue (Sachini and Ruwan, distinct technicians)

1. Sachini selects an active approved request and valid reserved units.
2. The panel shows expiry, reservation expiry, screening status, unit state, and no patient or hospital identity.
3. Sachini initiates issue; the UI records Sachini as initiator and blocks self-confirmation.
4. Ruwan independently opens the pending issue and rechecks every hard block and active reservation.
5. Ruwan confirms. Rails commits the issue and audit atomically.
6. **Climax:** the unit moves to immutable Issued, request quantities reconcile, and remaining stock refreshes. Both technician identities appear in issue history.
7. Failure: either account lacks authority, reservation expired, unit changed to Failed/Expired/Discarded/Quarantined, or audit fails → no issue claims success.

### Flow 3 — Camp publication and sponsorship (Kasun, Camp Manager; Dr. Fernando, Medical Officer)

1. Kasun creates a draft camp with synthetic location, schedule, capacity, and organizer information.
2. Kasun submits the camp for approval. The UI shows PendingApproval and the required next actor.
3. Dr. Fernando reviews it and approves, rejects with reason, or requires a material edit.
4. If approved, publication occurs only after the approved data is current. Dr. Fernando’s material edit is reapproved.
5. A sponsor submits Proposed support for the published camp and can withdraw before acceptance.
6. Kasun records Accepted/Declined and later Fulfilled. The UI retains status history and never implies payment.
7. **Climax:** the camp reaches Published/Completed or Cancelled with truthful notices and no donor/screening/internal inventory exposure.
8. Failure: duplicate preregistration, capacity, cancellation, or unauthorized status change → retain history and preserve prior state.

### Flow 4 — Human-reviewed call-up campaign (Dr. Fernando and Nimal, Donor)

1. Dr. Fernando selects a named synthetic rule set and opens candidate filtering.
2. The UI requires blood group only as a filter plus consent/contactability, camp/donation response, and elapsed-time rule context.
3. Without an active named rule set or consentable recipient, no result list is presented.
4. Dr. Fernando reviews and confirms a recipient set; active suppression and opt-outs are visibly excluded.
5. The campaign message contains no screening, diagnosis, or patient information and clearly identifies simulated delivery.
6. Nimal receives no real message in this prototype; the system records a simulated status.
7. **Climax:** campaign/donor state is one logical send; retries preserve the same logical message and recheck Nimal’s current consent.
8. Failure: opt-out, duplicate retry, simulated gateway failure, or revoked consent → Suppressed/Failed/Queued truthfully, with no real-delivery claim.
