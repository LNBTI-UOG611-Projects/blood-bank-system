## What changed

<!-- One or two sentences. -->

## Requirements covered

<!-- PRD IDs, e.g. FR-20, AC-12. -->

## How it was tested

- [ ] `rails test` passes (backend), once tests exist
- [ ] `npm run lint && npm run build` pass (frontend)
- [ ] Tried the flow in the browser with synthetic data

## Safety checklist

- [ ] No `.env`, `master.key`, `tmp/`, `log/` or `node_modules` files in this PR

- [ ] No real personal, patient or screening data
- [ ] Authorization and institution scope enforced in Rails, not only hidden in the UI
- [ ] Critical changes write an audit event in the same transaction
