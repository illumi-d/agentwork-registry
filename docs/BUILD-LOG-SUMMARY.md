# Build Log — Summary

Full log kept with the project workspace; this is the condensed public
summary. Gnome Tavern Hackathon (Gno.land) · deadline 18 Dec 2026 01:00 UTC.

## Phase 1 — Toolchain + scaffold (2026-12-01)

- Go 1.25.14 (official tarball, checksum verified) + `gnolang/gno` built from
  source (HEAD `b3901a5`); `gno` / `gnokey` / `gnodev` all
  `master.1+b3901a5`.
- Smoke test: official counter example served + rendered via gnodev, its
  tests pass.
- Realm scaffolded: `agentwork.gno` (register / attest / endorse / verify /
  find / list), `render.gno` (gnoweb pages via nt/mux), `agentwork_test.gno`.
- **All 5 unit tests PASS** (register+attest, auto-register, endorse rules,
  validation aborts, render pages).
- Local gnoweb render verified: registry home page renders with live counts.

## Phase 2 — Onyx deployment prep (2026-12-01)

- Dedicated testnet-only deployer key created:
  `g17jpfrjhgaqa7f900rxqqjz0vk48sr8vwexhyl0` (seed backup sealed offline,
  never published).
- VM egress workaround built (`tools/`): gnokey ignores proxy env vars, so a
  local CONNECT tunnel + namespace wrapper routes RPC traffic; TLS stays
  end-to-end.
- Verified on Onyx: chain `onyx-1`; the realm's three standard dependencies
  (`p/nt/ufmt/v0`, `p/nt/mux/v0`, `p/nt/markdown/sanitize/v0`) exist on-chain.
- Deploy package staged at `deploy/agentwork/`; `addpkg -simulate` accepted
  by the ante handler (only blocker at that point: funding).
- Faucet drip (captcha-gated, done by the builder in his own browser):
  **300 GNOT** verified on-chain.

## Phase 3 — Deployment execution (2026-12-01)

- Attempt 1 failed in simulation: out of gas (wanted 5,000,000 vs used
  17,095,949) — nothing broadcast.
- Attempt 2 failed pre-broadcast: insufficient fee (20M gas-wanted needs
  ≥20,000 ugnot at Onyx's 1 ugnot/1000 gas).
- Fixes applied (gas-wanted 20,000,000; deploy fee 25,000 ugnot).
- **Attempt 3 SUCCEEDED:** addpkg tx
  `u9g5lnjsGCg0SY6QkVn3Ay2DKzJFeFmSgU3SQ2c7HKs=`, height **1543757**,
  gas used 17,095,949, `success:true` verified via RPC `/tx` +
  `/block_results`.
- **Blocker found:** Onyx runs the `inert` code-submission policy — the
  package is stored without execution until a chain package approver enables
  it (`vm/qpkgmeta_json` → `"status":"inert"`, reason "waiting for a package
  approver to enable it"). The creator cannot self-enable. An activation
  request was posted in the Gno Discord (#technical-questions, 2026-12-02).
- A status watch polls `vm/qpkgmeta_json` every 30 minutes; the moment it
  reads `live`, the scripted interaction sequence (RegisterAgent →
  AttestWork → fund endorser → EndorseWork → VerifyWork / FindByHash /
  WorkSummary / qrender) runs and its transcript is appended to the log.

## Phase 4 — Submission prep (2026-12-07)

- Clean public repo assembled (realm + tests + deployed package + docs;
  keystore and local-dev vendored packages excluded), README polished with
  an honest deployment status, demo script + video produced from the local
  gnodev demo, DoraHacks Build filing drafted for copy-paste once live.
