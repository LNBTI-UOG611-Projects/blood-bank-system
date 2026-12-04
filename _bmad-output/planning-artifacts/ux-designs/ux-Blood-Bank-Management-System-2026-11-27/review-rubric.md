# Spine Pair Review — Blood Bank Management System

## Overall verdict

The pair has strong role coverage and a clear visual/behavioral split, with the existing Figma composition preserved. It is not implementation-ready until the patient-reference, urgency, eligibility, issue-confirmation, and missing-state conflicts are resolved.

## 1. Flow coverage — adequate

Key flows cover hospital request/reservation, two-technician issue, camp publication/sponsorship, and human-reviewed call-ups.

### Findings
- **high** Complete flows are missing for account recovery, camp preregistration, donor call-up response, discard/quarantine/correction, and priority/cancellation resolution (EXPERIENCE.md).
- **medium** Several optional Should flows are listed but not named with climax/failure paths.

## 2. Token completeness — adequate

Frontmatter tokens are typed and most references resolve. One wildcard was found and corrected.

### Findings
- **medium** Accessibility state and UI component tokens should be validated at actual browser rendering (warning and muted contrast; control borders).

## 3. Component coverage — adequate

Both spines name the role shell, tables, dialogs, status chips, stock/request cards, and confirmation patterns.

### Findings
- **medium** Canonical role names and component names should remain identical across UI keys and authorization fixtures.

## 4. State coverage — thin

The state table covers authorization, stale, conflict, audit failure, unit blocks, reservation, partial issue, and sponsorship/campaign edges. Several exported screens have no complete state treatment.

### Findings
- **high** No complete missing/failed/cold-load/empty/permission/patient-reference state set for every listed IA surface.
- **high** Account recovery, disabled account, discard/quarantine/correction, two-technician confirm, transfer, and restore remain incomplete.

## 5. Visual reference coverage — adequate

The 51 PDF exports and 51 PNG previews are imported. The spines link them by directory and identify the Figma conflicts.

### Findings
- **medium** Individual frame references should be linked at the relevant IA/flow section rather than only directory-level.

## 6. Bloat and overspecification — strong

The documents stay within contract-level behavior and explicitly defer technical architecture.

## 7. Inheritance discipline — adequate

Source and role terminology need canonical consistency, but the Figma and PRD sources are preserved and conflicts are surfaced.

### Findings
- **medium** Canonicalize `Blood Bank Technician`, `Medical Officer In-Charge`, and `human-reviewed candidate set`.

## 8. Shape fit — strong

DESIGN.md follows the canonical section order; EXPERIENCE.md includes all required sections and adds a conflict/gap register and responsive/platform material.

## Mechanical notes

- The `{components.status-*}` wildcard was replaced with concrete status component references.
- Muted and warning contrast tokens were darkened pending browser-level verification.
- Frontmatter now names both PDF and PNG import directories.
- Figma conflicts remain intentionally listed as historical evidence and must not ship as operational copy.
