## What changed

<!-- One or two sentences. -->

## Requirements covered

<!-- PRD IDs, e.g. FR-20, AC-12. -->

## How it was tested

- [ ] `bin/rails test` passes (backend)
- [ ] `npm run lint && npm run build` pass (frontend)
- [ ] Tried the flow in the browser with seeded synthetic accounts

## Safety checklist

- [ ] No real personal, patient or screening data
- [ ] Authorization and institution scope enforced in Rails, not only hidden in the UI
- [ ] Critical changes write an audit event in the same transaction
