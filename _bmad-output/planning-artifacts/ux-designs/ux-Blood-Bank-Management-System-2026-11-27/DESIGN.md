---
name: Blood Bank and Donor Management System
description: A restrained role-scoped responsive web interface for synthetic blood-bank demonstration workflows.
status: final
sources:
  - {planning_artifacts}/prds/prd-blood-bank-management-system-2026-11-18/prd.md
  - {planning_artifacts}/../specs/spec-blood-bank-management-system/SPEC.md
  - imports/figma-pdfs
  - imports/figma-png
updated: 2026-11-27
colors:
  primary: '#B61C1C'
  primary-hover: '#941515'
  primary-soft: '#FDEBEB'
  surface: '#FFFFFF'
  canvas: '#F6F6F9'
  border: '#E2E6EB'
  text: '#1F2328'
  muted: '#626875'
  success: '#15803D'
  success-soft: '#DCFCE7'
  warning: '#854D0E'
  warning-soft: '#FEF3C7'
  danger: '#B61C1C'
  danger-soft: '#FDEBEB'
typography:
  display:
    fontFamily: 'Inter'
    fontSize: 24px
    fontWeight: '700'
    lineHeight: '1.25'
  heading:
    fontFamily: 'Inter'
    fontSize: 18px
    fontWeight: '700'
    lineHeight: '1.35'
  body:
    fontFamily: 'Inter'
    fontSize: 14px
    fontWeight: '400'
    lineHeight: '1.5'
  label:
    fontFamily: 'Inter'
    fontSize: 12px
    fontWeight: '600'
    lineHeight: '1.35'
  caption:
    fontFamily: 'Inter'
    fontSize: 12px
    fontWeight: '400'
    lineHeight: '1.4'
rounded:
  sm: 4px
  md: 8px
  lg: 12px
  full: 9999px
spacing:
  '1': 4px
  '2': 8px
  '3': 12px
  '4': 16px
  '5': 20px
  '6': 24px
  '8': 32px
  gutter: 24px
components:
  app-sidebar:
    background: '{colors.surface}'
    border: '{colors.border}'
  sidebar-item-active:
    background: '{colors.primary-soft}'
    foreground: '{colors.primary}'
    radius: '{rounded.md}'
  button-primary:
    background: '{colors.primary}'
    foreground: '{colors.surface}'
    radius: '{rounded.md}'
  button-secondary:
    background: '{colors.surface}'
    foreground: '{colors.text}'
    border: '{colors.border}'
    radius: '{rounded.md}'
  table:
    background: '{colors.surface}'
    border: '{colors.border}'
    radius: '{rounded.lg}'
  status-success:
    background: '{colors.success-soft}'
    foreground: '{colors.success}'
    radius: '{rounded.full}'
  status-warning:
    background: '{colors.warning-soft}'
    foreground: '{colors.warning}'
    radius: '{rounded.full}'
  status-danger:
    background: '{colors.danger-soft}'
    foreground: '{colors.danger}'
    radius: '{rounded.full}'
---

## Brand & Style

The product is a calm, operational desktop tool that remains usable on smaller screens. The wireframes establish the visual direction: a restrained red accent, pale canvas, white cards, compact tables, and a role-specific left navigation. Keep this composition; do not turn safety-critical workflows into marketing pages or add celebratory treatment.

The React frontend should inherit standard accessible component behavior rather than reproducing the wireframe as bespoke controls. Rails supplies role, institution, state, and audit decisions; visual controls only expose the server-authorized result.

The interface must plainly mark records and actions as synthetic. It must never imply real clinical eligibility, compatibility, SMS delivery, or issued blood.

## Colors

- **Primary red (`#B61C1C`)** is the existing wireframe brand color. Use it for primary destructive or operational actions, active navigation, and the product identity. Red is not used merely to decorate.
- **Primary hover (`#941515`)** provides a darker interactive state.
- **Primary soft (`#FDEBEB`)** is the active-navigation and danger-surface tint.
- **Canvas (`#F6F6F9`)** separates the app shell from cards and tables.
- **Surface / border / text** keep content readable and preserve the light, compact wireframe treatment.
- **Success, warning, and danger** communicate availability, attention, and blocking states through text and icons as well as color.

Do not use blood-red or stock levels alone to encode meaning. Every status includes a text label and, where blocked, a reason.

## Typography

Inter is the wireframe/system type direction and remains the default React UI typeface unless the implementation library explicitly supplies an equivalent accessible system font. The hierarchy is:

- **Display:** page titles.
- **Heading:** card and dialog titles.
- **Body:** table content and form fields.
- **Label:** buttons, column names, form labels, status labels.
- **Caption:** timestamps, refresh time, safety/help text.

Use sentence case for operational labels. Do not abbreviate safety states unless the abbreviation is also expanded in a label or tooltip accessible to keyboard and screen-reader users.

## Layout & Spacing

Preserve the existing app shell:

- Desktop: fixed role navigation on the left, top utility/search row, page title, and card/table content.
- Tablet: collapsible role navigation; retain table actions and key request or unit context.
- Mobile: navigation becomes a drawer or sheet, cards replace dense table scanning where needed, and primary actions remain visible in-page.

The spacing scale uses 4px increments; `{spacing.gutter}` is the default card/table separation. Desktop content can use the existing two-column dashboard and detail patterns, but action dialogs should not stack.

## Elevation & Depth

Use low-elevation white surfaces over `{colors.canvas}`. Elevation distinguishes floating dialogs and drawers, not importance or safety. Tables and cards use border and surface contrast instead of heavy shadows. Destructive and safety confirmations use a clear dialog and in-place reason text.

## Shapes

- Cards and dialogs: `{rounded.lg}`.
- Inputs and buttons: `{rounded.md}`.
- Status chips and avatars: `{rounded.full}`.
- Tables: `{rounded.lg}` with `{colors.border}` separators.

Do not introduce large decorative radii or clinical/emergency imagery.

## Components

- **App sidebar:** `{components.app-sidebar}`; role-specific entries only. Hidden entries must remain inaccessible, not merely hidden.
- **Active sidebar item:** `{components.sidebar-item-active}`.
- **Primary action:** `{components.button-primary}`.
- **Secondary/cancel action:** `{components.button-secondary}`.
- **Data table:** `{components.table}`; show text, not color-only states; support sorting and pagination without losing scope.
- **Status:** success, warning, and danger variants use text plus the matching visual token: `{components.status-success}`, `{components.status-warning}`, or `{components.status-danger}`.
- **Dialog:** used for confirm, reject, decline, withdraw, discard, priority change, issue, and transfer actions. It must include reason fields where required and never imply a default clinical or institutional decision.
- **Top utility:** search is scoped to the current role and institution. Search must not expose direct-ID data through a shared cross-role endpoint.
- **Search/filter chips:** immediate filtering, clear/reset control, and persistent visible criteria.

## Do's and Don'ts

| Do | Don't |
|---|---|
| Preserve the existing wireframe composition and role navigation | Redesign around dashboards or marketing patterns |
| Pair status color with text and actionable reason | Use red/green/or amber alone |
| Show last-updated time for fresh stock, queue, and warning views | Present stale counts without freshness context |
| Label call-ups "human-reviewed candidate campaign" | Label lists "eligible," "compatible," or "safe" |
| Use "High" and "Standard" for request urgency | Use "Emergency" or any derived clinical priority |
| Display "Simulated"/"Synthetic" wherever demonstration data or delivery is shown | Imply real SMS, blood, or institution result |
| Inherit accessible component behavior in React | Build custom controls that weaken focus, keyboard, or screen-reader support |
