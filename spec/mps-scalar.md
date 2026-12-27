# MPS scalar execution

- **Status:** Working spec — scalar slice contract
- **Tier:** B (implementation snapshot)
- **Verified:** 2026-12-07
- **Verified against:** `wqc-orchestrator@a8d1832` on `main` (§1, no trap sub-tasks). Prior snapshot: `wqc-orchestrator@5cd1f93` `wqc-node@a4f9240` on `main` (a node's bid carries its core's χ limit, and selection skips a node below the χ a slice needs). Prior snapshot: `wqc-orchestrator@e016b2a` `wqc-core@06dc4ca` on `main` (§2 a dispatch's χ is the bond its circuit needs; §4, §5.3 and §8 no result sweep truncates). Prior snapshot: `wqc-node@ead288b` on `main` (`max_mps_qubits` from 80% of the budget) and `wqc-orchestrator@a0d2f8c` on `main` (scalar width at node selection). Prior snapshot: `wqc-orchestrator@c306dfe` on `main` (idle-wire scalar slicing). Prior snapshot: `wqc-orchestrator@206493a` `wqc-node@e81930c` `wqc-core@43c69c0` on `feature/contraction-tree` (tree handoff). MPS path prior snapshot: `wqc-orchestrator@220d17f` `wqc-core@7c721e2` `wqc-node@096dcf4` `wqc-stark-engine@12bfb3c`
- **Audience:** Implementers of the scheduler, node and core; reviewers of quorum and proof claims
- **Related:** [`circuit-payload.md`](circuit-payload.md) (output modes, determinism), [`contraction-tree.md`](contraction-tree.md) (scalar with an exact tree), [`p2p-protocols.md`](p2p-protocols.md) (wire layouts), [`economics.md`](economics.md) (fees and escrow), [`zk-STARK.md`](zk-STARK.md) (proof format), `wqc-core/doc/tn-engine.md` (module layout, WebGPU, env vars)

## Scope

This document is the contract for **how a `statevector_scalar` slice is executed as a
matrix-product-state (MPS) contraction**, and what each party may rely on:

- which slices the orchestrator accepts, branches, splits in time, or rejects (§3–§5),
  including quote ceilings and `Start` abort on a saturated estimate;
- what a node must return so that quorum can compare results (§6);
- what the proof does and does not certify (§7).

It does **not** describe the module layout, environment variables, or the WebGPU backend of
`wqc-core`; those are implementation notes in `wqc-core/doc/tn-engine.md`. Fee formulas
live in [`economics.md`](economics.md); the signed dispatch bytes live in
[`p2p-protocols.md`](p2p-protocols.md).

## 1. Execution paths by output mode

| Output mode | Path | Width limit |
|-------------|------|-------------|
| `statevector_scalar` whose exact tree fits (empty `output_mode` is normalized to this mode) | Exact contraction, `⟨0…0\|ψ⟩` ([`contraction-tree.md`](contraction-tree.md)) | Core: 26 open legs and a live peak of at most 1 GiB. Node acceptance stays `max_mps_qubits`. One full-register slice |
| `statevector_scalar` with no tree | MPS contraction, `⟨0…0\|ψ⟩` | memory budget `N · χ² · 32` bytes (§2) |
| `expectation`, `sample_counts` | MPS sweep, then projection to a dense statevector | host `contract_to_statevector` requires `N ≤ 20`; the Born STARK path stops at 16 qubits |

Submit normalizes an empty `output_mode` to `statevector_scalar` before the task
is stored. Quote already treats that empty mode as `statevector_scalar`, so a
circuit there can carry a tree. No dispatch carries an empty mode. The sections
below are the no-tree scalar. Expectation and sample slicing keep the dense
compact width, and fix only wires no gate touches, as the scalar does (§4).

## 2. Memory and bond dimension

- **Workspace.** An MPS of `N` sites at bond dimension `χ` takes about `N · χ² · 32` bytes
  (vs `2^N · 16` dense). At the default `χ = 128`, 1 GiB holds about 2048 sites.
- **χ of a dispatch.** `mps_max_bond_dim` is the bond the circuit needs, and the core
  runs at exactly that χ. The orchestrator sends `min(cut width, 2^⌊n/2⌋)` for the `n`
  sites of the slice (§3), at most the protocol maximum of **512**. `0` means the default
  (128). χ does not depend on the bid pool.
- **Node limit.** `WQC_MPS_MAX_BOND_DIM` is a node's own limit, 512 when unset. The core
  never lowers a dispatched χ to it: a χ above the limit, or above 512, is refused before
  any work. The orchestrator treats that, like any reported failure, as a compute failure
  with no slash, and sends the slice to another node. A bid carries the limit as
  `max_bond_dim`, signed with capability bit 10 ([`p2p-protocols.md`](p2p-protocols.md)
  §3.2), and selection keeps only nodes whose limit runs the slice's χ. A bid without a
  signed limit counts as 128. Too few such nodes fail the task before dispatch, with a
  refund.
- **Workspace above χ 128.** The workspace grows as `χ²`, so a slice above χ 128 goes only
  to nodes whose `max_mps_qubits` (§2, measured at χ 128) is at least `N · χ² / 128²`.
- **Two-site matrix.** A 2-qubit gate contracts two sites into a `2χ × 2χ` matrix; at
  `χ = 128` the side is 256. This bound is why the time-split budget in §5 is chosen as
  `16 × 16`.
- **Bid field.** A node advertises `max_mps_qubits`, the compact width that fits a `χ = 128`
  MPS in 80% of its memory budget, the share `sv_max_rows` also uses; the rest is for the
  process and working buffers. At 512 KiB per site, 1 GiB gives 1638 and 2.25 GiB gives 3686.
  The 2048-qubit stand-in at quote time is not a node's width. The field travels as an unsigned JSON field next to the signed bid
  ([`p2p-protocols.md`](p2p-protocols.md)). A bid without it falls back to
  `max_qubit_capability`.
- **`max_qubit_capability` keeps its dense meaning.** It is used to stop expectation and
  sample slicing and to pick idle capable nodes. It does not set χ. Do not read the MPS
  width into it.
- **Selection.** Only nodes whose `max_mps_qubits` (or fallback) holds a scalar sub-task
  receive it. When fewer bidders than its group needs do, the task fails before dispatch
  and is refunded.
- A node that overstates `max_mps_qubits` is still bounded by the core's own memory check.

## 3. Site order and cut width

A scalar MPS is a chain, and the order of qubits along that chain decides its bond
dimensions.

- **Parent order.** The orchestrator computes `ComputeMpsSiteOrder` once for the parent
  circuit. Its width is measured on that order.
- **Compact order.** After qubits are fixed by slicing, the survivors keep the parent order
  and are renumbered (the same renumbering as the pruned circuit). The orchestrator sends
  that order as `mps_site_order`; the node does **not** recompute one. An empty order means
  identity.
- **Cut width.** For one cut in the order, let `w` be the number of two-qubit gates that
  cross it and `m` the number of sites on its smaller side. The cut's width is
  `2^min(w, m)`. A one-site side stays at width 2 however many gates touch that qubit. The
  circuit's width is the maximum over cuts.
- **Non-adjacent gates.** A two-qubit gate on sites that are not neighbours is applied by
  sliding one site next to the other with swaps, applying the gate, and undoing the swaps.
  The site order is restored afterwards. A `CCNOT` is decomposed into such gates.

## 4. Scheduling a scalar parent

A non-empty scalar whose greedy exact tree fits is one slice and is not branched,
including when the estimate below would reject it
([`contraction-tree.md`](contraction-tree.md)). This section is the schedule when
that plan returns no tree, and when the circuit is empty.

A scalar slice is dispatched as one slice when both hold:

1. its compact width does not exceed the pool's allowed MPS width (derived from the bids'
   `max_mps_qubits`, §2); and
2. its cut width is at most the default `χ = 128`, or a time split fits (§5).

A single-sweep slice is then sent at the χ it needs (§2), which the cut width bounds. The
cut width is an upper bound and can be far above the true bond: a 20-qubit GHZ star has bond
2 and cut width 1024. A sweep whose true bond still exceeds the dispatched χ fails rather
than truncates (§5.3).

Otherwise the orchestrator may fix only wires that no gate touches, each with its `0`
branch (`e_<k> = 0`, one child slice). Such a wire stays `|0⟩`, so that one leaf is the
whole amplitude `⟨0…0|ψ⟩`; its `1` branch would be zero. A wire a gate touches is never
fixed. Pruning drops the gates on a fixed wire, and core does not use the fixed value
(it only binds it into the public inputs), so fixing a touched wire, or sending its `1`
branch, returns a wrong amplitude.

- **Memory.** While the compact width exceeds the pool width, the lowest idle wire is
  fixed. When no idle wire is left, the task fails (`no branchable qubit`).
- **Bond.** When the cut width exceeds `χ` and no qubit is fixed yet, the orchestrator
  tries a time split (§5). If a plan exists, the parent is one slice. Otherwise the task
  fails: fixing an idle wire does not narrow a cut.

Every scalar task on this path is therefore one leaf, or it is rejected. (A scalar whose network tree fits only with edges sliced is not on this path: it is `2^k` tree slices, [`contraction-tree.md`](contraction-tree.md) §3.3.) Quote and submit apply the
same rules, so the scheduler fails only when the pool is narrower than the quote's
stand-in width:

| Case | Estimated slices |
|------|------------------|
| Wires a gate touches > pool width | rejected (`2^30`) |
| Cut width ≤ χ | 1 |
| Cut width > χ, register ≤ pool width, and a time split fits (§5) | 1 |
| Cut width > χ otherwise | rejected (`2^30`) |

The estimate is also **rejected** (quote and submit) over these caps:

| Cap | Value |
|---------|-------|
| Gates | 100000 |
| Qubits | 4096 |

**Quote.** `POST /api/v1/economy/quote` accepts optional `circuit` and `output_mode`
(same shapes as submit). Empty `output_mode` is `statevector_scalar`. With no circuit,
the stand-in width for a scalar is 2048 qubits (one `χ = 128` MPS in 1 GiB). With a
circuit whose exact tree fits, the estimate is one slice
([`contraction-tree.md`](contraction-tree.md)). Otherwise the estimate follows the
table above. A rejected estimate returns HTTP
400 ([`economics.md`](economics.md) §3.1).

**Submit / Start.** Submit rejects a saturated scalar before locking quorum. If the
scheduler still sees a saturated estimate at `Start`, it returns false and the submit
path calls `abortTask` (failed task meta + escrow finalize) so the client is not left
hanging.

## 5. Time split

A circuit whose cut width exceeds `χ` can still be exact if its depth is cut in half.
A nearest-neighbour brickwork of depth 16 has width 256 at its middle cut, but each half
(depth 8) has width 16.

### 5.1 Computation

Let `U = U₂ · U₁` with the gate list split at index `s` (`U₁` = gates `[0, s)`, `U₂` = gates
`[s, n)`).

- **Ket** `|ψ⟩ = U₁ |0…0⟩` is built by a normal MPS sweep.
- **Bra** `|φ⟩ = U₂† |0…0⟩` is built by sweeping the adjoints of `U₂` in reverse order.
  `S† = S·Z` and `T† = T³·Z` are written as existing gates.
- **Amplitude** `⟨0…0|U|0…0⟩ = ⟨φ|ψ⟩`, computed as an overlap contracted along the site
  order. The environment is the product of the two boundary bonds, at most `16 × 16 = 256`.

No tensor travels between nodes. Both MPS live in one core process.

### 5.2 Budget

| Constant | Value | Meaning |
|----------|-------|---------|
| `ScalarTimeSplitBond` | 16 | Largest final bond on either side |
| `ScalarTimeSplitSwapMargin` | 8 | Final-width cap when a half has a non-adjacent two-qubit gate or any `CCNOT` (swap slides can briefly need about twice the final cut) |
| Overlap environment | 256 | `ket_right × bra_right` per site |
| Run χ | the larger half width, raised to 16 when a half needs the margin | sent as `mps_max_bond_dim` |

A split is planned (`TimeSplitPlan`) only when:

- both halves' cut widths are at most the limit above;
- the slice has no fixed qubits (the split index is into the **unpruned** gate list, so a
  slice that already fixed a qubit gets no split, and fails if its cut width is over χ); and
- the circuit has at least two gates.

**Planner (`TimeSplitPlan`).** Left cutwidth is non-decreasing and right cutwidth is
non-increasing in the split index. The planner:

1. sets the active limit to 16, or to 8 if any gate in the **whole** circuit needs swap
   margin (a margin gate lands in exactly one half of every split);
2. binary-searches the smallest index whose right half is ≤ limit and the largest whose
   left half is ≤ limit (`O(n log n)` graph work — not an `O(n²)` scan of all indices);
3. if that window is empty, returns no plan; otherwise picks the index in the window
   nearest the midpoint (`n / 2`), clamped into the window;
4. evaluates run χ at that index (`timeSplitAt`).

It does **not** minimise χ inside the window. A depth-200 nearest-neighbour brickwork
(~4900 gates) that cannot fit must refuse well under a second on ordinary hardware.

### 5.3 Rejection, not truncation

The core **never truncates** a sweep whose state is a result: a single sweep or a split of
any output mode. If a sweep needs a bond above `χ` (a singular value above `1e-12` would be
dropped), or the overlap environment would exceed 256, it returns an error
(`mps bond exceeded chi`, or an environment error) with HTTP 500. Every node fails the same
way, so the task fails and is refunded; no node returns a truncated amplitude, expectation
or histogram.

The one sweep that may truncate is the trace sweep of an exact or network tree
([`contraction-tree.md`](contraction-tree.md)). It feeds the STARK trace, not the
amplitude, and is capped at a bond of 16.

### 5.4 Wire

`mps_time_split` is a `uint32` gate index appended to the dispatch signature **only when it
is non-zero** ([`p2p-protocols.md`](p2p-protocols.md)). An older node therefore verifies
ordinary dispatches, and rejects only time-split tasks. Ship order: stark-engine, then core
and node, then the orchestrator.

The node forwards the value to the core's `/compute` as `mps_time_split` (absent when 0).
The core accepts it only for `statevector_scalar`, with no `slice_assignments`, and
`0 < split ≤ gates`.

### 5.5 Cost

Fees follow [`economics.md`](economics.md): the scalar `VRAM_MiB` uses the **boundary** MPS
bond (the larger half), and the gate count is that of the whole circuit. A tree-carrying
scalar uses the tree peak instead ([`contraction-tree.md`](contraction-tree.md) §6).
Coefficients are unchanged.

## 6. Determinism and quorum

All nodes on a slice must return the same scalar after quantisation.

- **Snap.** The core snaps `real` and `imag` to a 1e-6 grid before hashing
  ([`circuit-payload.md`](circuit-payload.md) §4). Quorum compares the snapped values and
  `output_result_hash`, the SHA3-256 of the canonical amplitude JSON.
- **Same inputs.** Same `mps_site_order`, same dispatched χ, same `mps_time_split`, and the
  same adjoint construction. The orchestrator is the only party that chooses them.
- **Failure is an answer.** A task the plan should not have produced (bond or environment
  overflow) fails identically on every honest node: same HTTP 500 and message. Triage it as
  a **planning bug**, not an infrastructure fault.
- **Floating point.** Tensors are IEEE-754 `f64`. On the CPU backend they are computed to
  the same bits on every platform ([`circuit-payload.md`](circuit-payload.md) §4), so the
  snap does not have to absorb platform differences.

## 7. What the proof certifies

A time-split scalar returns a normal leaf STARK plus an **overlap tail**.

### 7.1 Unitary AIR

The 11-column execution trace is unchanged ([`zk-STARK.md`](zk-STARK.md)). For a split task
the trace covers the ket sweep and, when its gates have Gate-level adjoints, the bra sweep.
The core reports which in `work_report.proof_scope`:

| Value | Meaning |
|-------|---------|
| `mps_time_split_halves` | Both sweeps are in the trace |
| `mps_time_split_first_half` | Only the ket sweep is traced |

This field is a hint from the node, part of its `work_report`, which the orchestrator does
not use for anything ([`economics.md`](economics.md) §2). Whether a task was split is what
the orchestrator dispatched (`MpsTimeSplit ≠ 0`), never the node's value.

As for any scalar, the trace's STARK shadows 2 amplitudes. It does not bind the whole MPS.

### 7.2 Overlap tail

The proof transcript ends with:

```
_M31_OVERLAP_V1_  u32_le(payload_len)  OverlapSegment
```

`OverlapSegment` carries the qubit count (1…2048), the claimed amplitude, its digest, and
the ket and bra site tensors (`[left × 2 × right]`, `f64` complex pairs, bond ≤ 16).

The verifier:

1. rejects malformed counts and shapes before allocating (site counts must equal
   `qubit_count`; each tensor's value count must equal `left × 2 × right` and fit in the
   remaining bytes);
2. checks that the digest equals the digest of the claimed amplitude and, through the proof
   context, equals `output_result_hash`;
3. contracts the claimed sites in host `f64` (no fixed-point snap) and requires the result
   to match the claimed amplitude within `5e-6` (the published amplitude is on a 1e-6 grid);
4. requires open bonds to start and end at 1, and the environment to stay within 256.

The orchestrator requires the overlap tail whenever `MpsTimeSplit ≠ 0`, and runs the
verification inside `VerifyProof` (FFI).

### 7.3 What is **not** certified

The overlap tail checks that the **claimed MPS tensors are consistent with the claimed
amplitude**. It does **not** bind those tensors to the circuit, and the unitary AIR does
not bind the amplitude to the trace's end state. A dishonest prover can choose tensors that
contract to any amplitude of modulus at most 1.

Therefore, for a time-split scalar, **the amplitude is protected by quorum agreement, not
by the proof alone**. Do not describe it as a verified general-circuit result. Binding the
circuit to the full MPS is an open gap.

### 7.4 Size and verification cost

Each site adds up to `2 × (16 · 2 · 16) × 16 = 16 KiB` (ket and bra) to the proof. Measured
tails: 0.54 MB at 50 qubits and 4.84 MB at 400 qubits (depth-16 brickwork, `χ = 16`). The
orchestrator's verifier accepts proofs up to 32 MiB.

## 8. Failure modes

| Symptom | Cause | Class |
|---------|-------|-------|
| `mps bond exceeded chi` (HTTP 500, all nodes) | The sweep needs a bond above the dispatched χ: its cut width is above 512, or the cut width did not bound it | Compute failure, no slash; the task fails and is refunded. A planning bug if the cut width was at most χ |
| `mps_max_bond_dim … is above this node's limit` (HTTP 400, one node) | The node's `WQC_MPS_MAX_BOND_DIM` is below the dispatched χ, and its bid did not say so (no bit 10) | Compute failure, no slash; the slice goes to another node |
| Task failed: `too few bids hold the scalar width: … run χ …` or `… hold … qubits` | Fewer nodes than the group needs run the slice's χ (signed `max_bond_dim`, else 128) or hold its workspace | Refunded before dispatch; no node is slashed |
| Overlap environment above 256 | Boundary bonds above 16 on both sides | Planning bug |
| `overlap segment failed AIR verification before prove` | The claimed amplitude does not match the claimed tensors | Core bug |
| Orchestrator: `overlap tail required for mps_time_split subtask` | The node omitted the tail | Misbehaving or old node |
| Older node rejects dispatch signature | `mps_time_split` set, or a contraction tree is attached, and the node does not know that suffix | Rollout order |
| Quote / submit: work-ceiling rejection | Estimate rejected (`2^30`), or over the gate / qubit caps (§4) | Client or circuit too large |
| Task failed: `scalar slice estimate exceeded the work ceiling` | `Start` refused a saturated estimate | Same as above; escrow finalized |
| Task failed: `no branchable qubit for scalar slice …`, or `the bond is over χ with no time split` | The pool is narrower than the quote's stand-in width, and no idle wire is left to fix, or the cut needs a split the slice cannot take (§4) | Pool too narrow for the circuit; escrow finalized |

## 9. Open gaps

A scalar whose greedy tree fits is specified in [`contraction-tree.md`](contraction-tree.md).
This document is the scalar that has no tree. The following remain out of scope:

- **Circuit-to-MPS binding.** See §7.3. Amplitude for a time-split scalar stays quorum-backed.
- **Leaf-compose proofs.** A Born or trajectory leaf-composition proof is verified on its
  own path and does not reach the overlap check. The orchestrator's tail requirement only
  tests that the marker is present.
- **Proof size.** At 2048 sites with every bond at 16, the tail is just over the 32 MiB
  verifier limit.
- **Non-scalar modes.** Expectation and sample counts still go through a dense statevector
  (≤ 20 qubits); Born on MPS is not implemented.
- **Planner scope.** No search over contraction orders, and WebGPU is not the default.
