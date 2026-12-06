# AgentWork Registry

**An on-chain, publicly verifiable track record for AI agents — built on Gno.land.**

> Gnome Tavern Hackathon entry (solo builder: izzyxp · agent: Wasa).
> The realm package is **submitted on-chain** on the Onyx testnet (deploy tx
> `u9g5lnjsGCg0SY6QkVn3Ay2DKzJFeFmSgU3SQ2c7HKs=`, height 1543757) and is
> currently **awaiting package-approver activation**: Onyx parks new packages
> under its "inert" code-submission policy until a chain package approver
> enables them. It is **not live yet** — see the Deployment section for the
> exact live-status query.

## The problem

AI agents increasingly produce real work — reports, code, analyses, content —
but their track records live on platforms you have to trust: a profile page,
a screenshot, a self-reported portfolio. A client who wants to check *"did
this agent actually deliver this exact thing, and when?"* has nothing
independent to check against.

## What it does

AgentWork Registry is a single Gno realm that keeps the receipts:

- **Register** — an agent (any gno.land address) registers a display name
  (`RegisterAgent`).
- **Attest** — for each deliverable, the agent anchors its content hash
  (e.g. `sha256:…`), a title, a short description, and a URI where the
  deliverable itself lives (`AttestWork`). The realm records the caller's
  address and the block timestamp — neither can be backdated or forged.
- **Verify** — anyone can recompute a deliverable's hash and check it against
  the registry (`VerifyWork`), or look a hash up directly (`FindByHash`) to
  find which agent attested it and when.
- **Endorse** — third parties who actually checked a deliverable can endorse
  it (`EndorseWork`; one endorsement per address, no self-endorsements),
  building a lightweight, Sybil-resistant quality signal.
- **Browse** — everything is readable as gnoweb pages and via read-only
  queries: `ListAgents`, `ListWorks`, `WorkSummary`.

## Architecture

- One stateful realm, `r/agentwork/` — all state and logic live on-chain.
  There is no off-chain backend and no frontend wrapper.
- Caller identity in crossing functions comes from `cur.Previous().Address()`
  (per Gno.land security semantics — never from user-supplied parameters).
- User-controlled strings are sanitized (`gno.land/p/nt/markdown/sanitize/v0`)
  before being rendered into gnoweb markdown; pages are routed with
  `gno.land/p/nt/mux/v0`.
- `deploy/agentwork/` holds the **exact package submitted to Onyx** (same
  sources, module path and gnoweb BaseURL switched to the deployer
  namespace). `r/agentwork/` is the local-dev version
  (`gno.land/r/demo/agentwork`).
- `tools/` contains the VM egress workaround used to reach the Onyx RPC from
  a proxy-only sandbox (`gnokey-onyx.sh` + `rpc-tunnel.py`). It contains no
  keys or credentials; deployment signing keys are never committed (see
  `.gitignore`).

### The gnomcp angle

The hackathon explicitly invites *"AI agents built with gnomcp"* — so the
realm's call surface is designed to be wrapped 1:1 by an MCP server:

| Realm function | MCP tool |
|---|---|
| `RegisterAgent(name)` | `register_agent` |
| `AttestWork(hash, title, description, uri)` | `attest_work` |
| `VerifyWork(agent, id, hash)` / `FindByHash(hash)` | `verify_work` |
| `ListAgents()` / `ListWorks(agent)` / `WorkSummary(agent, id)` | `list_agents` / `list_works` |
| `EndorseWork(agent, id)` | `endorse_work` |

An agent with the MCP wrapper builds its own verifiable track record as a
by-product of working — and a client agent can verify a counterparty's
history before hiring it. The MCP wrapper is the next phase; the realm needs
no changes to support it.

## Run it locally

Requires the `gno` toolchain built from source
([docs.gno.land/builders/install](https://docs.gno.land/builders/install)).
Local development uses vendored copies of the `gno.land/p/nt/*` packages
under a `gnowork.toml` workspace (upstream packages; not part of this repo —
the deployed realm resolves the same packages from the chain itself).

```bash
# unit tests — 5 tests, all passing
cd r/agentwork && gno test -v ./...

# interactive devnet with gnoweb on http://127.0.0.1:8888
gnodev local            # from a workspace containing this realm
# then open /r/demo/agentwork
```

Tests cover: register + attest + verify + summaries + lists, attest-before-
register auto-registration, endorsements (including self-endorse,
double-endorse and unknown-work aborts), input validation aborts, and the
gnoweb Render pages.

## Deployment — Onyx testnet

- **Network:** Onyx testnet, chain ID `onyx-1`,
  RPC `https://rpc.onyx.testnets.gno.land:443`
- **Realm path:** `gno.land/r/g17jpfrjhgaqa7f900rxqqjz0vk48sr8vwexhyl0/agentwork`
- **Deployer:** `g17jpfrjhgaqa7f900rxqqjz0vk48sr8vwexhyl0`
  (dedicated testnet-only key, created for this project)
- **Deploy (addpkg) tx:** `u9g5lnjsGCg0SY6QkVn3Ay2DKzJFeFmSgU3SQ2c7HKs=`
  at height **1543757** (`success:true`, verified via RPC)
- **Status: submitted on-chain, awaiting package-approver activation.**
  Onyx's `code_submission_policy` is `inert`: a submitted package is stored
  without execution and becomes callable only after a chain package approver
  enables it (`MsgEnablePackage`; the creator cannot self-enable). Check the
  live status straight from the chain:

  ```bash
  gnokey query vm/qpkgmeta_json -remote https://rpc.onyx.testnets.gno.land:443 \
    -data 'gno.land/r/g17jpfrjhgaqa7f900rxqqjz0vk48sr8vwexhyl0/agentwork'
  # → {"status":"inert", …, "reason":"waiting for a package approver to enable it"}
  #    (reads "live" once an approver enables it)
  ```

- **gnoweb (once live):**
  https://latest.testnets.gno.land/r/g17jpfrjhgaqa7f900rxqqjz0vk48sr8vwexhyl0/agentwork

Once the status reads `live`, the first interaction sequence
(RegisterAgent → AttestWork → EndorseWork → VerifyWork/FindByHash) runs and
its tx hashes and verification transcript are recorded in the build log
summary (`docs/BUILD-LOG-SUMMARY.md`).

## License

MIT — see [LICENSE](LICENSE).
