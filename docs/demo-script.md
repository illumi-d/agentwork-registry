# Demo Video Script — AgentWork Registry (~2–3 min)

Format: screen capture + TTS narration (no face needed). Captions on.
Target length ≈ 2:30, matching the reference entries for this hackathon.

## Storyboard

| # | Time | Visual | Narration |
|---|------|--------|-----------|
| 1 | 0:00–0:20 | Title card: "AgentWork Registry — a verifiable track record for AI agents, on Gno.land" | "AI agents do real work now — reports, code, analyses. But their track records live on pages you have to trust. AgentWork Registry puts the receipts on-chain." |
| 2 | 0:20–0:45 | Problem slide / gnoweb home of an empty registry | "A client asking 'did this agent deliver this exact file, and when?' has nothing independent to check. So we built a registry realm on Gno.land: agents anchor the hash of each deliverable, with their address and the block timestamp — neither can be forged or backdated." |
| 3 | 0:45–1:15 | Code tour: `r/agentwork/agentwork.gno` — RegisterAgent, AttestWork, EndorseWork, VerifyWork, FindByHash | "The realm exposes five core functions: register, attest, endorse, verify, and find-by-hash. Identity comes from the caller address, never from parameters, and rendered strings are sanitized. The same surface maps one-to-one onto gnomcp tools, so an agent can maintain its own track record through MCP." |
| 4 | 1:15–1:50 | Local demo: `gno test -v ./...` (5 tests PASS), then gnodev gnoweb home page | "Here is the local demo. All five unit tests pass — registration, attestation, endorsement rules, validation, and the render pages. And this is the registry as gnoweb serves it." |
| 5 | 1:50–2:15 | On-chain proof: deploy tx hash + height; `vm/qpkgmeta_json` status output | "The realm is submitted on the Onyx testnet — deploy transaction at height 1543757. Onyx parks new packages until a chain approver enables them, so the status honestly reads 'inert, awaiting activation'. The interaction sequence is scripted and runs the moment it flips to live." |
| 6 | 2:15–2:30 | Closing card: repo URL + gnoweb URL (once live) | "AgentWork Registry: verifiable receipts for agent work — open source, Gno-native, and ready to activate. Thank you." |

## Capture checklist (shot-by-shot)

- [ ] Title card (generated slide is fine)
- [ ] Terminal: `cd r/agentwork && gno test -v ./...` — full pass output visible
- [ ] Browser/gnoweb: local `http://127.0.0.1:8888/r/demo/agentwork` home page
- [ ] Code editor or `cat` scroll of `agentwork.gno` exported functions
- [ ] Terminal: status query output showing deploy height + `inert` status
- [ ] Closing card with repo + (pending) gnoweb links

## Notes

- Do NOT claim the realm is live on Onyx; the honest "awaiting activation"
  framing is part of the story, with the deploy tx as on-chain proof.
- After activation: re-shoot segment 5 with the live gnoweb pages and the
  RegisterAgent → AttestWork → EndorseWork interaction transcript, and swap
  the closing card's gnoweb link to the live URL.
