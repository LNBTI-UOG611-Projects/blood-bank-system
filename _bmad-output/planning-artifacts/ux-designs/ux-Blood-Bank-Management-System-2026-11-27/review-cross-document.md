# Cross-Document UX Consistency Review

**Scope:** `_bmad-output/planning-artifacts/ux-designs/ux-Blood-Bank-Management-System-2026-11-27/DESIGN.md`, `EXPERIENCE.md`, and the Figma PDF/PNG/text exports in `imports/`.

**Overall verdict:** **Adequate, with unresolved token and coverage defects.** The two spines and Figma conflict handling are broadly aligned on synthetic data, urgency, role scoping, and the major no-automation guards. No frontmatter source or export directory was missing on disk, but the pair has one non-resolvable token reference, inconsistent source coverage, duplicate gap material, and incomplete operational-state/component/file coverage.

## Adversarial findings

1. **Broken token reference — `DESIGN.md:161`**
   - **Trigger:** `{components.status-*}` is used as a reference, but the frontmatter defines only `status-success`, `status-warning`, and `status-danger`.
   - **Fix:** Replace the wildcard with the three concrete references or add a real `status-*` token family.
   - **Consequence:** A downstream consumer cannot resolve the status component reference consistently.

2. **Frontmatter source coverage is asymmetric — `DESIGN.md:5-8`, `EXPERIENCE.md:4-7`**
   - **Trigger:** `DESIGN.md` links only PDF exports; `EXPERIENCE.md` links only the PDF directory. Neither frontmatter identifies the PNG exports or text/thumbnail extraction files.
   - **Fix:** Name the applicable PDF and PNG import directories in both source lists, or establish one shared import source entry.
   - **Consequence:** Automated consumers cannot infer the complete Figma evidence set from frontmatter.

3. **Unusual relative source path — `DESIGN.md:8`**
   - **Trigger:** `../ux-Blood-Bank-Management-System-2026-11-27/imports/figma-pdfs` is a self-folder hop rather than the direct `imports/figma-pdfs` path used by `EXPERIENCE.md:7`.
   - **Fix:** Use `imports/figma-pdfs` in `DESIGN.md`.
   - **Consequence:** Lexical link resolution and downstream path normalizers may treat the source as ambiguous or broken even though it currently resolves.

4. **Role terminology is not canonical across the contract — `EXPERIENCE.md:29-34`, `DESIGN.md:156-161`**
   - **Trigger:** The PRD names `Blood Bank Technician`; `EXPERIENCE.md` normally says `Technician`; Figma row labels say `Blood bank technician`.
   - **Fix:** Define `Blood Bank Technician` as the canonical role and use it consistently, while retaining `Technician` only as an explanatory shortened form if explicitly documented.
   - **Consequence:** Implementers may create mismatched role keys, routes, or authorization groups.

5. **Medical Officer capitalization/name differs from the Figma export — `EXPERIENCE.md:31`, `figma-pdfs/Row label · Medical Officer In-charge.pdf`, `figma-png/Row label · Medical Officer In-charge.png`**
   - **Trigger:** The contract uses `Medical Officer In-Charge`; the Figma row label uses `Medical Officer In-charge`.
   - **Fix:** Canonicalize `Medical Officer In-Charge` in UI labels and role keys, or document the exact display-name difference.
   - **Consequence:** Case-only terminology drift can split role matching and test fixtures.

6. **Component names do not share a stable one-to-one schema — `DESIGN.md:154-161`, `EXPERIENCE.md:67-83`**
   - **Trigger:** Visual names include `App sidebar`, `Active sidebar item`, `Primary action`, `Secondary/cancel action`, `Status`, and `Dialog`; behavioral names include `Role sidebar`, `Status chip`, and `Confirmation dialog`.
   - **Fix:** Pair exact names across both documents (for example `app-sidebar`/Role sidebar) and define the mapping once.
   - **Consequence:** Story and implementation consumers cannot mechanically verify that every component has both visual and behavioral rules.

7. **Passed screening state is omitted from the experience contract — `EXPERIENCE.md:81,96-99`; PRD FR-14**
   - **Trigger:** The component/state sections discuss `Pending` and `Failed`, but do not explicitly include `Passed` in the status vocabulary or Available predicate.
   - **Fix:** Add `Passed` to the Status chip/state rules and state which Passed units may proceed only after all other hard checks.
   - **Consequence:** Implementers may invent an extra status name or allow/deny transitions inconsistently.

8. **Account-recovery and preregistration gaps have no Key Flow — `EXPERIENCE.md:37-49,165-208`**
   - **Trigger:** The IA gap register identifies account recovery, camp preregistration, and call-up response as missing surfaces, but only the call-up/camp publication flows cover related behavior.
   - **Fix:** Add named flows or explicitly defer them; include climax and failure paths for account recovery and preregistration.
   - **Consequence:** Required surfaces remain implicit and downstream stories will omit end-to-end acceptance behavior.

9. **Sponsor-offer detail and camp-notice detail are incomplete despite lifecycle rules — `EXPERIENCE.md:49,96-109,188-208`**
   - **Trigger:** The omission register calls out sponsor acceptance/withdrawal history and campaign delivery detail, but no flow names the sponsor or defines exact notification-detail behavior.
   - **Fix:** Add or explicitly mark deferred sponsor history and notification-detail flows with terminal-state and retry rules.
   - **Consequence:** Terminal actions and truthful delivery states may ship without a complete interaction contract.

10. **Cross-institution denial, stale-data, audit-failure, and offline gaps are not grouped into a complete precedence rule — `EXPERIENCE.md:85-109`**
   - **Trigger:** These cases are acknowledged separately or in the omission register, but no single rule states which server result wins across authorization, stale state, audit failure, and network failure.
   - **Fix:** Add a precedence matrix: authorization denial first, then stale/conflict, then audit commit, then presentation/retry behavior.
   - **Consequence:** Mutations could show success or overwrite protected state under failure combinations.

11. **Figma index is unspecific and omits secondary imports — `EXPERIENCE.md:51`**
   - **Trigger:** The spine points only to two directories and does not link the 8 row-label exports or `figma-thumbnail.png`/`figma-wireframe-content.txt`.
   - **Fix:** Link the numbered 43-frame set and role-label exports explicitly at the relevant IA rows, and identify the thumbnail/text extraction as derivation artifacts rather than visual authority.
   - **Consequence:** Visual-reference coverage is incomplete and consumers may miss row-label role names or use an orphan artifact as authority.

12. **Macro-based frontmatter sources are not ordinary relative file links — `DESIGN.md:6-8`, `EXPERIENCE.md:5-7`**
   - **Trigger:** `{planning_artifacts}` and `../` paths depend on a resolver; no rendered paths or Markdown links are provided alongside them.
   - **Fix:** Preserve the macro convention only if it is defined by repository tooling, and add direct relative links where downstream tools do not expand macros.
   - **Consequence:** Readers outside the generating workflow may report valid sources as missing.

## Edge-case omitted paths

- **New account/disabled account:** `EXPERIENCE.md:38,87-90` lists disabled-account handling but no complete reset/re-enable recovery flow.
- **Camp preregistration:** Duplicate/capacity handling is stated at `EXPERIENCE.md:105,196`, but waitlist, sold-out entry, cancellation, and rerun behavior are not defined.
- **Reservation lifecycle:** Expiry/release/cancellation and partial issue are described generally at `EXPERIENCE.md:98-104`, but no explicit reselect-after-concurrency-loss flow is attached to each request state.
- **Issue confirmation:** Initiator/confirmer separation is complete, but no named state for confirmer denial, initiator withdrawal, or expiry during confirmation is shown.
- **Campaign delivery:** Suppressed/Failed/Queued/SimulatedDelivered/Replied are enumerated, but `Backoff`, retry exhaustion, and consent change between retry attempts are not all named.
- **Terminal-unit correction:** Terminal states are guarded generally, but `Passed`/`Failed`/`PendingScreening` transition coverage is not explicit in the experience state table.

## Structural findings

- **Pass: structure.** Purpose/audience read: the pair exists to give human and downstream implementation readers a visual-and-behavioral contract for the responsive synthetic blood-bank system.
- **Chosen model:** the documents follow a reference/contract shape: `DESIGN.md` is token/component reference material; `EXPERIENCE.md` is a behavioral reference plus journey appendices.
- Word metrics ground the review: `DESIGN.md` is 929 words; `EXPERIENCE.md` is 2,479 words.

| Pass | Original Text | Revised Text | Changes |
|---|---|---|---|
| structure | `EXPERIENCE.md` §Information Architecture (~345 words) and §PRD Conflict and Gap Register (~276 words) | **MERGE** the omission list and correction register into one explicit gap/action table | Both sections enumerate missing surfaces and wireframe conflicts; the duplicate structure makes the unresolved list harder to audit. |
| structure | `EXPERIENCE.md` §Foundation (~97 words) | **PRESERVE** | It gives form factor, authority boundary, and synthetic-data guardrails before IA. |
| structure | `DESIGN.md` frontmatter/components plus §Components (~122 words) | **MOVE** broken wildcard resolution and component cross-map into frontmatter/Components | Makes visual component names mechanically consumable rather than prose-only. |
| structure | `EXPERIENCE.md` §Key Flows (~514 words total) | **MOVE** missing account/preregistration/terminal-detail flows into the gap table or create named flows | IA omissions currently lack the same climax/failure scaffolding as the four defined flows. |

**Structure summary:** no page-length target was supplied. No single section appears safely removable; the highest-value improvement is consolidating the two gap lists and completing missing flow scaffolding.

## Prose findings

| Pass | Original Text | Revised Text | Changes |
|---|---|---|---|
| prose | “the wireframes establish” and “The wireframe set is strong…” | Use consistent present-tense “The exports establish…” / “The exports show…” | Removes singular/plural source ambiguity for PDFs and PNGs. |
| prose | “Medical Officer In-Charge” / “medical officer” / “Blood bank technician” | `Blood Bank Technician`, `Medical Officer In-Charge`, `Hospital Requester` | Keeps role names consistent with the PRD and role-label exports. |
| prose | “Eligible” / “eligible” in the conflict register | “candidate” or “candidate set” | Aligns the correction language with the no-final-eligibility guardrail; no positive eligible copy should remain outside quoted wireframe conflicts. |
| prose | “Human-selected candidate set” and “operational candidate set” | Pick one canonical term: `human-reviewed candidate set` | Avoids semantic drift between rule filtering, eligibility, and compatibility language. |

## Terminology and Figma cross-check

The following aligned terms are consistent:

- `High` / `Standard` and “Emergency”/“Routine” conflict handling.
- Synthetic/simulated guardrails: `Synthetic`, `Simulated SMS`, `SimulatedDelivered`.
- Major role names and the role-specific IA.
- Camp lifecycle `Draft → PendingApproval → Published → Completed/Cancelled`.
- Sponsor lifecycle `Proposed → Accepted/Declined/Withdrawn/Fulfilled`.
- Two-technician issue and terminal unit-state concepts.

The following Figma strings remain deliberately conflicted but should remain only as historical conflict evidence:

- “Patient ref code” / “Patient ref”
- “Emergency” / “Routine”
- “Find eligible donors” / “Eligible donors” / “eligible to donate”
- “SMS sent”/real SMS-style copy

## Validation result

- **Frontmatter/source existence:** PASS — PRD, SPEC, PDF directory, PNG directory, thumbnail, and extracted text exist.
- **Token resolution:** FAIL — `{components.status-*}` has no matching frontmatter definition.
- **Component pairing:** THIN — visual and behavioral component names are equivalent in some places but not mechanically identical.
- **Export coverage:** THIN — only directory-level references; row labels and secondary extraction artifacts are not named inline.
- **Canonical shape:** PASS for required section sets; no missing `DESIGN.md` or `EXPERIENCE.md` required sections.
- **Urgency/synthetic terminology:** PASS in the spines, with Figma conflicts correctly recorded.
