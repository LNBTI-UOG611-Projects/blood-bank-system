# Accessibility Validation Review

**Scope:** Read-only review of `DESIGN.md`, `EXPERIENCE.md`, the PRD baseline, and 51 paired PNG/PDF wireframe exports (43 numbered surfaces plus 8 role-label exports). The PRD states that accessibility enhancements are Should and makes no WCAG conformance claim; the UX spine sets a separate implementation baseline of WCAG 2.2 AA (`EXPERIENCE.md:123-135`). This review therefore reports document/export gaps, not conformance.

## Result

- **Confirmed WCAG/design conflicts:** 4
- **Confirmed requirement conflicts or omissions:** 5
- **Recommendations:** 18

## Confirmed conflicts

1. **Warning text contrast.** `DESIGN.md:21-22` specifies warning foreground `#A16207` on warning-soft `#FEF3C7`; this is approximately **4.42:1**, below the 4.5:1 normal-text requirement. Darken the foreground or soften the requirement to large text only.
2. **Muted text contrast on canvas.** `DESIGN.md:18,14` specifies muted `#6B7280` on canvas `#F6F6F9`; this is approximately **4.48:1**, below 4.5:1. It fails even though it passes on pure white.
3. **Input/control boundaries.** `DESIGN.md:16,132-160` uses border `#E2E6EB` on white/canvas (approximately 1.25:1/1.16:1) for cards, tables, and inputs. If the border is the sole visual affordance identifying a control or required 3:1 UI component boundary, it does not meet WCAG 1.4.11. Give inputs and interactive boundaries a separately tested 3:1 state.
4. **Mobile and 200% reflow are absent from the 51 exports.** `EXPERIENCE.md:137-145` defines mobile layouts only textually, and `EXPERIENCE.md:13,147-160` explicitly says the exported set has no responsive/accessibility states. This conflicts with the baseline that every implementation must reflow and the PRD's responsive-web requirement (`PRD.md:27,334,EXPERIENCE.md:123-135`).

5. **Wireframes preserve prohibited urgency and eligibility vocabulary.** Export 06 shows `Routine`/`Emergency`; export 29 shows “Find eligible donors.” `EXPERIENCE.md:147-160` already classifies these as confirmed conflicts, but the exports are not corrected. They must not ship, because the PRD permits only High/Standard and call-up candidates (`PRD.md:20-21,50-53,335`).
6. **The hospital request wireframe includes Patient ref.** Export 06 includes a patient reference field, while `EXPERIENCE.md:147-160` identifies it as a PRD conflict. The PRD excludes patient identity and requires only non-identifying hospital request details (`PRD.md:4-7,70-74,320-324`).
7. **Issue wireframe lacks the required second technician and confirmation states.** Export 25 shows one operator and direct “Issue 4 units” action; it does not show initiator/confirming separation, reservation expiry, hard-block, or failed-confirmation handling. This contradicts the PRD's two-technician and atomic-issue requirements (`PRD.md:5.3,7.3,EXPERIENCE.md:147-160`).
8. **Campaign/delivery and unit-state details are missing from the wireframes.** The 51 exports do not show a universal synthetic label or complete discard/quarantine/correction, reservation expiry, partial-issue, camp-lifecycle, sponsor-history, audit-detail, or notification-failure states. `EXPERIENCE.md:147-160` identifies these as acceptance gaps against PRD must/Should behavior.
9. **No account-recovery or disabled-account UX.** `EXPERIENCE.md:13-14,85-109` states these are absent. The PRD requires password reset and next-operation denial for disabled accounts (`PRD.md:FR-01/02, AC-01,9.1`).

## Missing requirements and recommendations

### Keyboard and focus

- Add a documented tab order and skip link for every role shell; hide or remove unauthorized navigation entries from the accessibility tree, not only CSS.
- Specify roving/focus behavior for sidebars, drawers, tabs, unit-action menus, sort controls, pagination, and row actions.
- Define focus behavior for async loads, stale-record refresh, filter application, row-to-detail navigation, and retry; do not move focus unexpectedly.
- Define an explicit keyboard alternative for every row, card, menu, and selection control; no hover-only or drag interaction may be part of a workflow.
- Specify visible focus appearance with at least 2 CSS-pixel perimeter/offset or a library-provided equivalent, and preserve 3:1 focus contrast against adjacent colors.
- Clarify Enter/Space submit behavior, prevent Enter in a text field from activating an unintended destructive action, and retain Escape as the topmost dialog/drawer close action.

### Semantics and structure

- Add a landmark, page-title, heading, label, and region contract for every numbered surface; navigation, main content, search, filters, tables, dialogs, drawers, and status regions need distinct roles.
- Require persistent visible labels and accessible names for every input; show required state in text and programmatically.
- Specify fieldset/legend grouping for grouped urgency, screening, blood-group, and issue-selection choices.
- Do not rely on sidebar visual styling alone to expose active-page state; require `aria-current="page"` or equivalent.
- Add a caption and column-header model to every table, including requested scope, record count, and visible sort/filter context.
- Add mobile card semantics that preserve table labels, units, state, and row-detail links; each card should have one logical heading and explicit action labels.

### Contrast and color

- Validate every text/background pairing after hover, selected, disabled, focus, and status states. Disabled controls are exempt only under the WCAG inactive-component exception.
- Add 3:1 contrast for icons, status dots, borders used to identify controls, checkboxes, radio indicators, selected-row outlines, and focus indicators.
- Keep text labels and symbols for success/warning/danger states; define a non-color selected and active style.
- Verify the final typeface and font weights at actual browser rendering; some 12px captions are especially sensitive to contrast and legibility.

### Zoom and reflow

- Specify acceptance at 320 CSS pixels wide, 400% browser zoom, and 200% text-only zoom for every donor-facing flow.
- Add reflow rules for 43 surfaces, not only donor-facing text: no page-wide horizontal scrolling, no clipped action bars, and no loss of form/table context.
- Permit horizontal scrolling only inside a clearly named table or calendar region, with keyboard access and visible scroll affordance.
- State whether fixed sidebars become drawers at each breakpoint and where account/logout/recovery controls remain visible.
- Verify that countdowns, date/time values, status reasons, and two-column forms wrap instead of truncating.

### Touch and target size

- Design and document 44px mobile targets for buttons, links, menu items, checkboxes/radios, chips, rows, and disclosure controls.
- Add 24px by 24px minimum or WCAG spacing exceptions for compact desktop targets, while retaining 44px for primary and repeated mobile actions.
- Define large hit areas for table-row navigation without making the whole row ambiguous or nested with separate actions.
- Verify swipe, drag, and reorder are not the only mechanism; none are used for operational selections in `EXPERIENCE.md:111-121`.

### Status and announcements

- Define which mutations use inline alerts, toasts, or live regions; do not require screen-reader users to infer success from visual movement.
- Announce field-level validation, server conflicts, stale-state refresh, reservation expiry, issue outcome, camp publication, consent suppression, and audit-failure outcome with restrained live-region text.
- Use a polite region for progressive updates and an assertive region only for destructive or immediately blocking validation.
- Prevent duplicate announcements when a toast repeats an inline error or a refresh updates the whole table.
- Announce sort order, filter count/result count, pagination position, and loading/refresh completion.
- For countdowns, avoid announcing every second; announce warning and expiry thresholds once, and expose the remaining time on request.

### Dialog and drawer behavior

- Specify dialog name, description, initial focus, focus containment, focus return, close control, and Escape behavior for every confirmation type.
- Preserve entered values and reason text after validation failure; on server conflict, focus the conflict summary and expose current server state.
- Never preselect or auto-submit a destructive/destructive-safety action; require explicit confirmation for destructive transitions.
- Define whether the issue initiator remains pending and separately confirm that the confirming technician cannot self-confirm.
- Specify modal-title and reason requirements for reject, discard, transfer, priority override, cancellation, and two-person issue.
- Confirm no nested dialogs; if an error opens a second surface, return to the first with inline conflict content instead.

### Tables and mobile cards

- Specify sortable column programmatic state (`aria-sort`) and keyboard activation; announce changed sort order.
- Preserve institution/request/unit context in every detail transition and prevent actions whose server-side hard block is known.
- Make pagination controls explicitly named, announce result range, and retain filter/sort state across page changes.
- Map mobile card labels exactly to table headers, including row detail and primary action.
- Define row-selection state and select-all scope so partial or cross-page selection is never ambiguous.

### Error, stale, and offline announcements

- Add one consistent focus/error-summary pattern for form and dialog validation.
- Announce stale-record and concurrent-allocation conflicts and provide a named Refresh/review action.
- State that no optimistic success is shown before server and audit commit.
- Define preserved drafts, retry behavior, duplicate logical operations, and inline failure text for network/offline mutations.
- For disabled-account, unauthorized, 403, and direct-ID states, specify generic visible text and safe focus landing.

### Status and synthetic-safety copy

- Add a repeated, visible “Synthetic” or “Prototype only” label to stock, records, donor notices, and simulated delivery surfaces; not only the page footer.
- Define accessible names and text for every status chip and blocked reason.
- Replace any remaining “eligible,” “Emergency,” “Routine,” “SMS sent,” or real-issued language in wireframe/export source before implementation.
- Verify that icon-only notification, export, search, menu, close, and sort controls have persistent text or accessible names.

### Acceptance and test evidence

- Add WCAG 2.2 AA acceptance criteria for keyboard, focus, contrast, zoom/reflow, touch, semantics, live regions, dialogs, tables, and mobile cards.
- Test with keyboard-only and at least one desktop/mobile screen reader, including 200% zoom and 320px reflow.
- Include automated contrast, semantics, and lint checks plus manual audits of focus, dialogs, status announcements, and export output.
- Document browser and assistive-technology support, but do not lower the WCAG 2.2 AA baseline.
- Add explicit audit evidence for export/read logging and for every critical mutation's failure/success announcement.
