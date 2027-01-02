# WQC system architecture (current implementation)

- **Status:** Working spec — live component map
- **Tier:** B (implementation snapshot)
- **Verified:** 2027-01-02
- **Verified against:** `wqc-orchestrator@8120d05` on `main` (the refusal rule's judgement, with `WQC_MINING_POOL_ADDRESS` or `WQC_REFUSAL_RECORD`: the Redis keys `pool:presence:first_read` and `pool:operator:first_seen`; epoch record version 3). Prior snapshot: `wqc-orchestrator@b3ebbb0` on `main` (the refusal record, with `WQC_MINING_POOL_ADDRESS` or `WQC_REFUSAL_RECORD`: the Redis keys `pool:cap:history`, `pool:cap:limit`, `pool:cap:limits`, `pool:cap:hold_ms` and `pool:window:selected_at`; `POST /api/v1/pool/capability-limit`; epoch record version 2). Prior snapshot: `wqc-orchestrator@51afee6` on `main` (the ledger's open-task reservations, `open_locked` and `open_locks`, and the usable stake, free stake plus `open_locked`; a client dispatch's move from open reservations, returned on release; the window's stake snapshot under `task:{task_id}:bid_session:stake`). Prior snapshot: `wqc-orchestrator@157b630` on `main` (the Mining Pool's epoch record, with `WQC_MINING_POOL_ADDRESS`: presence, speed and `G_raw` kept in the content store, its hash posted with the next epoch, and `GET /api/v1/pool/record/{epoch}` with its two files; the Pool's implementation status is kept in [`economics.md`](economics.md) §6.9). Prior snapshot: `wqc-orchestrator@7524d0c` on `main` (the Mining Pool's open tasks and their receipts, and `GET /api/v1/pool/exempt`). Prior snapshot: `wqc-orchestrator@43bb462` `wqc-core@bfc3880` `wqc-node@f910be2` `wqc-stark-engine@db2f909` on `main` (step 5 and Seal, §4.1: an opt-in contraction proof phase, `WQC_CPROOF_ENABLED`, proves a network tree's slices in jobs of `cproof` dispatches; held majority rewards paid or burnt by the proof; R_cproof 80% / 20% burnt; the receipt's proof job and `:cproof_burn` entries). Prior snapshot: `wqc-orchestrator@a204cc3` `wqc-core@7a67a3e` on `main` (Spot checks: a v1 slice checked when its reference fits `WQC_SPOT_CHECK_MAX_MIB`, trees included and sliced trees not; the reference asked for no leaf STARK, `skip_proof`). Prior snapshot: `wqc-orchestrator@8dcb37b` on `main` (§4.1: a v2 leaf's majority paid 80% of its `TotalFee`, no `R_pcs`, nothing refunded of it). Prior snapshot: `wqc-orchestrator@37c8637` on `main` (§4.1: a v2 leaf priced by its dense state and proof rows, with no gate term, in the quote, the escrow and settlement). Prior snapshot: `wqc-orchestrator@ea76ac8` on `main` (steps 3 to 6 and Seal, §4 and §4.1: a sliced network tree's `2^k` slices, only the all-zero slice proved and given a PCS, votes on the slice grid, the slices' sum at the manifest's top level, unproved slices at 60% in the quote). Prior snapshot: `wqc-orchestrator@3db31d3` on `main` (Recovery, a result given up after its vote was taken with its timeout left is remembered too; lost results are kept 35 minutes past the longest wait). Prior snapshots: `wqc-orchestrator@157d8ec` on `main` (Recovery, a result dropped on the orchestrator's own store error before its vote was taken is remembered, and its node's timeout is not slashed); `wqc-orchestrator@87b48e7` on `main` (Spot checks, a reference has its sub-task's timeout and a vote waits for it at most 60 s from its arrival). Prior snapshots: `wqc-orchestrator@f3a98eb` on `main` (§4.1, the 40% compute part is shared equally by the `required_votes` majority nodes, so a slice costs its `TotalFee` whatever the quorum); `wqc-orchestrator@d8b4e2d` `wqc-core@6c44c29` on `main` (Recovery, an `expectation` result whose values are not named by the dispatched observable ids, each once, is refused and counted; §3, a leaf STARK is v2 or v1; §4.1, a quote prices `shots` and the Pauli terms of `observables`). Prior snapshot: `wqc-orchestrator@0efa262` `wqc-node@528447e` `wqc-miner@65da2a2` `world-qc-docker@76abbd3` on `main` (the public reads handled 32 at once, past them 503 with `Retry-After`; a node's admin HTTP on `WQC_HTTP_HOST`, the loopback under the miner; the dashboard published on the host's loopback only). Prior snapshots: `wqc-orchestrator@6306d32` on `main` (a verifier that panics on a result's proof or on a leaf PCS logs an alert and counts against no node; a banned node's leaf PCS is taken as its refusal). Prior snapshots: `wqc-core@fc7db42` `wqc-orchestrator@09508a7` on `main` (bit 16 required of every task computed by v1 leaves, so a core from before it does not bid on one). Prior snapshots: `wqc-core@9cffc03` `wqc-orchestrator@9316837` on `main` (a core change that alters results comes with a required capability bit; v1 results the same bits on every platform since `wqc-core@cf853dd`). Prior snapshots: `wqc-orchestrator@3e79549` `wqc-core@bfd0f29` on `main` (spot checks need a reference unless off; a sample reference kept as its digest; the reference's `core_build` reported); `wqc-orchestrator@a8d1832` `wqc-core@653b11a` on `main` (spot checks replace the trapdoor audit); `wqc-p2p-proxy@bd26bb2` `wqc-orchestrator@5cccb2b` on `main` (an unknown peer's large result or PCS body is refused; awaited answers are admitted first); `wqc-orchestrator@f12d0ac` `wqc-p2p-proxy@92e87ce` on `main` (each payment and each burn settlement one Redis transaction; a refund recorded, and the receipt written again by the sweeper); `wqc-orchestrator@f4b7156` `wqc-p2p-proxy@92e87ce` on `main` (large inbound bodies admitted by spare memory); `wqc-orchestrator@8125ba5` `wqc-p2p-proxy@eaef4ba` on `main` (inbound frames decoded once, results handled a few at a time; socket 0600; v1 counts not reported distribution-bound; one open-call nominee); `wqc-orchestrator@0006608` on `main` (a result of another type refused; refusals for what a node sent suspend its bids for a while; open-call refusals only from the nominee); `wqc-orchestrator@1b0b680` on `main` (each vote judged from quorum on; tie-breakers budgeted with recoveries; no vote judged on a finished task); `wqc-orchestrator@6705ab7` on `main` (votes held for a result check indexed and swept; a slice's winner named from its Redis records, again before compose if missing); `wqc-orchestrator@050a0c5` on `main` (every node's slice proof kept in CAS under `slice-proofs/`, Redis keeps its SHA-256); `wqc-orchestrator@ee6f27f` on `main` (completed tasks' slice proofs deleted; settlement log capped at 20,000); `wqc-orchestrator@1c9a022` on `main` (atomic burn reservation, saturating gas, trap rewards on the receipt); `wqc-orchestrator@6f8c488` on `main` (settlement prices a leaf on its escrow's quoted peak); `wqc-orchestrator@a30e754` on `main` (stake, slash and reward bound to the dispatch's operator; confiscations burned); `wqc-orchestrator@2ea3784` on `main` (an escrow sweeper settles what finalize could not); `wqc-orchestrator@be7da58` on `main` (a result accepted and a leaf PCS paid once); `wqc-orchestrator@a76a673` on `main` (payment from the dispatched sub-task, within the escrow; one trap held in escrow); `wqc-orchestrator@73c820c` `wqc-p2p-proxy@0fbbe8b` on `main` (all orchestrator P2P goes through the proxy); `wqc-orchestrator@5ab2922` on `main` (every quote is one slice); `wqc-orchestrator@c306dfe` on `main` (scalar quote is one leaf or rejected); `wqc-orchestrator@206493a` on `feature/contraction-tree` (exact-tree dispatch and quote). Component map prior snapshot: 2026-08-19, `wqc-orchestrator` `wqc-core` `wqc-node` `wqc-p2p-proxy` `wqc-composer` `wqc-stark-engine` `wqc-snark-wrap` `wqc-contracts`
- **Audience:** Implementers and operators who need the current component map
- **Related:** [`architecture.md`](architecture.md) — the target-state spec (sovereign network), [`economics.md`](economics.md), [`contraction-tree.md`](contraction-tree.md), [`zk-STARK.md`](zk-STARK.md), [`zk-SNARK.md`](zk-SNARK.md), [`../examples/E2E.md`](../examples/E2E.md), [`../whitepaper/WHITEPAPER_0.6_en.md`](../whitepaper/WHITEPAPER_0.6_en.md)

> This document describes the **current** WQC stack as implemented: a single orchestrator,
> a permissionless worker swarm, a remote composer that seals a root STARK, and optional
> on-chain settle / SNARK-wrap finalize paths.
> It is a snapshot of the system as it exists today and will be updated as the
> implementation moves toward the target architecture. For the finished-system
> specification, see [`architecture.md`](architecture.md).

Out of scope here: DHT multi-orchestrator, physical QPU backends, and marketing-site wiring.
On-chain settlement is in scope as an **opt-in** path (devnet Anvil overlays): optimistic
`SettlementCommit`, or thin wrap `SettlementV2` behind `WQC_SETTLE_VALIDITY_PROOF`.

---

## 1. Components

| Component | Kind | Role |
| --- | --- | --- |
| **wqc-orchestrator** | Daemon | HTTP client API, compact-register slicing, bid lottery, dispatch, quorum, leaf-PCS nomination, FFI verify, compose enqueue, manifest seal |
| **wqc-p2p-proxy** | Daemon (sidecar) | rust-libp2p endpoint. Gossip and streams on the public P2P port; control plane to the orchestrator over a Unix socket |
| **wqc-node** | Daemon | Swarm agent: bid, receive dispatch, return leaf proof / PCS. One in-flight sub-task per process. Admin HTTP only |
| **wqc-core** | Daemon | Per-node compute: tensor contraction, leaf STARK prove, `/leaf_pcs`. Also `POST /verify` (local/stateless). Local HTTP or Unix socket — not a library |
| **wqc-composer** | Daemon | Redis job worker: fetch leaf artifacts from CAS, build $\pi_{\text{Root}}$, write CAS + Redis. No P2P |
| **wqc-snark-wrap** | Daemon | Redis `wrap:jobs` worker: fetch $\pi_{\text{Root}}$ from CAS, prove Groth16 wrap, upload `proof_cas` / `public_cas` / `solidity_cas`. Used when `WQC_SETTLE_VALIDITY_PROOF=true` |
| **wqc-stark-engine** | Repository | STARK workspace. Crate `wqc-stark-core` is linked in-process by core and composer (prove / compose / local verify); crate `wqc-stark-ffi` exposes `libwqc_stark_verifier` linked into the orchestrator for **consensus verify** |
| **wqc-contracts** | Repository | L2 Solidity: `$WQC` token, optimistic `SettlementCommit`, thin wrap `SettlementV2` + `ThinWrapVerifier` |
| **Redis** | Infra | Task meta, bids, economy ledger, compose / wrap job queues, slice proof records (each names its proof in CAS by SHA-256) |
| **CAS** | Infra | S3-compatible content-addressed store for leaf STARKs, leaf PCS, root proofs, wrap artifacts, manifests. Every node's slice proof is stored on receipt under `slice-proofs/`, which the bucket's lifecycle rule expires after 7 days |

The public testnet dashboard is an HTTP client of the orchestrator. Workers never call the client API. `wqc-core` is a process, not a crate workers link. Composer is a Redis consumer, not an HTTP compose API.

---

## 2. Network and trust

Clients submit over HTTP. Workers exchange signed libp2p messages with the proxy. Prove and compose stay in Rust processes. **Consensus** verification of worker proofs is orchestrator FFI (`libwqc_stark_verifier`). `wqc-core` also exposes `POST /verify` for local/stateless checks via `wqc-stark-core`; that path is not how the swarm ingests results.

```mermaid
flowchart LR
  client["HTTP client"]
  orch["wqc-orchestrator<br/>HTTP"]
  proxy["wqc-p2p-proxy<br/>libp2p"]
  node["wqc-node"]
  core["wqc-core"]
  composer["wqc-composer"]
  wrap["wqc-snark-wrap"]
  redis["Redis"]
  cas["CAS"]
  l2["L2 Settlement"]
  ffi["libwqc_stark_verifier"]

  client -->|"submit / status / bootstrap"| orch
  node -->|"bootstrap HTTP"| orch
  node <-->|"TCP/QUIC gossip + streams"| proxy
  proxy <-->|"UDS JSON"| orch
  node -->|"/compute, /leaf_pcs"| core
  orch --> ffi
  orch --> redis
  composer --> redis
  wrap --> redis
  orch --> cas
  composer --> cas
  wrap --> cas
  orch -.->|"settle / finalizeWithProof"| l2
  node -.->|"presigned GET<br/>open-call proof"| cas
```

| Boundary | What crosses | Trust |
| --- | --- | --- |
| Service ↔ orchestrator HTTP | Submit, quote | Private network. A submit needs the service token (`WQC_SUBMIT_TOKEN`); the service (dashboard, scheduled tasks) has authenticated the client whose `client_id` it sends. Billing keys off `client_id` + Redis escrow |
| Public ↔ orchestrator HTTP | `GET` task status, bootstrap, payout binding | Public edge, read-only. The orchestrator handles 32 of these reads at once and answers any past them `503` with `Retry-After` without queuing them, so a flood of them cannot slow the handling of results, which shares its process and Redis. A task id that is not a UUID is not found without a Redis read |
| Node ↔ orchestrator HTTP | `GET /api/v1/p2p/bootstrap` only | Pins orchestrator PeerID and pubkey before P2P |
| Node ↔ proxy libp2p | Announcements, bids, dispatch, results, PCS | rust-libp2p both sides. Inbound peer id must equal `node_id` |
| Proxy ↔ orchestrator UDS | Length-prefixed JSON control frames. The proxy names each inbound stream's peer, so the socket is 0600 (a directory the proxy creates for it, 0700). The orchestrator decodes an inbound frame once. A result or leaf PCS body past its first 256 KiB waits, unread, for the orchestrator to admit it (`inbound_wait` / `inbound_go`); a peer neither reserved nor known is refused instead. The orchestrator admits first the bodies of peers whose answer it waits for (`reserved`), then the others, each oldest first, while its spare memory covers 256 MiB for each admitted body not yet handled, plus 256 MiB, and always at least one. Results that did not wait are handled at most `WQC_P2P_RESULT_CONCURRENCY` at a time (default 2; a 32 MiB result takes about 160 MiB to check) | Same host |
| Node ↔ core | `/compute`, `/leaf_pcs` (optional `POST /verify`) | Typically localhost |
| Operator ↔ node admin HTTP | `GET /status`, `/metrics`, `/health` (load, memory, capacity) | Unauthenticated. Binds `WQC_HTTP_HOST` (every interface by default, for probes and scrapes by host address); the miner binds it to the loopback |
| Orchestrator ↔ FFI | Leaf / leaf-PCS / root verify (consensus) | In-process, no network |
| Core / composer ↔ `wqc-stark-core` | Prove / compose / local verify | In-process, no network |
| Orchestrator / composer / wrap ↔ Redis and CAS | State, queue, blobs | Private. Open-call leaf proofs and completed manifests use presigned GET |
| Orchestrator ↔ L2 RPC | `lockEscrow` / `settle` / `finalize` or `finalizeWithProof` | Relayer key; optimistic or thin wrap path |

Results do not travel over HTTP. There is no node `/submit` and no result webhook.

P2P is the rust-libp2p sidecar. The orchestrator has no libp2p host of its own.

---

## 3. Task lifecycle

Client-visible status roughly: `pending` → `dispatched` → `finalizing` (`proving_contraction` for a task with contraction proof jobs → `waiting_pcs` → `composing_proofs` → `sealing_manifest`) → `completed` | `failed`.

```mermaid
sequenceDiagram
  participant C as Client
  participant O as orchestrator
  participant P as p2p-proxy
  participant N as wqc-node
  participant K as wqc-core
  participant R as Redis
  participant S as CAS
  participant M as wqc-composer

  C->>O: POST /api/v1/submit
  O->>P: broadcast TaskAnnouncement
  P->>N: gossip / announce stream
  N->>P: Bid
  P->>N: SubTask dispatch
  N->>K: POST /compute
  K-->>N: result + leaf STARK
  N->>P: tensor-result
  Note over O: FFI verify leaf + quorum
  P->>N: leaf-PCS request
  N->>K: POST /leaf_pcs
  N->>P: leaf-PCS bundle
  Note over O: FFI verify leaf PCS
  O->>S: put leaf STARK / PCS
  O->>R: enqueue compose job
  M->>R: claim job
  M->>S: get leaves, put π_Root
  O->>R: poll job done
  O->>S: get root
  Note over O: FFI verify root, seal manifest
  C->>O: GET /api/v1/task/{id}
```

1. **Submit.** The dashboard, which has authenticated the client, sends `POST /api/v1/submit` with the service token. Optional escrow. Returns `task_id`. Poll `GET /api/v1/task/{id}`.
2. **Announce / bid.** Signed `TaskAnnouncement` over GossipSub (with a connected-peer stream fallback). Nodes bid; the orchestrator locks a quorum-sized worker set.
3. **Cut + dispatch.** A scalar whose exact tree fits is one full-register slice: empty assignments, parent wire numbers, `circuit_id` of that parent circuit, and `contraction_tree` on the signed sub-task ([`contraction-tree.md`](contraction-tree.md)). A network tree that fits only with `k` edges sliced is `2^k` such slices, each with its `n_<edge>` assignments and the same tree ([`contraction-tree.md`](contraction-tree.md) §3.3). Every other task is a compact-register slice (`qubit_count = N-C` after fixing $C$ tensor legs, pruned circuit, `circuit_id` = SHA3-256 of that JSON). Signed `SubTask` to winners. One in-flight sub-task per node process.
4. **Compute + prove.** Node calls core `/compute`. Core contracts the slice and proves a leaf STARK in-process (v2 when the sub-task has a v2 leaf, else v1), then the node returns result + proof on the result stream. Of a sliced network tree's slices only the all-zero one is proved; the others return their amplitude with an empty proof ([`contraction-tree.md`](contraction-tree.md) §7).
5. **Quorum.** Orchestrator FFI-verifies the leaf (a slice of a sliced tree other than the all-zero one must bring no proof, and is refused if it does). The votes are judged when their count reaches `required_votes`, and again with each new vote after that, until the slice is resolved. Votes that disagree wait for the rest of the group; a tie-breaker goes to another node only when the votes still to come cannot complete the largest group that agrees. Tie-breakers and recoveries share a budget of 3 more nodes per slice; past it the task fails without a slash. A vote that arrives after its task finished is not judged, except a straggler's: a vote on a slice already resolved is compared with the resolved result even after the task finished, paid if it agrees (from what is left of the escrow, so nothing once it is refunded) and slashed if it does not. Scalar and expectation values snap to a 1e-6 grid, then match exactly (a slice of a tree with `k` sliced edges snaps to its finer grid $10^{-6} / 2^{k+2}$); `sample_counts` must match exactly under the orchestrator-issued seed. A spot-checked slice's votes are first held against the orchestrator's own recomputation (below).

   **Contraction proof (opt-in).** With `WQC_CPROOF_ENABLED`, a `statevector_scalar` task whose network tree was planned for a proof at submit (its escrow holds the jobs' fee) enters `proving_contraction` once every slice is locked. Its proof jobs are announced as `<task_id>:cproof` to nodes with bit 18, verified natively, and paid, slashed or retried ([`p2p-protocols.md`](p2p-protocols.md) §6.2, [`zk-STARK.md`](zk-STARK.md) §6.8). The slices' quorum rewards are held until each slice's proof is compared with its locked result. The phase's state is in Redis (`task:<id>:cproof`), so a restart resumes it.

6. **Leaf PCS.** Winner is nominated to build a leaf PCS bundle (of a sliced tree, only the all-zero slice's winner). Majority refuse (memory gate) can failover, then an optional PCS open call (CAS upload + swarm bid). A bundle that fails its check is taken as the builder's refusal and is not paid; one the verifier panics on is taken the same way, since it cannot be used unchecked, and logged as an alert. Exhaustion falls through to composer building missing PCS during compose. Completeness is required for the RecAgg v6 fast path; without it, compose falls through to the AggregationAir audit walk.
7. **Compose.** Finalizer uploads leaves to CAS and enqueues a Redis compose job. Composer builds a binary composition tree (a single leaf is paired with itself and sent once; [`zk-STARK.md`](zk-STARK.md) §8.2) and writes $\pi_{\text{Root}}$. The orchestrator has no in-process compose path; without a composer on the same Redis and bucket, tasks stall in `composing_proofs`.
8. **Seal.** Orchestrator FFI-verifies the root, uploads root + result manifest to CAS, and the client receives `completed` with `root_hash` and a presigned `manifest_url`. The manifest lists each slice's result under `slices`. For a sliced network tree it also carries the task's amplitude, the slices' sum snapped to $10^{-6}$, as a top-level `complex_result`, which `root_hash` covers; only the all-zero slice has a leaf STARK, so the root proof has one leaf. A task with contraction proofs carries the proved value there instead, and `cproof` beside it ([`contraction-tree.md`](contraction-tree.md) §7). Stores `root_cas` + `wrap_root_hash` (keccak of root.bin) when on-chain settle may follow.
9. **On-chain settle (opt-in).** With L2 env set: after the economics receipt, the relayer `settle`s. **Optimistic** path (`SettlementCommit`): challenge window then `finalize` (contracts-only / forge — [`DeployE5a.s.sol`](https://github.com/world-qc/wqc-contracts/blob/main/script/DeployE5a.s.sol)). **Thin wrap** path (`WQC_SETTLE_VALIDITY_PROOF=true`, `SettlementV2`): enqueue `wrap:jobs` → `wqc-snark-wrap` proves Groth16 → orch `finalizeWithProof` ([`DeployE5b.s.sol`](https://github.com/world-qc/wqc-contracts/blob/main/script/DeployE5b.s.sol)). Spec: [`zk-SNARK.md`](zk-SNARK.md); settlement design: [wqc-contracts `on-chain_settlement_scope.md`](https://github.com/world-qc/wqc-contracts/blob/main/docs/on-chain_settlement_scope.md).

**Spot checks.** The orchestrator recomputes a dispatched slice with a CPU-only `wqc-core` of its own (`WQC_CORE_REF_URL`), sending it the request a node sends its core for that dispatch, with `node_id` `orchestrator-spot-check` and `skip_proof` set, so that the core does not generate the leaf STARK; it still builds the rest of the response (the trace and any distribution or trajectory segment), and a core that predates the field ignores it and proves. Every task computed by v1 leaves requires bit 16, which only a CPU core lists, so an honest node computes any v1 slice in f64 with the reference's bits. The orchestrator checks a v1 slice (no v2 leaf or tail, and no sliced tree) when the memory its reference takes is at most `WQC_SPOT_CHECK_MAX_MIB` (default 256): a contraction tree's declared `peak_bytes`; for a scalar without a tree, the MPS of N · χ² · 32 bytes the core reserves (χ as sent, 128 when none is), twice with `mps_time_split`; for `sample_counts` and `expectation`, the dense state of 2^N · 16 bytes, times 1 + Σᵢ min(shots, 2^(i−1)) over its MEASUREs for a sample drawn one shot at a time without noise, the distinct states its trajectory proof keeps. The default fits a reference core limited to 1 GiB: an idle core holds 290 to 450 MiB, and trees of a 269 to 277 MB declared peak, just over the default, reached 794 to 827 MiB RSS. The estimate leaves out a few tens of MiB (a tree's MPS trace sweep, a dense mode's working state), which the idle core's share covers.
- **Selection:** each eligible slice is drawn once, at `WQC_SPOT_CHECK_PERCENT` (default 100). The orchestrator does not start without `WQC_CORE_REF_URL` unless this is 0, which turns spot checks off.
- **Timing:** the reference starts when the slice is dispatched, and again on a recovery dispatch if a restart lost it. At most `WQC_SPOT_CHECK_CONCURRENCY` (default 1) run at once. Each has its sub-task's timeout from dispatch, the wait for its turn included. A vote waits for it at most `WQC_SPOT_CHECK_TIMEOUT_SECS` (default 60, at most 90; a value that is not a positive integer falls back to 60) from when the orchestrator received it, since a waiting vote holds up the results of other tasks. Once a vote has waited that long in vain, the reference is given up and the next one starts. A reference is kept in memory for an hour after it starts; a vote that comes later is left to the quorum. A `sample_counts` reference is kept as a SHA-256 digest of its shots and counts (each key with its length), which two results share exactly when their counts are equal.
- **Judging:** after its proof verifies, a vote waits for the reference and is compared on the quorum's grid. A vote off it is slashed and banned (reason `Failed spot check`) and refused, so it is never counted, and the slice is recovered as after any refused vote: dispatched again unless the votes still out or counted can settle it. The other sub-tasks the banned node still holds are recovered at once without a slash (reason `Node banned`): its results are refused from the ban on, and each would otherwise wait out its timeout and be slashed for it. A leaf PCS it sends is not taken either, but is taken as its refusal: if it is the slice's current builder (its proof winner or open-call nominee), the slice asks the next builder at once instead of waiting out the PCS timeout; otherwise nothing changes. A straggler is checked the same way. A vote on the reference counts as recomputed, so a one-vote task can take it.
- **Fallback:** a reference that fails, is late, or lacks the output of its type leaves the vote to the quorum, with no slash.
- **Limits:** v1 slices over the cap, slices of a sliced tree, v2 leaves and tails are not spot-checked. v1 slices over the cap and every slice of a sliced tree (slice 0 included: its v1 proof does not bind the result either) rest on the quorum alone; v2 leaves and tails also rest on their proofs. Sliced trees are left out because the spot check compares on the 1e-6 grid, not the slice's finer grid, and does not check that the reference core slices (bit 17 in its `/gates`).
- **Builds:** the reference must be the same `wqc-core` build as the nodes', since a vote that differs is slashed. Each `wqc-core` names the commits it was built from as `core_build` in `/sysinfo` (`wqc-core@<12 hex> wqc-stark-engine@<12 hex>`, `-dirty` for uncommitted changes, `unknown` when not known). The orchestrator reads the reference's at start and every 10 minutes, and logs it when it changes. Bids do not carry a node's build, so the orchestrator cannot tell an older one apart. A `wqc-core` change that alters any output bit therefore comes with a capability bit that the orchestrator requires of the tasks it affects, so older nodes stop bidding on them (bits 14 to 16, §4 of [`p2p-protocols.md`](p2p-protocols.md)). v1 results became the same bits on every platform at `wqc-core@cf853dd`; bit 16 came later, so a core between that commit and bit 16 computes the same bits but does not bid on v1 tasks.
- **Metrics:** `wqc_orchestrator_spot_checks_total{result}` (`match`, `mismatch`, `unavailable`); `wqc_orchestrator_spot_check_reference_info{core_build}`, 1 for the reference's build.

**Recovery.** Each sub-task sent to a node has a timeout (`subtasks:active`). One that expires is slashed, and the slice goes to another node. One that expires while the orchestrator's connection to the P2P proxy was down at some time within `WQC_SUBTASK_MAX_TTL_SECS` (default 330) before is not slashed: its result may have been lost on the way, or held by the node until the connection came back. Its slice goes to another node and the node's stake reservation is returned. Nor is one whose node's result reached the orchestrator and was dropped on the orchestrator's own error before its vote was taken (a Redis read or write that failed, as while Redis restarts and loads its data): a result has no answer, so the node does not send it again. Nor is one whose result took the vote after its timeout could not be cleared, and was given up on such an error before the vote was counted: the vote is recovered, but the timeout stays. The orchestrator remembers such results in memory for `WQC_SUBTASK_MAX_TTL_SECS` plus 35 minutes (the 30 minutes the watcher may defer a timeout, and a margin); one dropped before a restart of the orchestrator is forgotten. A result takes the node's vote (`accepting`) and clears its timeout. If the result is refused, or fails before its vote is counted, the slice goes to another node without a slash. A result whose `result_type` is not the sub-task's `output_mode` is refused before it votes. Refusals for what the node sent (another type, `sample_counts` the dispatch cannot give, `expectation` values not named by the dispatched observable ids, each once, inputs or hashes that do not match the dispatch, a proof the verifier rejects) are counted per node (`node:{node_id}:refusals`, expiring `WQC_REFUSAL_WINDOW_SECS`, default 600, after the first). At `WQC_REFUSAL_LIMIT` of them (default 5; 0 counts nothing) the node's bids are turned away for `WQC_REFUSAL_SUSPEND_SECS` (default 1800; `node:{node_id}:suspended`), and its results for sub-tasks already sent to it are still taken. A suspension ends by itself and slashes nothing, because a bug on the orchestrator's side refuses honest results too. Refusals the node cannot help (the verifier cannot be built for lack of memory, Redis or FFI errors, a verifier that panics on a result's proof, logged as an alert, a v1 result with one vote that could be neither proved nor recomputed) are not counted. Each vote taken is also indexed (`votes:held`, scored by when it was taken). Every minute a sweep looks at the votes held over 10 minutes (`WQC_VOTE_CHECK_AFTER_SECS`; on testnet a result takes under 5 s to check). It counts what it does in `wqc_orchestrator_held_votes_swept_total`:

- A vote still `accepting` is recovered the same way. A check still running then finds the vote changed and is refused. Recovery sends the slice to another node when the votes still out, plus the largest group of counted votes that agree, are too few.
- A counted vote whose slice is still unresolved an hour later, with no other vote out, fails its task without a slash. Sending the slice out again could count that vote twice.

On restart, the orchestrator fails every task in flight and refunds it.

Transcript versions, public-input binding, and RecAgg are specified in [`zk-STARK.md`](zk-STARK.md). This page only names who produces and who verifies.

---

## 4. Off-chain economy (live)

Normative units, gas, splits, and on-chain settlement rules:
[`economics.md`](economics.md). This section is how **wqc-orchestrator** implements the
off-chain ledger today (Redis, env, HTTP, receipts). On-chain settle is opt-in via L2 env
(optimistic or thin wrap); public testnet still uses this Redis ledger as source of truth.

Billing unit = one slice + one leaf STARK; a slice of a sliced tree that carries no proof pays compute and burn only, 60% of its `TotalFee`. Redis may **accrue** rewards at quorum / PCS /
straggler time; after the straggler grace, burns settle, unused escrow refunds, and an
economics receipt is published.

### 4.1 Flow

1. **Quote** — `POST /api/v1/economy/quote` estimates escrow from qubit/gate count, optional `circuit` / `output_mode`, optional `shots` and `observables` (priced by their Pauli terms), `security_level`, and current BaseFee:
   ```
   // every task is one leaf: slicing fixes only idle wires,
   // except a scalar whose network fits only with k edges sliced (contraction-tree.md §3.3)
   // a v2 (unitary) leaf on n qubits: VRAM_MiB = ceil(2^n × 16 / 2^20), γ × TraceRows_v2, no gate term (economics.md §2)
   // sample_counts / expectation: priced at a compact width of at most 26
   // statevector_scalar with a fitting exact tree: VRAM_MiB = ceil(peak_bytes / 2^20) (contraction-tree.md)
   // otherwise: MPS stand-in width 2048; with a circuit, one MPS leaf or a time split, else rejected
   estimated_slices = 1, or 2^k for a sliced tree  // 2^30 and rejected for a scalar no leaf can run
   fri_bps          = tier table                // low 5000, normal 10000, high 20000, ultra 25000
   TotalFee         = Gas × BaseFee × 10^9 × fri_bps / 10000
   per_slice        = TotalFee                  // 40% compute, shared by required_votes nodes
                      // + 40% R_pcs + 20% burn
                      // a v2 leaf: 80% compute, shared by required_votes nodes, + 20% burn
                      // stragglers draw from deferred burn, not extra escrow
   per_unproved     = per_slice − R_pcs          // 60%: a slice of a sliced tree other than the all-zero one (never a v2 leaf)
   escrow           = (per_slice + (estimated_slices − 1) × per_unproved) × safety_bps/10000
   ```
   A slice costs its `TotalFee` whatever `required_votes` is: each majority node is paid an equal share of the compute part, and the Planck the division leaves go to the burn. `high` TotalFee is 2× `normal`, so escrow is 2×. Settlement debits use the same `fri_bps`. Default `WQC_ESCROW_SAFETY_BPS=10000` (no margin); a value below 10000 is taken as 10000.
2. **Submit** — client sends `client_id` (required when `WQC_CLIENT_BILLING=1`); orchestrator locks escrow from `economy:client:{id}:balance`. BaseFee is **locked per task**.
3. **Accrue** — quorum / PCS / straggler debit client escrow and credit operator balances. Each credit is what the debit took: never more than the escrow holds. Amounts come from the dispatched sub-task, not from the node's `work_report`. A scalar task quoted on an exact tree's peak keeps that peak on its escrow (`quote_peak_bytes`), and a sub-task dispatched without the tree is priced on it, so settlement uses the quote's VRAM. A v2 sub-task keeps the leaf's rows and qubits (`sv_leaf_rows`, `sv_leaf_qubits`), and settlement prices it on them as the quote did; one stored without `sv_leaf_qubits` is priced on min(qubits, 16). A v2 sub-task's split is 80/0/20: each majority node is paid `TotalFee × 80 / 100 / required_votes`, a straggler 5% of that from the deferred burn, and no PCS is requested or paid, so none of its `TotalFee` is refunded. The credited operator is the one recorded on the assignment's stake reservation; a PCS reward paid after release goes to the peer's bound operator. A slash takes up to the sub-task's `TotalFee` from that operator's balance and forfeits the reservation from its stake. Both amounts are burned (`economy:burn_total`, settlement log `burn` with reason `slash` / `stake_forfeit`), in one transaction with the slash itself.

   Each payment is one Redis transaction: its paid-once marker (PCS), a straggler's draw on the sub-task's deferred burn, the escrow debit, the operator's credit, the receipt's records and the settlement log lines. A failure leaves none of it done, so the escrow is never debited for a credit that did not happen. When one payment or slash of a resolved slice fails, it is logged as an alert, the others are still made, the result that resolved the slice is accepted, and the task still finalizes.
4. **Finalize** — after `WQC_STRAGGLER_GRACE_SECS`, settle pending burns, refund unused escrow, upload economics receipt. Each sub-task's burn settles in one transaction (the pending burn, `economy:burn_total`, the escrow debit, the receipt's record). If any does not settle, finalize stops before the refund: the burns left are still pending and their share still in the escrow, which stays locked for the sweeper.
5. **Sweep** — every minute, an escrow sweeper settles what step 4 could not: a restart during the grace, a failed refund, or a finalize that stopped. It goes through the locked-escrow index (`economy:escrow:locked`) and acts only on escrows locked over 10 minutes ago:
   - **Task meta gone, task not in flight:** settle its burns and refund it. No receipt is written. A failed refund is retried on the next sweep.
   - **Task `completed` or `failed`, with no meta write for the grace + 2 minutes:** run step 4.
   - **Task `finalizing` with no meta write for an hour, and no finalize holding its claim:** retry once. If it is still stuck an hour later, fail the task and refund it.
   - **Escrow released, task `completed` or `failed` with no receipt:** run step 4 again, which writes the receipt from the refund the release recorded.

   A finalize that stops before the task is completed gives its claim back. So a held claim means a finalize is still running, and the sweeper never removes one. The same sweep releases, without forfeit, stake reservations whose task finished more than the grace ago, or is gone.

   Step 4 writes the receipt with the refund the release made and recorded in the escrow meta (`refunded_pwqc`), whether that release was its own or an earlier finalize's whose receipt was not written. A failed refund writes none and leaves the escrow locked for the sweeper; an escrow released without a recorded refund gets no receipt.

Global BaseFee adjusts on each submit from queue depth (`subtasks:active`):

```
queue > WQC_BASE_FEE_TARGET_QUEUE  →  BaseFee × (1 + adjust_bps/10000)
queue < target                     →  BaseFee × (1 - adjust_bps/10000)
clamped to [WQC_BASE_FEE_MIN, WQC_BASE_FEE_MAX]
```

Stored in Redis `economy:base_fee`.

PCS payout is credited when a **verified** leaf PCS bundle is stored (`VerifyLeafPcsBundle`).
Composer fallback pays `R_pcs` to `WQC_COMPOSER_OPERATOR_ID` once per slice (the same marker, taken in the payment's transaction).

**Identities:** Node Key `nk_…` → Ed25519 operator → `operator_id` = sha256(pubkey).
Rewards credit `operator_id`, not `nk_` and not libp2p `peer_id`. See [`economics.md`](economics.md) §4.

### 4.2 Redis keys (economy)

| Key | Value |
| --- | --- |
| `economy:operator:{operator_id}:balance` | Wallet pWQC (faucet and rewards; not job collateral) |
| `economy:operator:{operator_id}:staked` | Operator-chosen stake pWQC |
| `economy:operator:{operator_id}:stake_locked` | In-flight reservation total, a subset of `staked` |
| `economy:stake_lock:{sub_task_id}:{node_id}` | One assignment reservation, JSON `{operator_id, amount_pwqc}`: the operator whose stake was reserved at dispatch. Release, forfeit, reward and slash on the sub-task use it. Repeat lock / release / forfeit is a no-op. An open task's adds `open` and `dispatch_ms`, and its amount is what client dispatches have left of it; a client reservation's `moved` lists the parts it took from open-task reservations ([`economics.md`](economics.md) §6.7, Moving a reservation): a release returns each to its open task if that still runs, else to free stake, and a forfeit keeps all of it |
| `economy:operator:{operator_id}:open_locked` | The operator's open-task reservations, a part of `stake_locked`. Usable stake is free stake (`staked − stake_locked`, at least 0) plus this: what a client-task bid is checked and weighted on |
| `economy:operator:{operator_id}:open_locks` | Sorted set of the operator's open-task reservations with stake left (`{sub_task_id} {node_id}`, by dispatch time), where a client dispatch moves a missing reservation from: the node's own first, then the oldest. One emptied by moves leaves it and returns when a part comes back |
| `task:{task_id}:bid_session:stake` | A client-task window's stake snapshot (each operator's `staked`, `stake_locked` and `open_locked` as the window opened, and the window sample's peers), kept with the bid session for its TTL so that a restart checks bids on the same snapshot |
| `pool:cap:history:{node_id}` | With the Mining Pool or `WQC_REFUSAL_RECORD`: what the node's accepted bids named over the last `T_cap`, item by item, and the operator each named, from which its capability record ([`economics.md`](economics.md) §6.6) is taken as the largest at a time: the bids since the fold point as they came, older ones as sliding maxima; it expires a while past `T_cap` after the last bid |
| `pool:cap:limit:{operator_id}:{node_id}` | The limit the operator declared for the node (its items, when it was accepted, whether it stands, and its changes of the last 30 days, so the limit standing at a past time can be read), and the last nonce of a declaration or lift, accepted at `POST /api/v1/pool/capability-limit`; kept without expiry, since the nonce never goes back |
| `pool:cap:limits:{epoch}` | List of the declarations and lifts accepted in the epoch, with their signatures, for the epoch record |
| `pool:window:selected_at:{task_id}` | Sorted set of the nodes a client sub-task of the task went to from its window, by the time of the first (ms), for the window's record: those by the epoch's end |
| `pool:cap:hold_ms` | The judgement (ms, the next epoch's start) of the oldest epoch not yet recorded: no capability history folds bids from before it, so that epoch's record reads the records as they stood, however late it is written |
| `pool:presence:first_read` | With the Mining Pool or `WQC_REFUSAL_RECORD`: per node, `{epoch}:{read_ms}:{present_ms}`, the epoch of its first sight, that epoch's read time and the node's present time counted by it (the sighting sample included), set with `pool:presence:first_seen`: a node's eligibility range ([`economics.md`](economics.md) §6.6) counts that epoch's time from its first sight |
| `pool:operator:first_seen` | Each operator's first sight (ms), from its first accepted bid or its first open-task check: after bootstrap, a new operator's starting penalty counts from the epoch it falls in |
| `economy:operator:{operator_id}:pubkey` | Operator Ed25519 public key (base64) |
| `economy:peer_operator:{peer_id}` | Maps libp2p peer → operator_id. Written only for a bid that passed its signature and stake checks |
| `economy:client:{client_id}:balance` | Client pWQC balance |
| `economy:task:{task_id}:escrow` | Locked pWQC remaining |
| `economy:task:{task_id}:escrow_meta` | JSON: client_id, base_fee_swqc, status, refunded_pwqc (what the release gave back), quote_peak_bytes (the contraction-tree peak the quote priced VRAM on) |
| `economy:escrow:locked` | ZSET of locked escrows (`task_id`, score = lock time). Lock adds it in the same transaction; a released escrow stays until the sweeper finds its task's receipt (§4.1 step 5) |
| `economy:task:{parent_task_id}:slice_economics` | HASH sub_task_id → per-slice economics JSON |
| `economy:task:{parent_task_id}:burn_pending_subtasks` | SET of sub-task IDs with pending burn; added in one step with the sub-task's `burn_pending` |
| `economy:task:{parent_task_id}:composer_pcs:{sub_task_id}` | Marker, taken in the payment's transaction, that pays a sub-task's `R_pcs` once: to the node or open-call builder that delivered its leaf PCS, or to the composer's fallback (the name predates the node's use) |
| `economy:subtask:{sub_task_id}:burn_recorded` | Marker set in the burn's settlement; burn counted once per sub-task |
| `economy:subtask:{sub_task_id}:burn_pending` | Deferred burn budget remaining (pWQC string) |
| `economy:base_fee` | Current dynamic BaseFee (sWQC/gas) |
| `economy:burn_total` | Cumulative burn pWQC, including what slashes and forfeits confiscate |
| `economy:foundation:balance` | Foundation reserve scaffold (metrics; **not** used for straggler payouts) |
| `economy:settlement:log` | RPUSH JSON audit entries; the orchestrator keeps the newest 20,000 (LTRIM). Older task settlements are in the economics receipts; older stake, unstake, faucet and key-rotation entries are not kept |

Logs use `[LEDGER REWARD]`, `[LEDGER BURN]`, etc. Balances survive orchestrator restarts.
Settlement log types include `escrow_lock`, `escrow_debit`, `escrow_refund`, `client_credit`, `stake`, and `unstake`.

### 4.3 Environment

| Env | Default | Role |
| --- | --- | --- |
| `WQC_BASE_FEE` | `0.001` | WQC per gas unit (→ sWQC internally) |
| `WQC_GAS_ALPHA` | `1` | per MiB VRAM |
| `WQC_GAS_BETA` | `1` | per gate |
| `WQC_GAS_GAMMA` | `1` | per trace row |
| `WQC_STRAGGLER_GRACE_SECS` | `30` | Wait after manifest before burn settle + escrow refund |
| `WQC_CLIENT_BILLING` | `1` | Require client_id + escrow on submit |
| `WQC_SUBMIT_TOKEN` | (empty) | Bearer token a submit must present. Empty refuses every submit |
| `WQC_BASE_FEE_MIN` | `WQC_BASE_FEE` | BaseFee floor |
| `WQC_BASE_FEE_MAX` | `0.01` | BaseFee ceiling (WQC/gas) |
| `WQC_BASE_FEE_TARGET_QUEUE` | `10` | Target active sub-task queue depth |
| `WQC_BASE_FEE_ADJUST_BPS` | `500` | ±5% step per adjustment |
| `WQC_ESCROW_SAFETY_BPS` | `10000` | Escrow headroom (10000 = 100%) |
| `WQC_MAX_DEV_STAKE_WQC` | `100` | Cap for one-shot dev auto-stake when `WQC_DEV_STAKE_AUTO=1` |
| `WQC_DEV_STAKE_AUTO` | `0` | When `1` and both `staked` and `stake_locked` are 0, write the bid claim into `staked` once if it is within the cap. Does not fund the wallet. Devnet compose sets `1`; public testnet sets `0` |
| `WQC_NODE_STAKE_WQC` | `0.05` | Node bid `stake_amount` (→ pWQC on wire). Compared with the operator's usable stake in the window's snapshot for a client task, and with `staked - stake_locked` (at least 0) for an open task ([`p2p-protocols.md`](p2p-protocols.md) §5) |

### 4.4 HTTP API

| Method | Path | Description |
| --- | --- | --- |
| GET | `/api/v1/economy/base-fee` | BaseFee + gas coefficients |
| GET | `/api/v1/economy/burn-total` | Cumulative burn |
| GET | `/api/v1/economy/node/{operator_id}` | Operator balance (legacy path name) |
| POST | `/api/v1/economy/quote` | Pre-submit escrow estimate |
| GET | `/api/v1/economy/client/{client_id}` | Client balance |
| GET | `/api/v1/pool/exempt` | With `WQC_MINING_POOL_ADDRESS`: the operators exempt from the starting penalty ([`economics.md`](economics.md) §6.6), once the Mining Pool records the end of bootstrap |
| GET | `/api/v1/pool/record/{epoch}` | With `WQC_MINING_POOL_ADDRESS`, or `WQC_REFUSAL_RECORD` without it (then on its own epochs and posted nowhere): epoch `{epoch}`'s record ([`economics.md`](economics.md) §6.6, Record) as kept, so its Keccak-256 can be checked against the hash posted with the next epoch; `…/{epoch}/windows` and `…/{epoch}/rate-samples` are the files it refers to. 404 for an epoch not recorded |
| POST | `/api/v1/pool/capability-limit` | With `WQC_MINING_POOL_ADDRESS` or `WQC_REFUSAL_RECORD`: an operator declares or lifts a limit on a node's capability record ([`economics.md`](economics.md) §6.6, Declared limit), signed with its Ed25519 key. 401 for a node not bound to the operator or a bad key or signature, 409 with the reason for a request the limit's rules refuse, 404 when no record is kept |

Public participant credits come from the **testnet dashboard faucet** (`testnet.world-qc.io`),
which writes Redis ledger keys directly. Orchestrator has no HTTP faucet.
Local E2E credits Redis with `redis-cli` / `docker exec wqc-redis redis-cli SET economy:client:{id}:balance …`
(see [`../examples/e2e/run_e2e.sh`](../examples/e2e/run_e2e.sh)).

Quote body: `{"qubit_count":28,"gate_count":50,"security_level":"low"}`.
Submit (202) may include `client_id`, `escrow_pwqc`, `base_fee_swqc`, `estimated_slices`.

### 4.5 Economics receipt

After grace-period finalize, the orchestrator publishes a **separate economics receipt** to CAS
(`receipts/{task_id}.json`). The compute manifest stays immutable. Per-slice economics accumulate
in Redis (`slice_economics`) during settlement; task meta stores `receipt_hash`.

The receipt is published with `receipt_hash` set to the empty string, and `receipt_hash` is the sha3-256 of exactly the published bytes.

Main receipt fields: `task_id`, `manifest_root_hash`, `client_id`, `base_fee_swqc`,
`escrow_locked_pwqc` / `escrow_debited_pwqc` / `escrow_refunded_pwqc`,
`burn_nominal_pwqc` / `burn_settled_pwqc`, `straggler_paid_pwqc`,
`rewards_quorum_pwqc` / `rewards_pcs_pwqc` / `rewards_cproof_pwqc`, per-slice breakdown under `slices`: one entry a sub-task, with its `slice_id`. A task with contraction proofs also has one entry for each verified proof job (`<task_id>:cproof:…`, with `cproof_reward_pwqc` and its 20 % burn reserved). A slice whose proof disagrees has one more entry, `<sub_task_id>:cproof_burn`, with the majority's burnt `R_compute` as its reserve and no fee, `payees` (`operator_id`, `amount_pwqc`, and with on-chain settlement the binding fixed at finalize: `payout_address`, `chain_id`, `nonce`, `operator_pubkey_b64`, `signature_b64`; what on-chain settle pays), `unbound_payees` (`operator_id`, `amount_pwqc` of operators without a binding) and `unbound_refund_pwqc` (their total, refunded), `finalized_at`, `receipt_hash`.

An open task's receipt (with the MiningPool configured, settled on SettlementV5) has `client_id` `mining_pool`, the pool's `taskAmount` as its escrow, 80 % paid as the compute share and 20 % burnt, and no client ledger entry. Each payee's `amount_pwqc` is its gross reward and `withheld_pwqc` the bond withheld from it (`⌈gross × bond_share_bps / 10000⌉`); settle pays gross − withheld and credits the withheld amount to the bond contract. An unbound payee is refunded to the Pool at gross, with nothing withheld. The `open_task` object carries `epoch`, `family`, `index`, `circuit_id`, `price_pwqc_per_gas` (`P_e`), `base_fee_dispatch_swqc`, `pay_price_pwqc_per_gas` (`p_pay`) and `bond_share_bps`; the base fee and pay price are left empty when they do not reproduce the locked amount. An operator with a bond forfeit recorded for the task is not a payee, unless the forfeit came once the operator was already the payee: that forfeit is void and never sent, and the operator stays the payee, paid and credited ([`economics.md`](economics.md) §6.5, §6.7).

When finalize has finished, `GET /api/v1/task/{id}` adds `receipt_hash` and `receipt_url`, and for a task wrapped for SettlementV4, `wrap_evidence` (`wrap_digest`, `root_url`, `wrap_url`, `leaves_url`; [`zk-SNARK.md`](zk-SNARK.md) §11.6). `GET /api/v1/economy/payout/{operator_id}` returns the binding with `operator_pubkey_b64` and `signature_b64`.
During the grace window, `status` may be `completed` without `receipt_url` yet.

### 4.6 Ops signals

Operator cues for faucet / settlement / burn / receipt (this section + orch logs/metrics).
Normative economics: [`economics.md`](economics.md).

| Signal | Meaning |
| --- | --- |
| Log `failed to settle burns` / `failed to release escrow` | Finalize economics error (`economy.settlement`) |
| Log `failed to upload economics receipt` | S3/MinIO receipt path |
| Metric `wqc_orchestrator_economy_settlements_total{result="error"}` | Burn settle path reported failure |
| Task has `manifest_url` but no `receipt_url` after grace | Receipt publish or meta write issue (or still in grace) |
| Redis `economy:task:{id}:burn_pending_subtasks` non-empty long after complete | Burn settle did not clear |

Do not `FLUSHALL` the ledger. For a task's settlement, use its receipt object. `economy:settlement:log` holds only the newest 20,000 entries; it is the only record of stake, unstake, faucet and key-rotation entries.

---

## 5. Deploy sketch

Keep this thinner than the logical maps; hostnames and compose files go stale.

| Plane | Typical members |
| --- | --- |
| Edge | TLS terminator + HTTP client (public testnet dashboard, or any API client). From off the host, the dashboard is reached only through the terminator, which admits its allowlisted addresses; it publishes no port off the host |
| Control | Orchestrator + p2p-proxy on one host (shared Unix socket), with the CPU-only `wqc-core` the orchestrator spot-checks with. Redis, composer, and (for thin wrap) snark-wrap as siblings on the same Redis and CAS |
| Swarm | External `wqc-node` + `wqc-core` pairs (miners). Not co-located with the control plane in public testnet |

Dev and reference compose files may co-locate more of this on one machine. A stack without **wqc-composer** is not the live finalize path.

---

## 6. See also

- [`economics.md`](economics.md) — normative D-PoUW fees, escrow, on-chain settlement
- [`architecture.md`](architecture.md) — target-state specification (sovereign network)
- [`zk-STARK.md`](zk-STARK.md) — proof transcripts, AIR, leaf PCS, recursive aggregation
- [`zk-SNARK.md`](zk-SNARK.md) — SNARK wrap of $\pi_{\text{Root}}$ for L2 settle
- [`../examples/E2E.md`](../examples/E2E.md) — submit/poll, status machine, manifest shape for a reference stack
- [`../whitepaper/WHITEPAPER_0.6_en.md`](../whitepaper/WHITEPAPER_0.6_en.md) — product and economics narrative. The live phase is the centralized orchestrator + libp2p swarm; later DHT / on-chain sections are roadmap, not this diagram
