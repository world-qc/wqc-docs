# Swarm P2P protocols

- **Status:** Working spec — wire contract
- **Tier:** B (implementation snapshot)
- **Verified:** 2027-01-02
- **Verified against:** `wqc-orchestrator@b3ebbb0` on `main` (§5, the window's record keeps every bid, those turned away on arrival included, with its weight or why it was left out; a bid enters its node's capability record once valid, a held one once its stake check passes; the window's presence sample also applies under `WQC_REFUSAL_RECORD`). Prior snapshot: `wqc-orchestrator@51afee6` on `main` (§5, a bid is drawn with the weight of its operator's stake, capped at `S_bid_max`; a client task's bids are checked and weighted on the stake snapshot taken as its window opened, kept with its bid session across a restart; a client dispatch moves the stake it lacks from the operator's open-task reservations). Prior snapshot: `wqc-orchestrator@349347d` on `main` (§5, with `SettlementV5`, every client task requires `S_min`; a bid below it is dropped and dispatch refuses a reservation below it; a required stake of 0 skips the stake check, binds the peer and reserves 0). Prior snapshot: `wqc-orchestrator@be5cf74` on `main` (§5, with the `StakeVault`, a bid whose `stake_amount` is above `S_bid_max` is dropped, not held). Prior snapshot: `wqc-orchestrator@43bb462` `wqc-core@bfc3880` `wqc-node@f910be2` `wqc-stark-engine@db2f909` on `main` (§3.2, the dispatch's `cproof` suffix; §4, bit 18 contraction proof, core `CONTRACTION_PROOF`; §6.2, proof jobs; §7, a proof job's result). Prior snapshot: `wqc-orchestrator@ea76ac8` on `main` (§4, bit 17 required of a task whose network tree slices edges; §5, the dispatch window runs 30 minutes from the last slice dispatched or returned, capped at 24 hours). Prior snapshot: `wqc-core@dee697b` `wqc-node@7f325bc` on `main` (§3.2 and §4, a network tree's `sliced` key after `peak_bytes`, omitted when empty; bit 17 network edge slice, core `NETWORK_EDGE_SLICE`). Prior snapshot: `wqc-p2p-proxy@bdf7f21` on `main` (§2.2, unknown peers of one address hold 8 streams; a body limited to 64 KiB, and an unknown peer's body up to its admission, arrives within 10 s, with no 5 s gap). Prior snapshot: `wqc-node@312a9d6` `wqc-core@3dc575e` on `main` (§5, a bid's capacity follows the host's free memory, up to the configured budget; a sub-task that no longer fits when it would start is reported failed). Prior snapshot: `wqc-orchestrator@1d125c9` on `main` (§6.1, a v2 leaf that fewer bidders, busy or idle, prove than its group needs fails at once and is refunded). Prior snapshot: `wqc-orchestrator@8189957` `wqc-node@0f3ef60` `wqc-stark-engine@a580c91` on `main` (§4 and §6.1, a sampling leaf's `W_eff` counts its Born tables, `wqc_sv_sampling_effective_rows`; a leaf over every bidder's `sv_max_rows` is not dispatched). Prior snapshot: `wqc-orchestrator@d8b4e2d` on `main` (§7, an `expectation` result names its values by the dispatched observable ids, each once; §8, a leaf PCS or refusal for a finished task is acknowledged and dropped). Prior snapshot: `wqc-orchestrator@d36c090` on `main` (§5, a task whose window ends while it waits for the orchestrator's memory fails as `v2_leaf_memory`, refunded, no node slashed). Prior snapshot: `wqc-core@6c44c29` on `main` (§4, a core lists bit 16 by the backend it computes on: one asked for WebGPU that finds no adapter computes on the CPU and lists it). Prior snapshot: `wqc-node@528447e` on `main` (§2.3, a node caps its inbound connections at 64 established, 16 in their handshake and 4 to one peer; its own connection to the proxy is outbound and not counted). Prior snapshot: `wqc-orchestrator@6306d32` on `main` (§2.2, while a result from a node waits for admission, the timeout of every sub-task the node holds is deferred). Prior snapshot: `wqc-orchestrator@161308c` on `main` (§5, every slice goes out within 30 minutes of the quorum lock; past that the task fails as `dispatch_window_ended`, refunded, no node slashed). Prior snapshot: `wqc-orchestrator@9cf4e57` `wqc-core@2d36217` on `main` (§4, a core lists bit 16 only on the CPU backend, so one on WebGPU bids on no v1 task). Prior snapshot: `wqc-orchestrator@09508a7` `wqc-node@b292a79` `wqc-core@fc7db42` on `main` (§4, bit 16 portable v1 math, core `V1_PORTABLE_MATH`, required of every task computed by v1 leaves). Prior snapshot: `wqc-p2p-proxy@9e67e77` on `main` (§2.2, an unknown peer's large body waits while a restarted proxy learns its expectations). Prior snapshot: `wqc-p2p-proxy@94996f6` on `main` (§2.2, dropped inbound streams counted by reason on `WQC_P2P_METRICS_ADDR`). Prior snapshot: `wqc-orchestrator@cba92cb` on `main` (§2.2, a node whose result waits for a slot, without an admission, is not timed out either). Prior snapshot: `wqc-orchestrator@59ba4bc` `wqc-node@8c8fc98` `wqc-core@e21553f` on `main` (§4, bit 15 exact measurement marginal, core `MEASURE_EXACT_MARGINAL`, required of per-shot `sample_counts` tasks proved by v1 leaves). Prior snapshot: `wqc-p2p-proxy@e434c60` `wqc-orchestrator@ae8b247` on `main` (§2.2, only a reserved stream goes first; admission takes turns by peer; the `expect` op tells a restarted proxy what is still awaited). Prior snapshot: `wqc-orchestrator@a1999de` `wqc-node@7e75e34` `wqc-core@c3d7cae` on `main` (§4, bit 14 sampling generator, core `SAMPLING_RNG_CHACHA20`, required of `sample_counts` tasks proved by v1 leaves only). Prior snapshot: `wqc-orchestrator@c843fca` on `main` (§7, `sample_counts` results with keys, counts or shots the dispatch cannot give refused). Prior snapshot: `wqc-orchestrator@a8d1832` on `main` (§6.1, no trap sub-tasks). Prior snapshot: `wqc-p2p-proxy@98db2d5` on main (§2.2, an undelivered reserved stream gives its expectation back; an admitted body must average 128 KiB/s past 20 s). Prior snapshot: `wqc-p2p-proxy@bd26bb2` `wqc-orchestrator@5cccb2b` on main (§2.2, an unknown peer's large result or PCS body is refused; the answers the orchestrator waits for are admitted first; a held bid does not make its peer known). Prior snapshot: `wqc-orchestrator@94932cd` on main (§7.1, `expectation` votes also match `complex_result`, and the manifest carries the winning group's). Prior snapshot: `wqc-p2p-proxy@7984c45` on main (§2.2, a peer is known only from a sub-task or a PCS request, not an open call; 8 inbound connections per peer; the rate table forgets the bucket used longest ago). Prior snapshot: `wqc-p2p-proxy@2bde6d6` `wqc-orchestrator@0ad151b` on main (§2.2, known peers' streams, inbound limits per address and per unknown peer; §4, bit 13 on every task announcement). Prior snapshot: `wqc-orchestrator@814f363` `wqc-node@01a66ec` on main (§3.1–§3.2, the v1 dispatch layout reads more than one way, dispatch `signature_v2` over a layout that marks every field and covers `noise_model`; §4, bit 13). Prior snapshot: `wqc-p2p-proxy@92e87ce` `wqc-orchestrator@f4b7156` on main (§2.2, large result and PCS bodies wait for the orchestrator's admission; a node whose result waits is not timed out for up to 30 minutes). Prior snapshot: `wqc-p2p-proxy@eaef4ba` `wqc-orchestrator@8125ba5` on main (§2.1, the control socket is 0600; §9, one open-call nominee). Prior snapshot: `wqc-orchestrator@0006608` on main (§7, a result of another type than `output_mode` refused, refusals suspend bids; §9, open-call refusals only from the nominee). Prior snapshot: `wqc-p2p-proxy@65b4dd2` on `feature/inbound-reserved` (§2.2, reserved inbound streams for the answers the orchestrator expects). Prior snapshot: `wqc-orchestrator@2a0783c` `wqc-node@c7bf365` `wqc-core@40dc519` on main (§4, bit 12 noisy terminal samples, core `NOISY_TERMINAL_SAMPLES`; what bit 2 is reserved for). Prior snapshot: `wqc-orchestrator@9d0bca1` on main (§5, a short bid window announces once more; a slice goes to its whole group or none); `wqc-orchestrator@4372a50` `wqc-node@a04ed51` on main (§6, bit 11, dispatch `deadline_secs`, a queued sub-task reported failed at its deadline); `wqc-node@ec8439c` `wqc-core@7b91b10` on main (§8, a node refuses the leaf PCS on 400, 413 or 422 from its core, which reads proofs of up to 48 MiB). Prior snapshot: `wqc-orchestrator@095ef38` on main (§5, a bid short of free operator stake is held and a bid window waits for it). Prior snapshot: `wqc-orchestrator@5cd1f93` `wqc-node@a4f9240` on main (§3.2, `signature_v2` over the capacity fields, `mps_max_bond_dim`, bit 10). Prior snapshot: `wqc-orchestrator@e016b2a` on main (`max_mps_qubits` above χ 128). Prior snapshot: `wqc-orchestrator@cedc47b` on main (§7, a `sample_counts` result's `complex_result` is not passed on to the client). Prior snapshot: `wqc-orchestrator@7edc868` on main (§6.1, idle wires dropped at any width). Prior snapshot: `wqc-orchestrator@73c820c` `wqc-node@f24b0f3` `wqc-p2p-proxy@0fbbe8b` on main (§2.3, no in-process orchestrator host). Prior snapshot: `wqc-orchestrator@b723542` `wqc-node@da0d2ec` `wqc-core@303ecd4` `wqc-stark-engine@2dafce2` on main (bit 9, core `sv_max_qubits`, `W_eff`, `wqc_sv_leaf_qubits`, `WQC_SV_WIDE_LEAVES`). Prior snapshot: `wqc-orchestrator@a239af8` on `feature/sv-idle-wires` (a task over 16 qubits that touches at most 16 is one v2 leaf on those wires). Prior snapshot: `wqc-orchestrator@b8571ac` `wqc-node@6cf181e` `wqc-core@403498e` `wqc-stark-engine@f4601dd` on main (bit 8, core `sv_segments`, dispatch `sv_segment`, `WQC_SV_SEGMENTS`). Prior snapshot: `wqc-orchestrator@7ade3c5` `wqc-node@bf7efba` `wqc-core@f72fce2` `wqc-stark-engine@8d7ba09` on `feature/sv-stark-scalar` (bit 7, core `sv_state_outputs`, `proof.sv_state_b64`, `WQC_SV_STATE_OUTPUTS_MAX_ROWS`). Prior snapshot: `wqc-orchestrator@81df70a` `wqc-node@ed2449e` `wqc-core@4628973` `wqc-stark-engine@96b47aa` on `feature/sv-stark-dynamic` (bit 6, core `sv_dynamic`, mid-circuit circuits rewritten by `wire::parse_leaf`); `wqc-orchestrator@a10bb07` on `feature/sv-stark-v2-partial-measure` (a partly measured `sample_counts` task is one unsliced v2 leaf); `wqc-orchestrator@23490d4` on `feature/sv-stark-v2-required` (bit 5 in `required_features` of a v2 task, no v1 fallback); `wqc-node@56dca9a` `wqc-core@5a2f2ce` on `feature/sv-stark-v2-prover` (node `sv_max_rows` from core `/sysinfo`, bit 5, refusing `sv_leaf_rows` over it, `sv_digest` kept; core proves v2 leaves) and `wqc-orchestrator@3eb0331` on `feature/sv-stark-v2-leaf` (bid `sv_max_rows`, bit 5, dispatch `sv_leaf_rows`, result `sv_digest`). Prior snapshot: `wqc-orchestrator@33d91be` `wqc-node@4be0d4d` on `feature/work-budget` (announcement `work`, `deadline_secs`, `signature_v2`, bit 4); `wqc-orchestrator@e7685ef` `wqc-node@881f684` on `feature/gate-split` (gate-half keys `control` and `target`, `supported_features` bit 3); `wqc-orchestrator@6662024` `wqc-node@e7bd9f6` on `feature/network-contraction` (network tree keys); `wqc-orchestrator@206493a` `wqc-node@e81930c` on `feature/contraction-tree` (`contraction_tree` suffix); `wqc-orchestrator@8cf0f2d` `wqc-node@2718da4` `wqc-p2p-proxy@7898c96`
- **Audience:** Implementers of a worker node, an orchestrator, or a libp2p proxy
- **Related:** [`spec/architecture-current.md`](architecture-current.md), [`spec/circuit-payload.md`](circuit-payload.md), [`spec/economics.md`](economics.md)

## Scope

This document is the source of truth for the **libp2p wire contract** between the
orchestrator and worker nodes: protocol IDs, framing, signature payload layouts, and
message shapes.

Three repositories implement it and must agree:

| Repository | Role |
|------------|------|
| `wqc-orchestrator` | Signs announcements and dispatch; consumes bids, results, PCS bundles |
| `wqc-node` | Verifies orchestrator signatures; signs bids and PCS bids |
| `wqc-p2p-proxy` | rust-libp2p sidecar that terminates libp2p on the orchestrator's behalf |

The orchestrator has no libp2p host of its own: all P2P goes through `wqc-p2p-proxy`
over a Unix socket (`WQC_P2P_PROXY_SOCKET`, required).

Client-facing HTTP is out of scope — see `wqc-orchestrator/openapi/openapi.yaml`. The
only node-facing HTTP call is `GET /api/v1/p2p/bootstrap`, which pins the orchestrator
PeerID and Ed25519 public key before any P2P traffic.

## 1. Protocol inventory

Default bootstrap port is `4001`.

| Protocol ID | Direction | Ack | Purpose |
|-------------|-----------|-----|---------|
| gossipsub topic `wqc-global-announcements` | Orchestrator → mesh | — | Broadcast `TaskAnnouncement` |
| `/wqc/task-announce/1.0.0` | Orchestrator → Node | none | Announce fallback to directly connected peers when the mesh has not formed |
| `/wqc/tensor-net/1.0.0` | Node → Orchestrator | **yes** | Signed lottery bid |
| `/wqc/tensor-dispatch/1.0.0` | Orchestrator → Node | none | Signed `SubTask` |
| `/wqc/tensor-result/1.0.0` | Node → Orchestrator | none | Slice result with leaf STARK |
| `/wqc/tensor-pcs-req/1.0.0` | Orchestrator → Node | none | Nominate a leaf PCS builder |
| `/wqc/tensor-pcs/1.0.0` | Node → Orchestrator | **yes** | Deliver leaf PCS bundle or refuse |
| `/wqc/tensor-pcs-open/1.0.0` | Orchestrator → Nodes | none | CAS-backed PCS open call |
| `/wqc/tensor-pcs-bid/1.0.0` | Node → Orchestrator | none | Spill-policy bid on an open call |

The proxy enforces direction with two whitelists. `/wqc/tensor-pcs-open/1.0.0` is
outbound-only and `/wqc/tensor-pcs-bid/1.0.0` is inbound-only; mixing them is a
configuration error, not a fallback path.

## 2. Framing

Every stream carries **exactly one JSON message**, and the message is delimited by
**end of stream**, not by a length prefix:

1. The sender opens a stream on the protocol ID.
2. The sender writes the full JSON body.
3. The sender half-closes the write side.
4. The receiver reads to EOF and parses the whole buffer as one JSON value.

Do not attempt to pipeline several messages on one stream.

### 2.1 Acknowledgement

Only `/wqc/tensor-net/1.0.0` (bids) and `/wqc/tensor-pcs/1.0.0` produce a reply. After half-closing, the sender reads the
response to EOF and parses it as JSON:

```json
{ "ok": true }
```

```json
{ "ok": false, "error": "reason" }
```

Anything that is not `ok: true` must be treated as rejection. Every other protocol is
fire-and-forget: a successful write means delivered, not accepted. A node sends a bid
up to three times, 100 ms apart, until it is acknowledged. A node keeps a leaf PCS
that was not acknowledged and sends it again about 30 s later.

Note that the length-prefixed JSON control frames used between the orchestrator and
`wqc-p2p-proxy` are a **different** protocol on a Unix socket. They are an internal
detail of that pair and are not part of the swarm wire contract. The proxy names the
peer of each inbound stream, and the orchestrator trusts it as the sender, so only the
socket's owner may connect: the proxy makes the socket 0600.

### 2.2 Inbound limits

Anyone can dial the orchestrator, so it reads each inbound stream on its own and
limits what one peer can hold. A stream over a limit is dropped or reset; the
sender may see nothing more than a failed or unanswered stream.
The proxy counts the streams it drops before the orchestrator reads them, by reason
(`wqc_p2p_proxy_inbound_dropped_total{reason}`: `accept_queue_full`, `too_many_streams`,
`no_session` when no orchestrator is on the socket), served on `WQC_P2P_METRICS_ADDR`.

| Limit | Value |
|-------|-------|
| Body of `/wqc/tensor-result/1.0.0` and `/wqc/tensor-pcs/1.0.0` | 32 MiB |
| Body of any other inbound protocol | 64 KiB |
| No byte received | 30 s; 5 s for a body limited to 64 KiB, and for an unknown peer's body up to its admission |
| Whole body | 300 s; 10 s for a body limited to 64 KiB, and for an unknown peer's body up to its admission |
| Open streams per peer | 32 |
| Open streams, all peers | 512 |
| More open streams of known peers, once the 512 are taken | 256 |
| Reserved streams per peer (expected answers) | 4 |
| Inbound connections of unknown peers, per address (an IPv6 /64) | 8 |
| Open streams of unknown peers, per address | 8 |
| New streams of an unknown peer | 10 a second, after a burst of 64 |
| Inbound connections of one peer, known or not | 8 |
| Wait for admission (result, PCS) | none; refused at once from a peer neither reserved nor known |
| Rate of an admitted body (result, PCS), past 20 s after its admission | 128 KiB/s on average |

These are the limits of `wqc-p2p-proxy`. The largest body a node sends is the result
of a 20-qubit scalar or expectation leaf (dispatched with wide leaves on,
`WQC_SV_WIDE_LEAVES`): about 22 MiB of JSON, the 16 MiB state in base64 and up to
about 0.5 MB of proof. A node reports a larger result as a failure, and a larger
leaf PCS as refused. The bytes past the first 256 KiB of each stream also come out
of a shared budget (`WQC_P2P_INBOUND_BUDGET_MIB`, 64 by default) of which one peer
may hold half; a stream waits for it rather than being dropped, within the 300 s.

A result or PCS body past its first 256 KiB also waits for the orchestrator to admit
it. Such a body from a peer that is neither on a reserved stream nor known (below) is
refused at once and never waits: a peer id costs nothing, and one waiting would hold a
stream and, once admitted, the admission it trickles its body through. A node is known
once it was sent the sub-task or PCS request it answers, so a node needs nothing new.
The orchestrator admits by the memory it can spare: first the answers it waits for (the
bodies on reserved streams, below; the proxy marks these `reserved` in `inbound_wait`),
then the others. Within each, the peer with fewer bodies admitted goes first, then the
peer admitted longest ago, then the oldest body. A peer's other streams are not marked,
even while it has an answer outstanding: one dispatched peer could otherwise queue up to
its stream limit ahead of every answer that comes after. Until then the stream
is left unread, so flow control holds the node's write. The wait has no time limit, and
the 30 s and 300 s limits start again once the body is admitted. Past 20 s after its
admission, the body must also average 128 KiB/s, half the slowest uplink a node allows
itself, or it is cut off; time spent waiting for the byte budget does not count against
the rate, though the 300 s still counts it. Trickling, a body would otherwise hold its
admission and its bytes for the whole 300 s. If the node's write
times out meanwhile, its outbox sends the result again. While a result from a node waits for
admission, waits for one of the results handled at once (a small body that needed no
admission), or is being handled, the orchestrator does not time that node out for any
sub-task it holds, each for up to 30 minutes past its deadline. A body waiting for
admission is unread, so which sub-task it answers is not known yet.

Many peer ids could together hold every stream and the whole budget. So when the
orchestrator sends a peer a dispatch (`/wqc/tensor-dispatch/1.0.0`) or a PCS request
(`/wqc/tensor-pcs-req/1.0.0`), it expects one result or one PCS from that peer within
6 hours. That answer opens a reserved stream: it is not counted in the per-peer or
all-peer stream limits, and its bytes past the first 256 KiB come from a separate
reserved budget (`WQC_P2P_RESERVED_BUDGET_MIB`, 64 by default) of which one peer may
hold one largest body. Each expectation admits one stream at a time. A stream
that ends without delivering its body (the node's write timed out while it waited, say)
gives the expectation back, with the same deadline, so that the node's resend is reserved
too; a delivered body uses it up. A node needs nothing new for this; a second answer to
the same dispatch, once the first is delivered, takes the ordinary limits.

The proxy keeps its expectations and known peers in memory only. A proxy that starts
again would refuse a dispatched node's large answer as a body from an unknown peer, and
the orchestrator, never seeing it wait, would time the node out. So the orchestrator
remembers each dispatch and PCS request it has sent and not had answered, for the same
6 hours, and tells a proxy that connects with `expect` (peer, protocol), which reserves as
the dispatch did. It sends `expect` only to a proxy whose `hello_ok` sets `expects`: an
older proxy ends the session on an op it does not know.

A node reconnects to a proxy that starts again and resends its answer at once, often
before the orchestrator has connected and told its expectations. So until 10 seconds
after the orchestrator's `hello`, an unknown peer's large body waits, unread and for at
most 30 seconds, to become known instead of being refused; from then on it is refused as
above. An orchestrator that starts again has nothing to tell: it fails the tasks it had
in flight, without slashing their nodes, before it serves again.

A peer id also costs nothing when it bids, so the proxy remembers which peers the
orchestrator has dealt with. A peer is known for 24 hours after the orchestrator
accepted its bid (`InboundOk`: the bid was signed by a registered operator with free
stake) or sent it a sub-task or a PCS request. A bid held until its operator has free
stake (§5) is acked but does not make its peer known, since anyone can register an
operator key; the orchestrator says so with `known: false` in `inbound_ok`. A PCS open call (§9) goes to every
connected peer and makes none of them known. Once the 512 streams are taken, known peers open up to
256 more, at most 32 each. The limits per address and the stream rate count only
unknown peers, so other ids on a node's address do not hold it back; a connection past
the 8 of its address is closed. A peer's open connections stop counting once it is
known, and a peer that reconnects keeps its stream rate. The proxy keeps the rates of
16,384 unknown peers; past that, it forgets the one used longest ago. Nodes behind one NAT share their address's allowance
until a bid of theirs is accepted. An unknown peer sends only bids, one stream each, so
its address holds 8 streams: a host must have 64 addresses to take the 512. A bid, or any
other body limited to 64 KiB, must arrive within 10 s with no gap of 5 s, and so must an
unknown peer's result or PCS up to its admission; a node writes them at once, and
trickled they would hold their streams for the 300 s a result may take. Known and
reserved peers' results and PCS keep the 30 s and 300 s. A
node needs nothing new for this.

### 2.3 Orchestrator to node

A node offers the orchestrator-to-node protocols only on a connection whose peer is
the orchestrator; to any other peer the negotiation fails. It queues up to 256 accepted
streams and drops one that finds the queue full. It does not offer the bid and result
protocols. The orchestrator's streams to nodes are independent of each other, and one
that is not opened and written within 20 s fails.

A node keeps at most 64 inbound connections established and 16 in their handshake, and
4 connections in total to one peer, whichever side dialed; past them an inbound
connection is denied. Anyone can open one from a fresh key, and the node must still
answer the orchestrator in time. The node dials the proxy itself, so its connection to
the orchestrator is outbound and not counted: strangers who fill the 64 keep honest
gossip peers out, not the orchestrator.

## 3. Authentication

Both directions authenticate with **Ed25519 detached signatures over a deterministic
binary payload**, carried as base64 in the JSON envelope. The JSON itself is never the
signed input — do not re-serialize and sign the JSON.

| Direction | Key | Where the verifier gets it |
|-----------|-----|----------------------------|
| Orchestrator → Node | Orchestrator identity key | `public_key_b64` from `GET /api/v1/p2p/bootstrap` |
| Node → Orchestrator | Node identity key | The libp2p peer ID of the stream |
| Node → Orchestrator (economic) | Operator key | Payout registry, keyed by `operator_id` |

For every inbound stream the orchestrator additionally requires that the **stream peer
ID equals the `node_id` in the message body**. All four node-to-orchestrator protocols
enforce this, and a mismatch is rejected before any economic check. A node therefore
cannot bid, deliver, or claim payment as another node even with a valid signature.

### 3.1 Serialization rules for signed payloads

These rules are shared by all payload layouts in §3.2:

- Every fixed-width numeric field is **big-endian** (network order). Rust implementations
  must use `to_be_bytes()`; Go uses `binary.BigEndian`.
- Strings are raw UTF-8 concatenated **without length prefixes**, except where a layout
  explicitly specifies a length prefix.
- `int64` fields are two's complement.
- Field order is exactly as listed. There is no separator between fields, so the layouts
  are only unambiguous because the field set is fixed.
- The v1 `SubTask` dispatch layout breaks the last rule: its optional fields are omitted
  when zero without a mark, so a dispatch with only `mps_time_split` 120 and one with only
  `deadline_secs` 120 sign the same bytes. Its `signature_v2` layout marks every optional
  field and gives every string a length.

### 3.2 Signed payload layouts

**`TaskAnnouncement`** — signed by the orchestrator, verified before bidding:

```
task_id            []byte
global_qubit_count uint32 BE
required_features  uint32 BE
bid_difficulty     uint32 BE
required_votes     uint32 BE
nonce              uint64 BE
```

**`TaskAnnouncement` v2** — an announcement with `work` is also signed over the
v1 layout followed by its budget, in `signature_v2`
([`work-budget.md`](work-budget.md) §3):

```
(v1 layout)
deadline_secs      uint32 BE
traffic_bytes      uint64 BE
flops              uint64 BE
```

A node that reads `work` verifies `signature_v2` and drops the announcement
when it is missing or wrong, or when `required_features` has bit 4 but `work`
or `deadline_secs` is missing (stripping them leaves `signature` valid). An
older node ignores the new keys and verifies `signature`.

**`Bid`** — signed by the node identity key:

```
task_id              []byte
node_id              []byte
max_qubit_capability uint32 BE
current_load_factors uint32 BE
timestamp            int64 BE
lottery_attempt      uint64 BE
lottery_proof        []byte (opaque)
supported_features   uint32 BE
```

`max_mps_qubits`, `sv_max_rows` and `max_bond_dim` are **not** in this layout. The
concatenation has no length prefix, so appending a field would make older bids fail
verification. They travel as JSON fields (omitted when 0), and a bid with capability bit 10
also signs them in `signature_v2`:

```
(Bid layout)
max_mps_qubits       uint32 BE
sv_max_rows          uint64 BE
max_bond_dim         uint32 BE
```

The orchestrator refuses a bid that sets bit 10 unless `signature_v2` verifies against the
same node key. A bid without bit 10 keeps the older behaviour: `max_mps_qubits` and
`sv_max_rows` are taken unsigned, and `max_bond_dim` is dropped. Its limit counts as 128,
the default `WQC_MPS_MAX_BOND_DIM` that cores before the limit existed lowered every sweep
to; such a core set lower still truncates below 128, which its bid cannot show.
`signature` is unchanged, so an orchestrator that does not know `signature_v2` still
verifies the bid.

The orchestrator uses `max_mps_qubits` only to decide whether a slice fits the node's MPS
workspace: at χ 128 or below the slice's sites must not exceed it, and above χ 128 it must
be at least `N · χ² / 128²` ([`mps-scalar.md`](mps-scalar.md) §2). A missing field falls
back to `max_qubit_capability`. A missing `sv_max_rows` means the node proves no v2 leaf
(§5). `max_bond_dim` is the largest χ the node's core runs; selection keeps only nodes
whose limit runs the slice's χ.

**Operator signature on a bid** — a second, independent signature by the operator key,
binding the economic identity that will be paid:

```
operator_id
node_id
task_id
stake_amount  (decimal string, Planck integer)
```

**`SubTask` dispatch** — signed by the orchestrator. This is the only layout that uses
length prefixes, because it embeds variable-length JSON:

```
task_id              []byte
parent_task_id       []byte
circuit_id           []byte
slice_id             []byte
qubit_count          uint32 BE
original_qubit_count uint32 BE
required_votes       uint32 BE
assignments_count    uint32 BE
  for each assignment:
    edge_id          []byte
    value            uint8
circuit_json_len     uint32 BE
circuit_json         []byte   (json.Marshal of the circuit array)
mps_max_bond_dim     uint32 BE
output_mode_len      uint32 BE
output_mode          []byte
shots                uint64 BE
classical_bit_count  uint32 BE
sample_seed          uint64 BE
observables_json_len uint32 BE
observables_json     []byte
mps_site_order_len   uint32 BE
mps_site_order       count x uint32 BE
security_level_len   uint32 BE
security_level       []byte
mps_time_split       uint32 BE   (omitted when 0)
contraction_tree_len uint32 BE   (omitted when the task has no tree)
contraction_tree     []byte      (JSON; omitted together with the length)
sv_leaf_rows         uint64 BE   (omitted when 0)
sv_cut_count         uint32 BE   (omitted with the rest of sv_segment when absent)
sv_cuts              count x uint32 BE
sv_segment_index     uint32 BE
deadline_secs        uint32 BE   (omitted when 0, §6)
```

Scalar tasks carry `statevector_scalar` for `output_mode`; `shots`,
`classical_bit_count`, and `sample_seed` are unused and normally zero. The
orchestrator stores an empty client mode as `statevector_scalar` before
dispatch. An empty `mps_site_order` means identity. An empty `security_level`
means the FRI default. `mps_time_split` is the gate index that splits a scalar
into two MPS sweeps. It is omitted when zero so an older node still verifies
ordinary dispatches; a node that does not know the field rejects only
time-split tasks. `contraction_tree` is the exact-tree JSON from
[`contraction-tree.md`](contraction-tree.md). Both the length and the JSON are
omitted when the task has no tree, so those dispatches stay byte-identical. A
tree task has `mps_time_split` zero, so the suffix starts at
`contraction_tree_len`. An older node rejects only that signature. The JSON
keys are in struct order (`kind` when set, `nodes`, `peak_bytes`, `sliced` when
non-empty, then each
node's `op`, `left`, `right`, and each operand's one key out of `ket0`, `gate`,
`node`, `bra0`, `control`, `target`). One qubit of `H` as a state tree is
`{"nodes":[{"op":"contract","left":{"ket0":0},"right":{"gate":0}}],"peak_bytes":32}`,
and as a network tree is
`{"kind":"network","nodes":[{"op":"contract","left":{"ket0":0},"right":{"gate":0}},{"op":"contract","left":{"bra0":0},"right":{"node":0}}],"peak_bytes":128}`.
The node re-encodes the tree it decoded before it checks the signature, so it
must know every key: a node without `kind` and `bra0` rejects every network
tree task. A tree that takes a gate as `control` and `target` halves is sent
only to nodes whose bid carries `supported_features` bit 3 (below), and a tree
with `sliced` edges only to nodes with bit 17.
`deadline_secs` follows the same rule: it is sent only to nodes whose bid carries
bit 11, a dispatch without it stays byte-identical, and an older node rejects the
signature of one with it.

`noise_model`, `measurement_spec_hash` and `sv_leaf_qubits` are not in this layout. A
node does not read the last two (its core computes the measurement spec from the signed
circuit), but `noise_model` changes what it computes (bit 12). The v1 layout also reads
more than one way (§3.1). So a dispatch to a node whose bid carries bit 13 is also signed
over the layout below, in `signature_v2`:

```
domain               "wqc-dispatch-v2" (15 bytes)
task_id              uint32 BE length + bytes
parent_task_id       uint32 BE length + bytes
circuit_id           uint32 BE length + bytes
slice_id             uint32 BE length + bytes
qubit_count          uint32 BE
original_qubit_count uint32 BE
required_votes       uint32 BE
assignments_count    uint32 BE
  for each assignment:
    edge_id          uint32 BE length + bytes
    value            uint8
circuit_json         uint32 BE length + bytes (as in v1)
mps_max_bond_dim     uint32 BE
output_mode          uint32 BE length + bytes
shots                uint64 BE
classical_bit_count  uint32 BE
sample_seed          uint64 BE
observables_json     uint32 BE length + bytes (as in v1)
mps_site_order       uint32 BE count + count x uint32 BE
security_level       uint32 BE length + bytes
mps_time_split       uint32 BE   (0 when none)
contraction_tree     uint8 1 + uint32 BE length + JSON (as in v1), or uint8 0
sv_leaf_rows         uint64 BE   (0 on a v1 leaf)
sv_segment           uint8 1 + cut count, each cut, index (uint32 BE each), or uint8 0
deadline_secs        uint32 BE   (0 when none)
noise_model          uint8 0 when absent; else uint8 1, uint8 flags
                     (1 depolarizing_p, 2 readout_error), then each flagged value's
                     IEEE 754 bits as uint64 BE, in that order
cproof               uint8 1, then m, j_first, j_count (uint16 BE each);
                     absent, not uint8 0, when the dispatch has no cproof
```

`cproof` is a contraction proof job (§6.2). It follows every other field, and only when
present, so every other dispatch keeps its bytes. A node that does not know the field
re-encodes the dispatch without it and rejects the signature; it has no bit 18, so it is
never sent one.

The noise values are signed as bits, not JSON, so the two sides need not write the
numbers alike. A node with bit 13 verifies `signature_v2` only and refuses a dispatch
without it; stripping it, or changing any field it covers, fails. The orchestrator still
sends `signature` over the v1 layout, which such a node does not read. A node without
bit 13 is sent no `signature_v2` and verifies `signature` as before. A node with bit 13
therefore needs an orchestrator that sends `signature_v2`: deploy the orchestrator
first. Every task now asks for bit 13 (§4), so a node without it no longer bids.

**`PcsRequest`** — signed by the orchestrator:

```
sub_task_id      []byte
parent_task_id   []byte
slice_id         []byte
node_id          []byte
issued_at_unix   int64 BE
request_kind     []byte   (empty for majority nomination)
leaf_proof_hash  []byte   (empty for majority nomination)
```

Leaving the last two empty keeps the payload byte-identical to the pre-open-call
version, so older nodes verify open-call-era majority nominations unchanged.

**`PcsOpenCall`** — signed by the orchestrator:

```
parent_task_id      []byte
sub_task_id         []byte
slice_id            []byte
leaf_proof_hash     []byte
leaf_proof_bytes    uint64 BE
cas_presigned_url   []byte
r_pcs_planck        []byte
deadline_unix       int64 BE
issued_at_unix      int64 BE
refused_count       uint32 BE
  for each refused builder, lexicographically sorted:
    id_len          uint32 BE
    id              []byte
```

Sorting the refused builders is required — the set is unordered in memory, and an
unsorted encoding would produce a signature the receiver cannot reproduce.

**`PcsBid`** — signed by the node:

```
sub_task_id         []byte
node_id             []byte
leaf_proof_hash     []byte
pcs_memory_policy   []byte
issued_at_unix      int64 BE
```

## 4. Task announcement

The orchestrator gossips a signed announcement so nodes can enter the permissionless
bidding lottery. When the mesh has not formed — a small swarm with a single bootstrap
peer is the common case — it also streams the same envelope to directly connected peers
over `/wqc/task-announce/1.0.0`.

```json
{
  "announcement": {
    "task_id": "uuid-v7-task-identifier",
    "global_qubit_count": 3,
    "required_features": 3,
    "bid_difficulty": 2,
    "required_votes": 2,
    "nonce": 18446744073709551615
  },
  "signature": "<base64 ed25519>"
}
```

`sv_leaf_rows` asks the node to prove the sub-task as a v2 (sv-stark) leaf and
gives the leaf's gate rows `W` (§6.1). It is omitted when zero, so a v1
dispatch stays byte-identical and a node that does not know the field rejects
only v2 dispatches. A v2 sub-task has no tree and `mps_time_split` zero, so the
suffix is these 8 bytes alone, unless the sub-task proves the tail of a cut
circuit.

`sv_segment` (`{"cuts": [c], "index": 1}`) makes the v2 leaf the tail of a
circuit too deep for one leaf ([`zk-STARK.md`](zk-STARK.md) §6.7): `circuit` is
the whole circuit, `cuts` are indices into its unitary gates, `index` is the
segment proved (the last), and `sv_leaf_rows` is that segment's `W`. It follows
`sv_leaf_rows` in the signed layout, so an uncut dispatch stays byte-identical
and a node that does not know the field rejects only cut ones.

A task with a network tree also carries `deadline_secs`, `work`
(`traffic_bytes`, `flops`), and `signature_v2` (§3.2), and sets bit 4. A node
bids only if it expects to finish in time ([`work-budget.md`](work-budget.md)).


`required_features` is a gate-capability bitmask. A node derives its own mask from
`wqc-core` `GET /gates` at startup and skips announcements it cannot execute.

| Bit | Name | Set by the node when `/gates` lists | Required by the orchestrator when |
|-----|------|-------------------------------------|-----------------------------------|
| `1 << 0` | standard gates | `H`, `X`, `Y`, `Z`, `S`, `T`, `CNOT`, `CZ`, `CCNOT` | the circuit has one of those, `MEASURE`, `RESET`, or `IF`, or nothing else applies |
| `1 << 1` | rotations | `RX`, `RY`, `RZ` | the circuit has a rotation |
| `1 << 3` | network gate split | `NETWORK_GATE_SPLIT` | the attached network tree takes a gate as halves ([`contraction-tree.md`](contraction-tree.md) §5) |
| `1 << 4` | work budget | — (set when core `GET /sysinfo` reports `tn_seconds_per_byte` and `tn_seconds_per_flop` within bounds) | the announcement carries `work` ([`work-budget.md`](work-budget.md)) |
| `1 << 5` | sv-stark v2 leaf | — (set when core `GET /sysinfo` reports `sv_seconds_per_row` and the node's `sv_max_rows` from it is nonzero; the bid then carries `sv_max_rows`) | the task's unsliced sub-task is a v2 leaf (§6.1): every bidder must prove v2 leaves, and the sub-task goes only to nodes whose `sv_max_rows` covers it |
| `1 << 6` | sv-stark v2 mid-circuit leaf | — (set with bit 5 when core `GET /sysinfo` also reports `sv_dynamic: true`) | the v2 task's circuit has mid-circuit semantics (§6.1): every bidder must prove its rewritten leaf |
| `1 << 7` | sv-stark v2 state outputs | — (set with bit 5 when core `GET /sysinfo` also reports `sv_state_outputs: true`) | the v2 task is `statevector_scalar` or `expectation` (§6.1): every bidder must prove its unitary leaf and publish the final state (§7) |
| `1 << 8` | sv-stark v2 segments | — (set with bit 5 when core `GET /sysinfo` also reports `sv_segments: true`) | the v2 task's circuit is too deep for one leaf and only its tail is proved (§6.1): every bidder must prove a segment leaf from the state the head reaches |
| `1 << 9` | sv-stark v2 wide leaves | — (set with bit 5 when core `GET /sysinfo` also reports `sv_max_qubits` of 20 or more) | the v2 task's leaf has 17 to 20 qubits, ancillas included (§6.1): every bidder must prove it, budgeting its basis states |
| `1 << 10` | signed capacity | — (set on every bid; the bid then carries `signature_v2`, §3.2) | never yet; an orchestrator refuses a bid that sets it without a valid `signature_v2` |
| `1 << 11` | dispatch deadline | — (set on every bid) | never; a dispatch to a node whose bid sets it carries `deadline_secs` (§6) |
| `1 << 12` | noisy terminal samples | `NOISY_TERMINAL_SAMPLES` | the task is noisy `sample_counts` whose circuit measures only at the end ([`circuit-payload.md`](circuit-payload.md) §6): a core without it returns the counts without the noise, and its vote would disagree |
| `1 << 13` | signed dispatch | — (set on every bid) | every task announcement (PCS open-call bids, §9, carry no `required_features`): a node without it checks only the v1 `signature`, which leaves fields unsigned or ambiguous (§3.1). A dispatch carries `signature_v2` (§3.2), and the node refuses one without it |
| `1 << 14` | sampling generator | `SAMPLING_RNG_CHACHA20` | the task is `sample_counts` proved by v1 leaves: a core without it draws shots, mid-circuit outcomes and noise from another generator than [`zk-STARK.md`](zk-STARK.md) §7.1, and its counts disagree with the quorum and the spot-check reference. A v2 leaf draws its counts with its own integer sampler and does not require it |
| `1 << 15` | exact measurement marginal | `MEASURE_EXACT_MARGINAL` | the task is `sample_counts` sampled one shot at a time (mid-circuit or noisy) and proved by v1 leaves: a core without it draws each `MEASURE` from the marginals of the state on the $10^{-4}$ grid instead of the state reached ([`zk-STARK.md`](zk-STARK.md) §7.1), so its counts disagree with the quorum and the spot-check reference |
| `1 << 16` | portable v1 math | `V1_PORTABLE_MATH` | the task is computed by v1 leaves, whatever its `output_mode`: a core without it takes `sin`, `cos` and `hypot` from the platform's libm and picks its matrix-product kernel by CPU, so its result can differ from the quorum's and the spot-check reference's in the last bit, and a vote snapped to the grid can land on another point. A core lists it only when it computes on the CPU backend: by default, and also when it was asked for WebGPU but found no adapter and fell back to the CPU. The optional WebGPU backend merges MPS sites in `f32` and does not have this property ([`circuit-payload.md`](circuit-payload.md) §4), so a node whose core computes on it bids on no v1 task. A v2 leaf already computes with the same libm on every platform and does not require it |
| `1 << 17` | network edge slice | `NETWORK_EDGE_SLICE` | the task's network tree has `sliced` edges ([`contraction-tree.md`](contraction-tree.md) §2, §3.3): a core without it refuses the slice's `n_<edge>` assignments, and a node without it re-encodes the tree without `sliced` and rejects its signature |
| `1 << 18` | contraction proof | `CONTRACTION_PROOF` | a task's contraction proof jobs (§6.2), on their own announcement only: a core without it ignores `cproof` and returns the slice's contraction, which the orchestrator refuses as a proof and slashes. The quorum's slices of the same task do not require it |

A change to `wqc-core` that changes what an honest core returns for the same dispatch (another generator, other rounding, another order of terms) takes a new bit, listed by the core in `/gates` and required by the orchestrator for the tasks it changes. The orchestrator requires it from the same release that switches its spot-check reference core. A node with an older core then does not bid on those tasks, rather than be slashed for an answer that was right under its own release.

Bit 2 is reserved by the orchestrator for noise channels: noise written into the circuit
itself, as gates. No node sets it yet. Bit 12 is not that: it says the core samples a
`noise_model` on a circuit that measures only at the end.

## 5. Bid

```json
{
  "task_id": "uuid-v7-task-identifier",
  "node_id": "12D3KooW...",
  "max_qubit_capability": 34,
  "max_mps_qubits": 1638,
  "sv_max_rows": 262144,
  "max_bond_dim": 512,
  "current_load_factors": 0,
  "timestamp": 1717776000,
  "lottery_attempt": 0,
  "signature": "<base64>",
  "signature_v2": "<base64>",
  "lottery_proof": "<base64>",
  "stake_amount": "50000",
  "supported_features": 1027,
  "location": { "latitude": 35.6, "longitude": 139.7, "country": "JP", "city": "Tokyo" },
  "operator_id": "<sha256 hex of operator pubkey>",
  "operator_sig": "<base64>",
  "metrics_summary": {
    "pending_tasks": 0,
    "outbox_pending": 0,
    "p2p_connected_peers": 3,
    "p2p_orchestrator_connected": 1,
    "core_timeouts_total": 0,
    "uptime_seconds": 3600
  }
}
```

`stake_amount` is a **decimal string**, not a number, because it is a Planck-denominated
big integer.

`location` is egress GeoIP telemetry, not device GPS. `metrics_summary` is an unsigned
health snapshot that the orchestrator re-exports as Prometheus gauges labeled by
`node_id`. `max_mps_qubits` is the χ=128 MPS compact width for scalar slices: the sites
that fit 80% of the node's memory budget (1638 at 1 GiB). `location` and `metrics_summary`
are covered by no signature; `max_mps_qubits` is covered by `signature_v2` when the bid sets
bit 10 (§3.2).
`metrics_summary` must not be trusted for consensus or payment. `max_mps_qubits`
only chooses the scalar slice width and the nodes that may receive a scalar sub-task; a node that overstates it is still bounded by
the core memory check on `N · χ² · 32` bytes.

The node's memory budget is what is free on its host now, up to the budget its operator
configures. The reference node is configured by `WQC_MAX_MEMORY_GB`, which defaults to, and
may not exceed, total RAM less 1 GiB (2 GiB from 16 GiB of RAM). Each bid then caps that
budget at the host's free memory plus the core's own resident memory, less 512 MiB.
A sub-task runs in the core, so the core's own memory counts as free to it; the core reports
it as `process_memory_bytes` in `GET /sysinfo`, and with a core that does not, the configured
budget stands. Free memory is what the host can give without pushing other programs out: on
Linux `MemAvailable`, on Windows the available physical memory (free plus standby), on macOS
total memory less app, wired and compressed memory; each counts file cache as free.
`max_qubit_capability`, `max_mps_qubits` and `sv_max_rows` follow from the capped budget,
so a node with other programs running offers less, and an idle one offers what it has. A bid never offers more than the configured
budget gives. The node reads free memory only while it holds no sub-task, because the
memory of a sub-task it runs would count as taken; while one runs, the budget read when the
node was last idle stands. The node accepts any dispatch within its configured capacity,
because a dispatch it refuses looks to the orchestrator like a timeout. If free memory has
dropped since the bid, it checks again when it would start the sub-task. When the sub-task
no longer fits, it reports a compute failure (§7) instead of running out of memory, and
the sub-task is dispatched again without a slash.

`sv_max_rows` is the largest v2 leaf the node proves, in effective rows `W_eff`
(§6.1: its gate rows `W`, plus the basis states above 2^16 and a sampling leaf's
Born tables). The node sets it from its own memory and speed, so that the leaf fits and finishes within
the v2 timeout (§6.1). It is at most 2^22 (`wqc_sv_max_rows`, the protocol limit
on `W`); a larger value selects nothing more. It is unsigned and omitted when 0.
The reference node takes the smaller of two bounds, both from core
`GET /sysinfo`. Core measures `sv_seconds_per_row` at startup as the slope
between two leaves (n = 12, 8 and 32 rounding steps, 1024 shots), after a
warm-up proof, so a leaf's fixed costs do not count as per-row time; the 90 s
base of the v2 timeout covers them. It reports
`sv_bytes_per_row` and `sv_base_bytes`, `sv_dynamic: true` when it also proves
mid-circuit circuits (bit 6), and `sv_state_outputs: true` when it also proves
`statevector_scalar` and `expectation` tasks with a published state (bit 7),
`sv_segments: true` when it proves tails (bit 8), and `sv_max_qubits`, the most
qubits a leaf of it may have (bit 9 when 20 or more):

- Memory: `sv_base_bytes + sv_bytes_per_row · W_eff` fits 80% of the node's RAM
  budget.
- Time: `1.5 · sv_seconds_per_row · W_eff` fits both the v2 timeout
  (`90 s + 50 µs · W_eff`, at most 330 s) and the node's own compute timeout.

A node that overstates it runs out of memory or time and is slashed like any
other failure. Because the field is unsigned, a node also refuses a dispatch
whose `W_eff` is over its own limit rather than trust the advertised
value.

`operator_id` and `operator_sig` carry the economic identity separately from the node
identity, so one operator can run many nodes. Without them a bid is still valid for
compute but has no payout binding.

The orchestrator itself weights the bids it selects from ([`economics.md`](economics.md)
§6.6, Selection): a client-task bid by its operator's *usable* stake (free stake,
`staked − stake_locked`, plus its open-task reservations) in the window's snapshot, an
open-task bid by its operator's free stake, both at most `S_bid_max`, and every bid by 1
when the task's required stake is 0. `max_qubit_capability` and
`current_load_factors` do not weigh, so a bid cannot lower its chance of selection by
what it names. The bid wire does not change.

*Client tasks* (contraction proof jobs included): as the window opens, just before the
announcement, the orchestrator takes a snapshot of the stake of the operators bound to
the connected peers ([`architecture-current.md`](architecture-current.md)). A bid passes
the stake check only if its `stake_amount` is at most its operator's usable stake in
that snapshot, whether it arrives or the window closes; an operator none of whose nodes
was bound and connected as the window opened is read at its first bid and kept from
then on. The snapshot is kept with the bid session, so a restart during the window
checks bids on the same snapshot. Stake that rises
during the window does not make a bid pass, and stake that falls does not make it fail:
dispatch checks again as it reserves. Such a bid is never held for stake, and one that
fails is dropped and logged. With the Pool (or the refusal record without it,
`WQC_REFUSAL_RECORD`), a bid from a node that the window's presence sample did not find
connected is not selected either (none is left out when that sample failed), so a node
cannot connect in the middle of a window to take work it had no opportunity for. The
window's record then keeps every bid with what it named and its weight, or why it was
left out (`stake`, `not_connected`, `invalid`), those turned away on arrival included, and
each bid that becomes valid (a held one once its stake check passes) adds what it named
to its node's capability record ([`economics.md`](economics.md) §6.6).

*Open tasks*: a bid is used only while its operator's free stake covers its
`stake_amount`, which is what each dispatch to that node locks. A node working on other
tasks may lack that stake for a few seconds. An open-task bid that passes every other
check but this one is held, not refused, and does not bind the peer to its operator
([`economics.md`](economics.md) §4). When the window closes, the orchestrator checks the
stake of held bids, and of kept bids whose stake has since been locked, again. When they
could still complete the group (`required_votes` plus half as many again, rounded up),
it checks them every 2 s, for up to `WQC_BID_QUORUM_WAIT_SECS` (30 s), before it fails
the task for want of bids. A held bid passes the same ban and feature checks as a kept
one and binds the peer when it passes.

Nothing waits for a bid from a banned node, without the required features, naming no
operator or claiming no stake, or whose stake cannot be read; such a bid is dropped and
logged. On mainnet, a bid whose `stake_amount` is above `S_bid_max`
([`economics.md`](economics.md) §6.7) is not valid: no stake freed later makes it
valid, so it is dropped too, not held. With settlement on `SettlementV5`, the
orchestrator requires a stake of every task (`required_stake`,
[`economics.md`](economics.md) §6.7; not a field of the announcement): `S_min` of every
client task (`WQC_STAKE_MIN_WQC`). A bid whose `stake_amount` is
below it is not valid and is dropped, and dispatch refuses a reservation below it. A task
whose required stake is 0 skips the stake check: a bid that names an operator passes it
whatever `stake_amount` it names, without its stake being read, and binds the peer; its
dispatch reserves 0.

A client dispatch reserves from free stake first and moves what is missing from the
operator's open-task reservations (the node's own first, then the oldest), in one
ledger transaction; an open-task dispatch reserves from free stake only
([`economics.md`](economics.md) §6.7, Moving a reservation).

Staying connected without bidding counts as declining ([`economics.md`](economics.md)
§6.6, Refusal), so a reference node that has memory for no task leaves the proxy until it
has. When free memory made it skip `WQC_PAUSE_SKIPS` announcements (3) that its configured
capacity takes within `WQC_PAUSE_WINDOW_SECS` (600), it took none in that time, and it holds
no sub-task and no undelivered result, it disconnects from the orchestrator and does not redial. It reconnects once
free memory, read every `WQC_PAUSE_CHECK_SECS` (30), takes one of the announcements it
skipped, or after `WQC_PAUSE_MAX_SECS` (1800). `WQC_PAUSE_ON_MEMORY=0` turns this off.
Separately, when free memory has kept its bids below its configured budget for
`WQC_BELOW_RECORD_WARN_SECS` (a day), it logs a warning every hour: its capability record
keeps the largest bid of the last `T_cap`, so it refuses the large windows that record
meets. The warning names the two remedies: a declared limit, which the reference node
signs and sends with `wqc-node capability-limit declare` (the operator key derived from
`WQC_TESTNET_NODE_KEY`, run beside the running node), or a lower `WQC_MAX_MEMORY_GB`.

A window still short of the group after that is not failed at once. The orchestrator
sends the same announcement again (same nonce, so the bids already in stay valid) and
collects for 6 s more, then checks the bids again, waiting for an open task's stake only
for what is left of `WQC_BID_QUORUM_WAIT_SECS`. A node decides afresh on each announcement, and one
busy with other work may answer after the first window. Only then is the task failed
and refunded. A bid that comes after the session closed is refused.

At dispatch, the orchestrator locks the stake of every node of a slice's group before
it sends the sub-task to any of them. A node whose stake another task took since the
window is replaced by another bidder, when one is idle and fits. If the group still
cannot be filled, the locks are released, no node is sent the slice, and the slice is
tried again later: a slice is never sent to part of a group for want of stake, so the
group keeps the margin that outvotes one wrong result. A slice that goes out again
after a partial dispatch (a delivery failure) goes only to nodes it was not sent to,
as many as the group still lacks: a node ignores a second copy of a sub-task it
accepted, and would be timed out on it.

Every slice of a task must go out within the task's dispatch window, which opens when
the orchestrator starts dispatching it, once the bids are in and the quorum is
locked. The window ends after 30 minutes in which no slice of the task was
dispatched and no node came back from one (a result, a failure or a timeout), so a
task of many slices, such as the `2^k` slices of a sliced network tree
([`contraction-tree.md`](contraction-tree.md) §3.3), keeps going while its slices
move. However they move, it ends 24 hours after it opened. A slice still waiting when
the window ends fails the task, and the error the client sees names what it last
waited for:

- nodes, for stake as above: `scheduler stopped: no group of nodes took a slice of the
  task, and none returned, for its 30m0s dispatch window`, counted under
  `dispatch_window_ended`;
- the 24-hour cap: `scheduler stopped: the task's slices did not all go out within the
  24h0m0s cap on its dispatch window`, counted under `dispatch_window_ended` too;
- the orchestrator's memory (§6.1): `scheduler stopped: the orchestrator lacked the
  memory to verify the task's v2 proof within its 30m0s dispatch window`, counted under
  `v2_leaf_memory`.

Any other failure met once the window is over is reported the same way. The task is
refunded and no node is slashed. Under load, with more tasks than free nodes, a task
that waits its turn longer than that fails this way.

## 6. SubTask dispatch

```json
{
  "sub_task": {
    "task_id": "encoded-sub-task-id",
    "parent_task_id": "uuid-v7-task-identifier",
    "circuit_id": "sha3-256-of-pruned-circuit",
    "qubit_count": 2,
    "original_qubit_count": 3,
    "slice_id": "01",
    "slice_assignments": [{ "edge_id": "e_0", "value": 1 }],
    "circuit": [{ "type": "H", "params": 0 }],
    "required_votes": 2,
    "mps_max_bond_dim": 128,
    "mps_site_order": [],
    "mps_time_split": 0,
    "output_mode": "sample_counts",
    "classical_bit_count": 2,
    "shots": 1024,
    "sample_seed": 123456789,
    "measurement_spec_hash": "<sha3-256 hex>",
    "observables": [],
    "noise_model": null,
    "security_level": "low"
  },
  "signature": "<base64 ed25519>",
  "signature_v2": "<base64 ed25519>"
}
```

Circuit indices on a branched slice are **local to the compact register**, already pruned and remapped
from the client's global indices. An exact-tree dispatch keeps parent wire numbers and
carries `contraction_tree` ([`contraction-tree.md`](contraction-tree.md)). Gate grammar is in
[`circuit-payload.md`](circuit-payload.md). Single-operand gates are always the bare form
on the dispatch wire (§1.1 there), the form `wqc-core` reads, so a node passes the circuit
through unchanged.

A dispatch to a node whose bid sets bit 11 also carries `deadline_secs`: the sub-task's
timeout less 15 s, at least 1 s, so 75 s for the shortest timeout of 90 s. The 15 s leave
room for the node's report to arrive; the orchestrator never times a sub-task out early,
so they are fewer than the 30 s an announced deadline leaves
([`work-budget.md`](work-budget.md) §2).

The orchestrator times a sub-task out from dispatch and penalizes the node, and a node
runs one sub-task at a time, so a sub-task queued behind a long one can time out before it
starts. The node counts `deadline_secs` from acceptance. When it passes while the
sub-task still waits in the queue, the node reports the sub-task as failed at once and
never runs it; once the sub-task runs, the node waits for core no longer than what is
left. A reported failure is not
penalized. When the slice then lacks nodes for its votes, the orchestrator dispatches it
to a node it has not sent it to, or fails the task when none is left. A node without bit 11 gets no `deadline_secs` and keeps only
the one announced with `work`.

### 6.1 v2 leaves

A v2 (sv-stark) leaf proves that the dispatched circuit, applied to `|0…0⟩`, ends
in a state with the reported digest, and that the reported counts are the leaf's
sampling of that state with `sample_seed`. The proof binds `circuit_id`,
`sub_task_id`, `node_id`, and `slice_id` too.

A task is a **v2 task** when all of these hold at submission:

- It is `sample_counts` without noise, with 1 to 2^16 shots, 1 to 16 classical
  bits and at least one `MEASURE`. Qubits that are not measured, or that no gate
  touches, are allowed: the leaf samples the whole state and counts only the
  measured bits. Or it is `statevector_scalar` or `expectation` (with at least
  one observable) without noise, `MEASURE`, `RESET` or `IF`: a unitary leaf,
  whose node also publishes the final state (§7). A `RESET` or `IF` keeps such a
  task v1. For these `W` is also capped by the
  orchestrator's `WQC_SV_STATE_OUTPUTS_MAX_ROWS` (2^17 by default): a larger
  circuit stays v1 (MPS, contraction), which can run it, rather than fail for
  want of a node whose `sv_max_rows` covers `W`.
- The circuit has a v2 leaf, with at least one rounding step (a circuit of X, Z,
  CNOT, CZ and the like alone has none) and `W` (gate rows: rounding steps ×
  2^(n−1), from `libwqc_stark_verifier`'s `wqc_sv_leaf_rows`) at most 2^22, or
  it is a terminal circuit over that limit (or over the scalar and expectation
  cap) whose tail fits it: the orchestrator cuts it at the earliest gate,
  within the last 2^13 gates, whose tail has at most `WQC_SV_TAIL_MAX_ROWS`
  rows (2^20 by default, and never over the mode's own limit; `wqc_sv_tail_cut`),
  and the sub-task proves only that tail. A smaller tail fits more nodes and
  costs every verifier less; the head it lengthens is computed natively. The
  sub-task is priced, like any other, on the circuit it was dispatched with,
  head and tail ([`economics.md`](economics.md) §2), which is what the quote
  charged for (`sv_segment`, [`zk-STARK.md`](zk-STARK.md) §6.7). A
  circuit with mid-circuit semantics ([`circuit-payload.md`](circuit-payload.md)
  §2.1) has one when its rewritten form does ([`zk-STARK.md`](zk-STARK.md) §6.5):
  every IF holds a one-qubit gate, CNOT or CZ (not CCNOT), and the register plus
  one ancilla per RESET of a used qubit fits the leaf's qubits; `n` in `W` counts
  the ancillas.
- The leaf has at most 16 qubits, ancillas included, or at most 20 when the
  orchestrator dispatches wide leaves (`WQC_SV_WIDE_LEAVES`, off by default).
  Above 16 qubits a leaf's `2^n` basis states weigh in a prover's memory as much
  as its gate rows do ([`zk-STARK.md`](zk-STARK.md) §6.4), so the leaf is
  budgeted as its effective rows `W_eff = W + 3 · (2^n − 2^16)` (`W` up to 16
  qubits), plus, for a `sample_counts` leaf of `shots` s, its Born tables:
  `⌊3 · 2^n / 2⌋ + ⌊3 · D(s) / 2⌋`, `D(s)` the draw table's rows padded to a
  power of two ([`zk-STARK.md`](zk-STARK.md) §6.4;
  `wqc_sv_sampling_effective_rows`, with `n` from `wqc_sv_leaf_qubits`). A node
  covers it when `sv_max_rows ≥ W_eff`, and the timeout below takes `W_eff` for
  `W`. A node refuses a dispatch whose `W_eff` is over its `sv_max_rows`, or
  whose leaf has over 16 qubits when it does not set bit 9. The dispatch carries
  `W` itself in `sv_leaf_rows`, since core checks it against the circuit.

A v2 task is proved as a v2 leaf and nothing else. Its announcement sets bit 5
in `required_features`, bit 6 too when its circuit has mid-circuit semantics,
bit 7 when it is `statevector_scalar` or `expectation`, bit 8 when only its
tail is proved, and bit 9 when its leaf has over 16 qubits, so only nodes that prove such leaves bid. A v2 task carries no contraction tree, MPS time split or
site order, and announces no tree work. With no such bidder the task gets no bids and fails at bid collection, as any task whose required features no node has; an orchestrator built with mid-circuit leaves therefore needs nodes that set bit 6 before it takes such tasks. The
announcement does not carry `W`; at dispatch the orchestrator takes a quorum
group from the bidders with `sv_max_rows ≥ W_eff` and waits for idle ones when
there are too few. When fewer bidders, busy or idle, have `sv_max_rows ≥ W_eff`
than the group needs, waiting cannot help, since the bidders are fixed once the
quorum is locked: the task fails with that reason and its escrow is refunded.
A v2 task is never sliced: it is one sub-task over its register (less any idle wires, below), whatever
the bidders' `max_qubit_capability`, since `sv_max_rows` already bounds the leaf
a node takes. The one exception is a task with wires that no gate (an `IF`'s
gate included), `MEASURE` or observable term touches, whatever its declared
width; a task declared wider than a leaf may be (above) is a v2 task only when
the wires it touches are few enough. The other wires stay `|0⟩`, so the orchestrator drops them, as slices
fixing them at 0 would, and the counts, the `|0…0⟩` amplitude and the
observables' values do not change. The leaf on fewer wires is never larger, in
gate rows or in its `2^n` states, so it is planned first. That sub-task is the leaf on the remaining
wires, in their order: it is dispatched with no slice assignments, the pruned
circuit and observables, `qubit_count` the wires kept (`original_qubit_count`
stays the task's), and `circuit_id` of the pruned circuit. Nodes prove it as any
other v2 leaf, so it needs no bit of its own.

The orchestrator builds the leaf's verifier before it dispatches, one build at a
time, and caches it per circuit, shots, classical bits, tier, and cut. A tail's
verifier also computes the state the head reaches. A build blocks
that dispatch (up to about 16 s at `W` = 2^22; a tail's build adds the head's
run, about 10–30 ns per head gate row in the memory of $2^n$ amplitudes, 14 s for the longest heads on an 8-core Mac). Before it builds, it checks that
verifying the task's root (`wqc_sv_root_peak_bytes`, [`zk-STARK.md`](zk-STARK.md)
§8.5) and building the verifier (`wqc_sv_verifier_peak_bytes`) fit the memory
it can spare; when they do not, the sub-task stays queued and is tried again
after 15 s, until the task's 30-minute dispatch window (§5) ends and it fails. A root
whose peak is over the process's memory limit (the container's, else the
host's `MemTotal`) can never fit, so the task fails at once, refunded. If the
verifier is gone when a result arrives (evicted, or the orchestrator restarted),
it is built again; if that build fails for lack of memory, the result is
rejected and the sub-task is redispatched without a slash.

Every other task goes out as v1 leaves. A recovery
dispatch of a v2 sub-task goes only to a node with bit 5 (and bit 8 for a tail,
bit 9 for a leaf over 16 qubits) and `sv_max_rows ≥ W_eff`.

The timeout of a v2 leaf is `90 s + 50 µs × W_eff`, with no tier multiplier, capped
like every sub-task (330 s by default).

The orchestrator's `WQC_SV_STARK_V2_DISPATCH` (on by default) turns v2 tasks
off: with it off, or under validity-proof settlement (a v2 root has no SNARK
wrap yet), every task is v1 and bit 5 is never required. Its
`WQC_SV_SEGMENTS` (on by default) turns tails off: a circuit too deep for one
leaf then stays v1 and bit 8 is never required. `WQC_SV_TAIL_MAX_ROWS` caps
a tail's `W`. `WQC_SV_WIDE_LEAVES` (off by default) allows leaves of 17 to 20
qubits; such a task requires bit 9 and fails at bid collection when no node sets
it, so it is turned on only where such nodes run. The orchestrator
verifies v2 results whenever they arrive.

### 6.2 Contraction proof jobs

A task whose network tree is proved by contraction proof jobs ([`zk-STARK.md`](zk-STARK.md) §6.8) announces them once
every slice's quorum result is locked, and dispatches them like sub-tasks.

* **Announcement.** Its `task_id` is `<task_id>:cproof`, with `required_votes` 1. It requires
  bits 18, 13, 4 and 16, plus the bits of the task's circuit and network tree (3 and 17), and carries
  `work` and `deadline_secs` for the task's largest job. One bid closes its window. Every bidder
  is kept, and each runs one job at a time.
* **Dispatch.** A job is its slice's sub-task with:
  * `task_id` `<task_id>:cproof:<slice_id>:<j_first>:<attempt>`, the attempt counted from 1;
  * `cproof`: `{"m": 300, "j_first": 2, "j_count": 7}`, signed by `signature_v2` (§3.2);
  * the job's own `deadline_secs`, $\max(3 j_{\mathrm{count}} t,\ 60\ \mathrm{s})$;
  * `shots`, `sample_seed` and `observables` cleared.

  `contraction_tree` is the proof tree. In this version it is the quorum's tree. Its hash is
  blake3 of the tree's JSON as the dispatch signs it (§3.2, `contraction_tree`): keys in
  order, empty fields left out, no whitespace.
* **Node.** A node passes `cproof` to its core with the parent task's id. It refuses a dispatch
  with `cproof` if its core does not list `CONTRACTION_PROOF`. It keeps the bid's budget and
  reservation under the announcement's id. Bids on `<task_id>:cproof`, and the core call, use
  `WQC_CPROOF_TIMEOUT_SECS` (default 1800) in place of `WQC_COMPUTE_TIMEOUT_SECS`
  ([`work-budget.md`](work-budget.md) §4).
* **Result.** §7. The orchestrator verifies it, and pays, slashes or retries the job, up to 3 attempts
  ([`zk-STARK.md`](zk-STARK.md) §6.8). A node whose job does not verify, fails on the node or times out gets no more jobs of the task.

## 7. Result

```json
{
  "sub_task_id": "encoded-sub-task-id",
  "node_id": "12D3KooW...",
  "result_type": "sample_counts",
  "complex_result": { "real": 0.7071, "imag": 0.0 },
  "sample_result": { "counts": { "00": 512, "11": 512 }, "shots": 1024 },
  "proof": {
    "public_inputs": {
      "circuit_id": "sha3-256-of-pruned-circuit",
      "sub_task_id": "encoded-sub-task-id",
      "node_id": "12D3KooW...",
      "slice_id": "01",
      "output_result_hash": "sha3-256-of-canonical-result-json",
      "measurement_spec_hash": "<sha3-256 hex>",
      "security_level": "low"
    },
    "stark_proof_b64": "<base64>"
  },
  "work_report": {
    "trace_rows": 42,
    "gate_count": 2,
    "compute_wall_ms": 12,
    "prove_wall_ms": 340,
    "proof_bytes": 65536,
    "tn_backend": "cpu",
    "vram_peak_bytes": 0
  }
}
```

`complex_result` is present in every mode. `sample_result` and `expectation_result`
appear only in their own mode.
`result_type` must be the dispatch's `output_mode` (`statevector_scalar` when
empty); the orchestrator refuses any other type before the result votes. It also
refuses a `sample_counts` result whose `sample_result` the dispatch cannot give: each
key must be exactly `classical_bit_count` characters of `0` and `1`
([`circuit-payload.md`](circuit-payload.md) §3.1), no count zero, the counts summing to
`shots`, and `shots` the dispatch's. The proof is checked against the counts'
canonical JSON (keys sorted, each a JSON string), so other keys could read as another
result's counts. An `expectation` result must have exactly one value for each observable
`id` of the dispatch and no other: its canonical JSON writes each name as it is, so
another name could read as several observables' values. A refused
result is not slashed; the slice goes to another node. Refusals for what the node
sent count against it, and too many in a window suspend its bids for a while
([`architecture-current.md`](architecture-current.md), Recovery). The orchestrator does not pass a `sample_counts`
result's `complex_result` on to the client ([`circuit-payload.md`](circuit-payload.md) §3).

A v2 leaf result (§6.1) is `sample_counts`. Its `public_inputs` add `sv_digest`, the
terminal-state digest as four Goldilocks words (`[u64; 4]`, JSON numbers), and
`stark_proof_b64` holds the v2 proof (postcard bytes). The orchestrator checks the
proof against the dispatch, `sv_digest`, `sample_seed`, and the canonical counts
JSON, `{"counts":{…},"shots":N}` with keys of exactly `classical_bit_count` bits in
order and no zero counts. It does not run the v1 unitary verifier or the
distribution binding for it. The quorum compares the counts as for v1.

A `statevector_scalar` or `expectation` v2 leaf result carries `sv_digest` the
same way and, in `proof.sv_state_b64`, the final state: `16 · 2^qubit_count`
bytes in base64, each amplitude `re` then `im` as `i64` little-endian in units of
`2^-28`. The orchestrator checks the unitary proof against the dispatch and
`sv_digest`, checks that the state hashes to `sv_digest`, computes the `|0…0⟩`
amplitude and each observable's value from it (`wqc_sv_state_outputs`;
[`zk-STARK.md`](zk-STARK.md) §6.6), and rejects the result unless
`complex_result` and `expectation_result` are exactly those values. It does not
store the state; the stored proof binds its digest. At n = 16 the state is 1 MiB,
about 1.8 MiB in the proxy's frame, within its 64 MiB limit. The quorum then
compares them as for v1 (§7.1); every honest node reports the same ones.

A contraction proof job's result (§6.2) is `statevector_scalar`, with `complex_result` zero.
`stark_proof_b64` holds the job's Appendix B.8 bytes, and `public_inputs.sub_task_id` is the
job's id. It is verified against the job, not voted on, and the leaf PCS of §8 does not apply
to it.

`work_report` is an observation. It is not signed or bound by the proof, so no fee,
reward or slash is computed from it ([`economics.md`](economics.md) §2): the orchestrator
prices the sub-task it dispatched. Nodes also send `tn_backend` and `vram_peak_bytes`,
which the orchestrator ignores as well.

On compute failure the node sends **only** `sub_task_id`, `node_id`, and `error`:

```json
{ "sub_task_id": "…", "node_id": "…", "error": "reason" }
```

### 7.1 Quorum

| Mode | Comparison |
|------|------------|
| `statevector_scalar` | Epsilon match on `complex_result` |
| `expectation` | Epsilon match on each value and on `complex_result` |
| `sample_counts` | **Exact** counts match under the shared `sample_seed` |

Exact matching works because the orchestrator issues one seed per task and copies it to
every sub-task. See [`circuit-payload.md` §4](circuit-payload.md#4-determinism-and-quorum).

## 8. Leaf PCS

After quorum the orchestrator nominates one builder at a time. Two modes share
`/wqc/tensor-pcs-req/1.0.0`:

| Mode | When | Nominee |
|------|------|---------|
| Majority (default) | Proof winner first, then failover within the quorum majority | Winner or next majority candidate |
| Open call | All majority candidates exhausted | First spill-policy bidder, first-wins |

Request:

```json
{
  "request": {
    "sub_task_id": "parent_01-sub",
    "parent_task_id": "parent",
    "slice_id": "01",
    "node_id": "12D3KooW...",
    "issued_at_unix": 1717776000,
    "request_kind": "",
    "leaf_proof_hash": ""
  },
  "signature": "<base64 ed25519>"
}
```

An empty `request_kind` means majority nomination. `request_kind: "open_call"` means the
builder must fetch the leaf proof from CAS, and `leaf_proof_hash` must match that object
(SHA-256 hex).

Response on `/wqc/tensor-pcs/1.0.0` — acknowledged, as a bid is (§2.1); only the
currently nominated node may submit for a slice:

```json
{
  "sub_task_id": "parent_01-sub",
  "node_id": "12D3KooW...",
  "leaf_pcs_b64": "<base64 LeafPcsBundle>",
  "refused": false
}
```

```json
{
  "sub_task_id": "parent_01-sub",
  "node_id": "12D3KooW...",
  "refused": true,
  "refuse_reason": "PCS memory: … (policy=refuse)"
}
```

Refusal is permanent for that node and is the expected outcome when the builder's
`wqc-core` runs `WQC_PCS_MEMORY_POLICY=refuse` and the bundle exceeds the budget. A node
also refuses when its core answers `/leaf_pcs` with 400, 413 or 422, since the same
request would fail again (other statuses, 408 and 429 among them, are retried); core
reads a proof of up to 48 MiB there, enough for a 32 MiB result in base64.

The orchestrator verifies the bundle against the stored leaf STARK before storing it or
paying. A verification failure is treated exactly like a refusal, so an invalid bundle
earns nothing and triggers failover.

A bundle or refusal for a task that has completed or failed is acknowledged and dropped:
nothing composes it and the escrow is settled, so it is neither stored nor paid, and the
node has nothing to send again.

## 9. PCS open call

When every majority candidate has refused or been exhausted, and open call is enabled,
the orchestrator uploads the winner's leaf STARK to CAS (key = SHA-256 hex), records the
open-call phase, and fans out:

```json
{
  "open_call": {
    "parent_task_id": "parent",
    "sub_task_id": "parent_01-sub",
    "slice_id": "01",
    "leaf_proof_hash": "<sha256 hex>",
    "leaf_proof_bytes": 5242880,
    "cas_presigned_url": "https://…/presigned-get",
    "r_pcs_planck": "2400000000000000",
    "deadline_unix": 1717777800,
    "issued_at_unix": 1717776000,
    "refused_builders": []
  },
  "signature": "<base64 ed25519>"
}
```

Only nodes whose core reports `pcs_memory_policy: "spill"` should bid; refuse-policy
nodes stay silent. A node learns this from `wqc-core` `GET /sysinfo`.

```json
{
  "bid": {
    "sub_task_id": "parent_01-sub",
    "node_id": "12D3KooW...",
    "leaf_proof_hash": "<sha256 hex>",
    "pcs_memory_policy": "spill",
    "issued_at_unix": 1717776100
  },
  "signature": "<base64 ed25519>"
}
```

The orchestrator rejects any bid that does not declare `spill`, nominates first-wins,
and re-publishes the open call with an updated `refused_builders` list on refusal or
timeout. A refusal counts only from the nominated builder; one from any other peer is
ignored. When the open-call window expires the slice falls back to `wqc-composer`
building the missing leaf PCS during compose.

While the open-call phase is active and no bundle is stored, compose is **not**
satisfied, even when majority builders are marked exhausted.
