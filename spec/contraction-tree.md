# Exact contraction tree

- **Status:** Working spec — scalar tree contract (state tree and network tree)
- **Tier:** B (implementation snapshot)
- **Verified:** 2026-12-27
- **Verified against:** `wqc-orchestrator@43bb462` `wqc-core@bfc3880` `wqc-node@f910be2` `wqc-stark-engine@db2f909` on `main` (§7, the manifest's `cproof` fields and the proved top-level `complex_result`). Prior snapshot: `wqc-orchestrator@ea76ac8` on `main` (§1, §2, §3.3, §5, §6, §7 and §8: a network tree that does not fit is sliced, its `2^k` slices dispatched with bit 17, voted on the slice grid, summed into the manifest, and only the all-zero slice proved). Prior snapshot: `wqc-core@dee697b` `wqc-node@7f325bc` on `main` (§2, §4, §5 and §7, a network tree's `sliced` edges: core contracts one slice, snaps it to the slice grid and proves only the all-zero slice; bit 17). Prior snapshot: `wqc-orchestrator@661f1fe` on `main` (§3.2, bisections reconfigured until one fits). Prior snapshot: `wqc-orchestrator@719f72e` on `main` (§3.2, unlimited sweeps reconfigured; §1 examples unchanged). Prior snapshot: `wqc-orchestrator@384e3c6` on `main` (§1 examples and §3.2, subtree reconfiguration and unlimited bisections). Prior snapshot: `wqc-orchestrator@a8d1832` on `main` (§1, no trap sub-tasks). Prior snapshot: `wqc-orchestrator@e016b2a` `wqc-core@06dc4ca` on `main` (the χ sent with a tree, and the MPS path fails rather than truncates). Prior snapshots: `wqc-orchestrator@a0d2f8c` on `main` (scalar width at node selection); `wqc-orchestrator@c306dfe` on `main` (no-tree scalar estimate is 1 or rejected); `wqc-core@4bf4f0d` on `feature/tn-absorb` (in-place absorb); `wqc-core@7c98af3` on `feature/tree-trace-bond` (trace sweep bond cap); `wqc-orchestrator@6d6dc15` `wqc-core@1fd4b1b` on `feature/bisection-order` (bisection candidate); `wqc-orchestrator@e7685ef` `wqc-node@881f684` `wqc-core@e3c02ab` on `feature/gate-split` (gate halves, sweeps, bit 3); `wqc-orchestrator@6662024` `wqc-node@e7bd9f6` `wqc-core@dd61e55` on `feature/network-contraction`; `wqc-orchestrator@206493a` `wqc-node@e81930c` `wqc-core@43c69c0` on `feature/contraction-tree`
- **Audience:** Implementers of the scheduler, node, and core; reviewers of quorum, fees, and proof claims
- **Related:** [`mps-scalar.md`](mps-scalar.md) (the path with no tree), [`economics.md`](economics.md) (fees), [`p2p-protocols.md`](p2p-protocols.md) (signed bytes), [`zk-STARK.md`](zk-STARK.md) (what the proof binds), [`architecture-current.md`](architecture-current.md) (who dispatches)

## Scope

This document is the contract for a `statevector_scalar` task whose orchestrator
attaches an **exact contraction tree**. There are two kinds:

- a **state tree** contracts gates into state tensors in circuit order (§3.1);
- a **network tree** (`"kind":"network"`) closes every wire with `⟨0|` and
  contracts the whole circuit as one tensor network, in any order (§3.2). It
  may take a `CNOT` or `CZ` as two halves joined by a bond (§3.2), which only
  nodes with the `NETWORK_GATE_SPLIT` capability run (§5).

It covers:

- when a tree is attached, which kind, and when the task stays on the MPS path (§1);
- the JSON the signature carries (§2);
- the plans that produce it, and how a network that does not fit is sliced (§3);
- what core executes, and what it rejects (§4);
- the signed suffix (§5);
- the quote and the gas inputs (§6);
- what the proof does not certify (§7).

A dispatch with no tree is [`mps-scalar.md`](mps-scalar.md). Expectation and
`sample_counts` never carry a tree. The node does not build a plan. The
network order comes from a bounded, seeded search: greedy passes, sweeps, and
bisections, then subtree reconfiguration (§3.2). There is no cotengra
dependency. WebGPU stays off by default. `max_qubit_capability` is
unchanged.

## 1. When a tree is attached

The orchestrator plans both kinds at quote, at submit, and at `Start`, with the
same rules each time (§3). When both fit, it attaches the one with the smaller
`peak_bytes`; on a tie it keeps the state tree. When no network tree fits, it
slices the network (§3.3) and attaches the sliced tree when the state tree does
not fit either. The scheduler keeps the `Start` tree and does not plan again
while it dispatches. The node does not plan.

Quote treats an empty `output_mode` as `statevector_scalar`, and submit stores
it as `statevector_scalar` before the task is saved, so no dispatch carries an
empty `output_mode`.

| Circuit | Result |
|---------|--------|
| Quote with no circuit | No tree. Submit rejects an empty circuit. The 2048-qubit MPS stand-in in [`mps-scalar.md`](mps-scalar.md) §4 |
| Non-empty, plan fits | One slice. `estimated_slices = 1`. Not saturated |
| Non-empty, network fits only sliced, state tree does not fit | `2^k` slices of `k` sliced edges (§3.3). `estimated_slices = 2^k`. Not saturated |
| Non-empty, plan returns no tree | No tree. One MPS slice, idle wires fixed, or a time split; otherwise rejected ([`mps-scalar.md`](mps-scalar.md) §4) |
| `expectation`, `sample_counts` | No tree, in either case |

A fitting tree is one slice even when the MPS estimate would reject the circuit. The gate cap (100000) and the qubit cap (4096) still return no
tree, and the estimate then saturates as in [`mps-scalar.md`](mps-scalar.md) §4.
Submit rejects that saturation before locking quorum. `Start` still returns
false on it, and submit then calls `abortTask`.

Both planners refuse a tree above 1 GiB, and core checks the declared and
measured peak against that figure (§4). The quote uses that peak only as
`VRAM_MiB`. A node accepts the task when `qubit_count` is within its
`max_mps_qubits` and does not read `peak_bytes`. A 25-qubit star gets a network
tree of 3488 bytes (its state tree would be 805306400 bytes) and is inside that
width for a node whose `max_mps_qubits` is 128. A 4096-qubit register of one
`H` per wire keeps its state tree of 131072 bytes (the network tree is 131168)
and is refused by a node whose `max_mps_qubits` is 2048. The orchestrator does not
send it to such a node: it selects only nodes whose width holds the task. When fewer
bidders than the group needs do, the task fails before dispatch (metric reason
`no_scalar_width`), is refunded, and no node is slashed.

The dispatched slice has empty `slice_assignments` (a slice of a sliced tree has
its `n_<edge>` assignments, §2), `qubit_count` equal to
`original_qubit_count`, `mps_time_split` zero, and `mps_site_order` empty.
`mps_max_bond_dim` is the value the MPS path would send: the boundary bond when
that path would time-split, and the χ the circuit needs otherwise
([`mps-scalar.md`](mps-scalar.md) §2). The STARK
trace is still an MPS sweep (§7). A slice with fixed wires (`e_` assignments)
does not receive a tree. Recovery of a failed tree slice resends that saved sub-task,
including the same tree. It does not move the slice onto the MPS path.

`PruneCircuitBySlice` on empty assignments is the identity, so `circuit_id` is
the SHA3-256 of the parent circuit JSON. The same holds for every slice of a
sliced tree: its `n_<edge>` assignments fix network edges, not wires. A branched slice still hashes the
pruned compact circuit.

Examples, nearest neighbour unless noted. Peaks are `peak_bytes`, with the
network tree reconfigured (§3.2).

| Circuit | State tree | Network tree | Attached | Quote |
|---------|-----------:|-------------:|----------|-------|
| 16q depth-8 RY+CNOT brickwork | 1310784 | 22528 | network | 1 slice, `VRAM_MiB` 1 |
| 20q all-to-all CNOT clique | 25165856 | 1179648 | network | 1 slice. Without the tree it is rejected (cut width over χ, every wire touched) |
| 50q depth-8 RY+CNOT brickwork | does not fit | 95488 | network | 1 slice |
| 50q depth-16 RY+CNOT brickwork | does not fit | 281600, split | network | 1 slice. Without the tree it would time-split at boundary bond 16 |
| 50q, one `H` on each wire | 1600 | 1696 | state | 1 slice |
| 1D 30q depth-32 RY+RZ+CNOT brickwork | does not fit | 4476608, split | network | 1 slice. Without the tree it is rejected |
| 1D 100q depth-32 RY+RZ+CNOT brickwork | does not fit | 4754368, split | network | 1 slice |
| 2D 8×8 depth-12 RY+RZ+CNOT grid | does not fit | 940572672, 2 edges sliced | network | 4 slices (§3.3) |
| 2D 6×6 depth-20 RY+RZ+CNOT grid | does not fit | does not fit within 8 sliced edges | none | rejected (`2^30`) |

Wherever a time split fits (boundary bond at most χ=128), a network tree has
fitted in every circuit measured so far. For circuits no tree can hold, the
time split is the only MPS path, and a circuit with neither is rejected.

## 2. IR

The signed JSON is `encoding/json` of this object. Keys are in this order.
Unset fields are omitted. Alphabetized keys do not verify.

```json
{"nodes":[{"op":"contract","left":{"ket0":0},"right":{"gate":0}}],"peak_bytes":32}
```

That object is the state tree of `H` on wire 0. `peak_bytes` is 32. The network
tree of the same circuit is:

```json
{"kind":"network","nodes":[{"op":"contract","left":{"ket0":0},"right":{"gate":0}},{"op":"contract","left":{"bra0":0},"right":{"node":0}}],"peak_bytes":128}
```

| Object | Keys, in order | Meaning |
|--------|----------------|---------|
| tree | `kind`, `nodes`, `peak_bytes`, `sliced` | `kind` is `network` or absent (state tree). Contractions, then the declared live peak in bytes, then the network edges this sub-task fixes (network only, absent when none) |
| node | `op`, `left`, `right` | `op` is `contract` |
| operand | one of `ket0`, `gate`, `node`, `bra0`, `control`, `target` | Parent wire of a `\|0⟩` leaf, index in the parent circuit, earlier node, parent wire of a `⟨0\|` leaf (network only), or the parent-circuit index of a `CNOT` or `CZ` taken as its first-wire or second-wire half (network only) |

`gate`, `control`, and `target` count every gate, including `MEASURE`,
`RESET`, and `IF`, which are not themselves nodes. A circuit with no unitary is `{"nodes":[],"peak_bytes":0}`.
`site_order` is not a field. Wire numbers are the parent circuit's.

A state tensor is a dense array of open parent wires. Bit `i` of the index is
`wires[i]` after those wires are sorted ascending. One complex amplitude is 16
bytes, so a tensor of `L` legs is `16 << L` bytes. A `ket0` leaf has one leg
(32 bytes).

In a network tree a node may take any two live tensors, leaves or nodes, in any
order. Every leaf is used once and the root is a scalar with no legs. The
leg layout is in §3.2.

`sliced` lists network edges (numbered as in §3.2), strictly ascending, at most
8. Each sub-task of a sliced tree fixes edge `sliced[i]` to the value of its
`i`-th slice assignment, `{"edge_id":"n_<sliced[i]>","value":0|1}`, so a tree
of `k` sliced edges has `2^k` sub-tasks whose amplitudes sum to the whole one.
The nodes and `peak_bytes` are those of the sliced network: every leaf that
holds a sliced edge has that leg dropped. With one edge sliced, the network
tree of `CNOT(0,1)·H(0)` slicing edge 2 (the output of `H`) ends
`…,"peak_bytes":<peak>,"sliced":[2]}`.

The slice ID of a sub-task spells its values in `sliced` order, one `0` or
`1` per edge (`"10"` gives `sliced[0]` the value 1 and `sliced[1]` the value
0), so the all-zero slice is `"0…0"`.

## 3. Planners

Both planners skip the same gates and accept the same unitaries. A unitary is
`H`, `X`, `Y`, `Z`, `S`, `T`, `RX`, `RY`, `RZ`, `CNOT`, `CZ`, or `CCNOT`. Any
other type, a duplicate wire, an out-of-range wire, zero qubits, more than 4096
qubits, or more than 100000 gates yields no tree of either kind. Both refuse a
tensor of more than 26 legs and a declared peak above 1 GiB (`2^30` bytes).

### 3.1 State tree

Gates are considered in circuit order. `MEASURE`, `RESET`, and `IF` are skipped.
The scalar sweep ignores those gates, so a `RESET` on a scalar circuit does not
change the amplitude. The body of an `IF` is not pulled out.

A unitary is applied only when every wire it touches is already open on one
state tensor. Until then the planner multiplies the states that hold those
wires. Among those products it picks the fewest result legs, then the pair
whose tensors were produced by the younger gate (a leaf sorts after any gate),
then the smaller minimum wire, then the smaller maximum wire. When those four
match, it keeps the tensor that appears earlier in this gate's argument list.
That last tie is two equal-sized tensors inside one non-contiguous tensor, so
both pairs share that tensor's endpoints. The result has the same number of
legs either way, and the declared peak does not move.

The gate is the right operand. The left state is the one with the smaller
minimum wire. Two gates are not contracted with each other. A gate is applied
only when all of its wires are already open. Untouched wires stay implicit
`|0⟩` and contribute a factor of 1.

The declared peak, while an outer product is allocated, is the other live
tensors plus both inputs plus the result. A gate apply adds no second copy.
The plan returns no tree when a result would pass 26 legs, that sum would pass
1 GiB (`2^30` bytes), or the sum overflows. The leg rule would allow one tensor
of 26 legs, which is exactly 1 GiB. A join that produces 26 legs keeps both
inputs alive, so 25 legs plus 1 leg is about 1.5 GiB and the peak check returns
no tree. The largest tensor this planner emits has 25 legs.

### 3.2 Network tree

**Network.** Wire `w` starts at a `ket0(w)` leaf, `[1, 0]`, and ends at a
`bra0(w)` leaf, `[1, 0]`. A unitary on `k` wires is a leaf with `2k` legs:
its inputs in argument order, then its outputs in argument order. `MEASURE`,
`RESET`, and `IF` are skipped as in §3.1. Edges are numbered as follows: edge
`w` leaves `ket0(w)`; each unitary, in circuit order, numbers its outputs next,
in argument order; `bra0(w)` holds the last edge of wire `w`. A wire no gate
touches is `ket0(w)` against `bra0(w)`, a factor of 1. The tree names leaves
only. Core numbers the edges the same way.

**Gate halves.** A `CNOT` or `CZ` at circuit index `i` may instead enter as
two leaves, `control(i)` and `target(i)`, joined by a bond edge numbered
`E + i`, where `E` is the number of wire edges above (the qubit count plus
the outputs of every unitary). Each half has three legs: its wire's input,
its wire's output, then the bond. `control(i)` is the first argument's wire
and is 1 where input, output, and bond are equal, 0 elsewhere. `target(i)` is
the second argument's wire: the identity when the bond is 0, and `X` (`CNOT`)
or `Z` (`CZ`) when it is 1. Summed over the bond, the two halves are the gate.
A tree takes each gate either whole or as both halves. `CCNOT` and
one-wire gates have no halves. A cut through the wires then crosses one bond
per two-wire gate rather than two wire edges, which roughly halves the widest
tensor of a sweep (below).

**Layout.** Leg `p` of a tensor is bit `p` of its index. A gate leaf's entry is
`input | output << k`, where `input` and `output` are `k`-bit indices in
argument order. Before a contraction, each operand is reordered so the shared
edges come first, in the left operand's order, then its own free legs. The
result keeps the right operand's free legs, then the left's. Core may skip the
reorder when it absorbs a small operand into a large one in place
([`work-budget.md`](work-budget.md) §5); the result and the counted peak are
the same.

**Peak.** A leaf is built when a node takes it. A reordered operand is a copy
made while the original is still allocated. At each node, the planner counts
the live node results, both operands, and the larger of the result and each
operand that needs reordering. The declared peak is the largest such sum. A
result above 26 legs, or a sum above 1 GiB, ends that order.

**Plain greedy.** Leaves take ids in this order: `ket0` by wire, unitary gates
by circuit index, then `bra0` by wire. Node `i` takes id `leaves + i`. Among
pairs of live tensors that share an edge, the plan contracts the pair with the
smallest `2^|result| − 2^|left| − 2^|right|`, then the smaller ids. The smaller
id is the left operand. When no pair shares an edge, every live tensor is a
scalar, and the two smallest ids join until one is left.

**Search.** After the plain greedy, up to 256 seeded passes weigh the operands
differently, `8·2^|result| − w·(2^|left| + 2^|right|)` with `w` in 0–16, and
scale each pair's cost by a factor drawn from `[1, 1 + noise)`. The seed is the
SHA3-256 of every leaf's leg count and legs, so angles do not change the tree.
Among the orders that fit, the plan keeps the fewest flops
(`Σ 2^|legs of the union of both operands|`, shared edges counted once), then
the smaller peak, then the earlier pass. Every bound is a count, never the
clock: a pass stops once its flops pass the best so far; the search stops when
the best tree's flops fall below 10^4 per leaf searched so far; and the passes
together see at most 600000 leaves. Quote, submit, and `Start` therefore build
the same tree.

**Split candidates.** The search above runs on whole gates first. When it
finds no tree, or its best tree takes at least 10^4 flops per leaf, and the
circuit has a `CNOT` or `CZ`, the planner builds the leaves again with every
`CNOT` and `CZ` split and tries four more orders:

1. the forward sweep: every leaf joins one growing tensor, ordered by the
   highest wire it touches, then by leaf id (split leaves are listed as
   `ket0` by wire, then each gate in circuit order, with a split gate as
   `control` then `target`, then `bra0` by wire);
2. the reverse sweep: ordered by the lowest wire it touches, highest first,
   then by leaf id;
3. the search above, run on the split leaves;
4. the best of up to 12 recursive bisections of the split leaves (below).

A sweep joins its first two leaves, then each next leaf into the result, even
when they share no edge. Its widest tensor depends on the circuit's depth, not
its width: on a 1D brickwork of depth `d` it is about `d/2 + 2` legs with
split gates (`d + 3` without). Among all candidates that fit, whole and split,
the plan keeps the fewest flops, then the smaller peak, then the earlier of:
the whole-gate search, the forward sweep, the reverse sweep, the split search,
the bisection. The tree kept then goes through reconfiguration (below).
A cheap circuit therefore keeps its whole-gate tree and needs no new node
capability. When no candidate fits, there is no network tree, and the reason
reported is the whole-gate plain greedy's.

**Bisection.** First every tensor with one or two legs joins the tensor across
its first leg, in id order, until none is left; a wire with no other tensor
ends as a scalar. The rest is a graph: tensors are vertices, shared legs are
edges. A set of vertices splits in two with few edges between them, each side
holding at least `⌊(1/2 − ε)·n⌋` vertices; each side is contracted the same
way, the first side first, and the two results join. Scalars join last, the
smallest ids first. A split keeps the smallest cut of five starts, each
refined by Fiduccia–Mattheyses passes: four thresholds of the two lowest
nonconstant Laplacian modes (each mode, their sum, and their difference; on a
square grid the two nearly coincide, so one alone may cut diagonally), and a
breadth-first half. The modes come from inverse iteration on `L + 0.01·I`
with conjugate gradients, from a seeded random start. Passes cycle `ε` through
0.05, 0.15, 0.3 and draw each seed from the split leaves' SHA3-256, so the
tree is deterministic. They stop, like the search, at 10^4 flops per leaf
bisected, and see at most 30000 leaves in all. On a 2D grid a bisection cuts
between rows, where few bonds cross, and so avoids the partial row a sweep
carries; on a long 1D circuit the sweep stays better.

**Reconfiguration.** When the planner has gone past the whole-gate search, the
tree it kept is reconfigured, as cotengra's `subtree_reconfigure`. A node's
cost is `2^|legs of both operands|`, its flops. A pass visits the internal
nodes, the most costly first. At each node the frontier starts as its two
operands; its most costly internal tensor opens into its operands until the
frontier holds 8 inputs or only leaves. A DP over subsets finds the cheapest
order of the frontier with no tensor below the node past 26 legs, and that
order replaces the subtree when it costs less. Passes stop when one changes
nothing, or after 8. The tree is then replayed in post-order, left operand
first, under the width and peak caps, which also gives its declared peak. When
it passes a cap, the passes run again from the kept tree with a replay after
each change, and a change that passes a cap is undone; the subtree is then
solved once more with no tensor wider than its old order's widest. The
reconfigured tree replaces the kept one only when it fits and takes fewer
flops.

Then, unless the reconfigured tree takes fewer flops than `12 · leaves ·
10^4`, the planner builds 12 more bisections of the same leaves (split when
the circuit has a `CNOT` or `CZ`), with the imbalances and seeds above but
without the width and peak caps (up to 48 legs). A bisection stops once its
flops pass 8 times the reconfigured tree's, or `2^45` when no tree fits. The
three with the fewest flops are reconfigured, and so are the forward and the
reverse sweep built without the caps, with the same stop (a sweep that builds
the kept tree itself is skipped, since it was reconfigured already). Each is
replayed under the caps; one that fits with fewer flops than the tree so far
replaces it, the earlier on a tie, in that order. When none of these fits and
no tree fits yet, the other bisections are reconfigured and replayed the same
way, fewest flops first, up to the first that fits: the flops before
reconfiguration say little about the tree after it. A cap can stop a bisection
in its first levels, or a sweep halfway along a 2D grid, while the tree it
would build reconfigures into one that fits; a capped sweep can also fit and
lose to another candidate before it is reconfigured. All of this is bounded by counts, not
the clock, and the comparisons are of sums of powers of two with stable sorts,
so the same leaves always give the same tree. Neither the wire nor core
changes: a reconfigured tree is a network tree like any other.

The orchestrator keeps up to 64 results in memory (at most 2^18 tree nodes in
all) and drops the least recently used. The cache key hashes each leaf's kind
and index as well as its legs: two circuits whose skipped gates sit in
different places have the same legs, and so the same tree shape, but their
trees name different gate indices.

Measured on nearest-neighbour RY+RZ+CNOT circuits (the planning time is the
orchestrator's, on an Apple M-series laptop with one thread; the flops before
reconfiguration are the tree the candidates above give):

| Circuit | Plain greedy peak | Whole-gate search peak | Attached peak | log2 flops (before) | Planning |
|---------|------------------:|-----------------------:|--------------:|--------------------:|---------:|
| 1D 50q depth-8 RY+RZ+CNOT | 95488 | same tree | same, whole | 16.8 (same) | 1 ms |
| 1D 30q depth-24 RY+RZ+CNOT | does not fit | 326 MB | 357696, split | 22.5 (25.3) | 1.4 s |
| 2D 7×7 depth-8 RY+RZ+CNOT | does not fit | 306 MB | 1318912, split | 22.7 (23.9) | 0.64 s |
| 1D 30q depth-32 RY+RZ+CNOT | does not fit | does not fit | 4476608, split | 26.8 (29.7) | 2.7 s |
| 1D 100q depth-32 RY+RZ+CNOT | does not fit | does not fit | 4754368, split | 28.9 (31.5) | 3.7 s |
| 2D 6×6 depth-12 RY+RZ+CNOT | does not fit | does not fit | 50331648, split | 28.2 (29.8) | 1.7 s |
| 2D 8×8 depth-8 RY+RZ+CNOT | does not fit | does not fit | 5259776, split | 25.7 (27.2) | 1.4 s |
| 2D 8×8 depth-10 RY+RZ+CNOT | does not fit | does not fit | 33804352, split | 27.6 (31.4) | 3.1 s |
| 2D 8×8 depth-11 RY+RZ+CNOT | does not fit | does not fit | 134283264, split | 30.2 (31.4) | 2.8 s |
| 2D 10×10 depth-8 RY+RZ+CNOT | does not fit | does not fit | 269566784, split | 30.5 (35.1) | 2.3 s |
| 2D 10×10 depth-10 RY+RZ+CNOT | does not fit | does not fit | 537328960, split | 32.4 (none fits) | 4.1 s |
| 2D 9×9 depth-11 RY+RZ+CNOT | does not fit | does not fit | 805371904, split | 33.6 (none fits) | 4.2 s |
| 2D 7×7 depth-12 RY+RZ+CNOT | does not fit | does not fit | 671088640, split | 32.8 (35.1) | 3.6 s |
| 2D 8×8 depth-12 RY+RZ+CNOT | does not fit | does not fit | does not fit | — | 4.5 s |

The plan keeps the fewest flops, not the smallest peak: before
reconfiguration, on 8×8 depth 10 the forward sweep peaks at 67108992 bytes with 3.3·10^9 flops, the bisection at
169345024 with 2.8·10^9. After reconfiguration a sweep built without the caps
wins there. On 10×10 depth 10 both capped sweeps pass the peak cap
and no bisection reconfigures into a tree that fits; the forward sweep built
without the caps takes 2^36.4 flops and reconfigures to 2^32.4. On 9×9 depth
11 the three cheapest bisections (2^36.18 to 2^36.39) and both sweeps pass a cap
once reconfigured; the fourth reconfigures from 2^36.41 to 2^33.64 and fits.

On an Apple M-series laptop (release build), on the trees before
reconfiguration, core contracts the 1D depth-32 split sweep in
0.8 s at 30 qubits and 2.6 s at 100 qubits, and a 100-qubit depth-40 sweep
(134217856 bytes) in 49 s. It contracts the 8×8 depth-10 bisection in 0.97 s
(the forward sweep takes 4.8 s; the amplitudes agree to 3·10^-15), 8×8
depth 11 in 0.98 s, and 7×7 depth 12 in 12 s.

### 3.3 Sliced edges

When no network tree fits (§3.2), the planner slices one. Its starts are the
bisections and the two sweeps built without the caps in §3.2. Each is
reconfigured with up to 48 legs, and the three with the fewest flops are cut.
A cut drops one edge from every leaf that holds it (§2). The planner cuts one
edge at a time:

- The candidates are the legs of every internal tensor within 2 legs of the
  widest, never an edge of a `ket0` or `bra0` leaf.
- It takes the candidate that leaves the narrowest tree, then the one with the
  fewest flops, then the lowest edge.
- After each cut it replays the start's order on the cut leaves under the caps
  (26 legs, 1 GiB). When that fits, it reconfigures the tree, and keeps it
  once one slice ends in time on a reference node.
- Past 8 edges the start gives no tree.

Among the cut starts it keeps the fewest flops over all `2^k` slices, then the
earliest start. When none gives a tree, the circuit has no tree and stays on
the MPS path (§1). Every step is bounded by counts, so quote, submit and
`Start` slice the same edges.

One slice ends in time when its reference time is within half the sub-task's
announced deadline, and within half the node's default compute timeout of 300
s. The deadline is the one a `low` task of the same qubits and gates gets. The
reference time is:

$$t = 	ext{traffic} \cdot 3.5 \cdot 10^{-10}\ 	ext{s} + 	ext{flops} \cdot 8 \cdot 10^{-10}\ 	ext{s} + 5\ 	ext{s}$$

The rates are a testnet miner Pod's, measured on 9×9 depth 11 (7.1 GB of
traffic and 1.34·10^10 flops in 13 s) and on 10×10 depth 10 (56.9 GB and
5.56·10^9 flops in 24 s). They only decide how many edges to cut: nodes still
judge the announced per-slice work themselves ([`work-budget.md`](work-budget.md)).

Measured on nearest-neighbour RY+RZ+CNOT grids (the orchestrator's planning,
on an Apple M-series laptop with one thread; the budget is 150 s in every row):

| Circuit | Sliced edges | Peak per slice | log2 flops per slice | Reference time | Planning |
|---------|-------------:|---------------:|---------------------:|---------------:|---------:|
| 2D 7×7 depth-14 | 2 | 671088640 | 33.09 | 15.1 s | 8.8 s |
| 2D 8×8 depth-12 | 2 | 940572672 | 35.45 | 46.6 s | 9.2 s |
| 2D 8×8 depth-13 | 3 | 604504064 | 35.18 | 40.5 s | 13.0 s |
| 2D 10×10 depth-11 | 4 | 603979776 | 33.72 | 18.8 s | 10.7 s |
| 2D 6×6 depth-18 | 8 | 671121408 | 32.73 | 13.8 s | 9.5 s |
| 2D 6×6 depth-20 | does not fit within 8 | — | — | — | 2.3 s |

In these rows the caps, not the budget, decide `k`. Planning is single-threaded.
On the testnet orchestrator (two shared vCPUs) the 8×8 depth-13 plan took 44 s,
so quote and submit answer within 2 minutes rather than the server's usual
15 s. The result is cached as in §3.2.

`WQC_NETWORK_FORCE_SLICED_EDGES=k` (0, off, by default) is for testing. It
cuts exactly `k` edges of a network tree that fits, ignoring the budget, and
attaches that tree even where the state tree would do. Its slices must sum to
the unsliced amplitude. The cache key includes `k`.

## 4. Executor

Core contracts the tree once. For a state tree, the amplitude is `⟨0…0\|ψ⟩`: the
product of the `\|0…0⟩` entry of each live state tensor. For a network tree it
is the root scalar. Core then runs the ordinary MPS sweep so the prover still
has rows (§7).

Validation, before any tensor is allocated, checks the circuit, an identity
site order, and that a peak is declared and at most 1 GiB. It then walks the
tree without data. The walk checks leg count and measures the live peak. For a
state tree it checks that each gate is consumed in circuit order. For a network
tree it builds the network as in §3.2, checks that each leaf is used once and
the root has no legs, and measures the peak by the rule in §3.2. A half of a
gate that is not a `CNOT` or `CZ`, a gate taken both whole and as a half, a
half used twice, and a gate with only one half used are all rejected. The declared
peak must equal that measurement. The contraction checks it again. A declaration of 32 bytes on a walk that measures
1310784 bytes is HTTP 400, even though both values are within 1 GiB.
A tree-shape or budget failure, including this mismatch, is HTTP 400.
An MPS error on the sweep trace stays HTTP 500. The planner never emits a peak
above 1 GiB; core is the only party that checks a dispatched peak against it.
No party compares the peak with the node's memory budget: acceptance remains
`max_mps_qubits` (§1).

**Sliced edges.** For a network tree with `sliced` edges, core takes the
values from the slice assignments and, at each leaf that holds a sliced edge,
keeps only the entries where that leg has its value, then drops the leg. The
walk, the peak and the contraction are those of the sliced network, so the
declared peak must equal the peak measured with those legs dropped. Before any
tensor is allocated it rejects, as HTTP 400: assignments that do not match
`sliced` one for one (count, order, an `n_<edge>` id for each edge, a value of
0 or 1), assignments on a tree without `sliced`, `sliced` on a state tree, more
than 8 sliced edges, edges that do not strictly ascend, an edge of a `ket0` or
`bra0` leaf, and an edge the network does not have. A slice's amplitude is
snapped to its own grid, $g_k = 10^{-6} / 2^{k+2}$ for $k$ sliced edges (a
grid $2^{k+2}$ times finer than the usual $10^{-6}$), so that the sum of the
$2^k$ slices, snapped to $10^{-6}$, does not depend on how each slice's
rounding fell. A tree without `sliced` keeps the $10^{-6}$ snap.

Core also rejects, as HTTP 400, a tree on a non-scalar task, a tree with
`e_` assignments (only a sliced network tree takes assignments, as
`n_<edge>`), a tree with `mps_time_split` set, a tree whose `qubit_count`
differs from `original_qubit_count`, and a non-identity `mps_site_order`.
The exact tree's own site order must be empty. An explicit identity `0..n` is
normalized to empty before that check, so both forms are accepted.

## 5. Wire

On the signed dispatch ([`p2p-protocols.md`](p2p-protocols.md)), the tree is
appended only when present, after `mps_time_split`:

```
contraction_tree_len   uint32 BE
contraction_tree       []byte    (the JSON in §2)
```

A dispatch with no tree has neither field, so its bytes match the layout from
before this suffix. A tree task has `mps_time_split` zero, so that uint32 is
also absent and the suffix begins at `contraction_tree_len`. An older node,
which stops at `security_level` or at `mps_time_split`, rejects the signature
of a tree task and verifies every other dispatch.

A node that predates the network tree decodes it without `kind` and `bra0`,
re-encodes different bytes, and rejects the signature of every network tree
task. Network trees therefore ship after the node (no capability bit: there are
no external miners yet).

Gate halves do have a capability bit. Core lists `NETWORK_GATE_SPLIT` after
its gates in `GET /gates` (so that list mixes gate names with one capability
token, and a node's status `supported_gates` shows it too); a node that reads it sets
`supported_features` bit 3 (`1 << 3`). When the tree `Start` will attach (submit
plans the same one) takes any gate as halves, the orchestrator sets bit 3 in the task's `required_features`, so a
node whose core cannot run halves, or which does not know the `control` and
`target` keys, does not bid. Such a node would otherwise re-encode the tree
without those keys and reject its signature.

A task whose whole-gate tree also fits can still get a split tree (§3.2, for
example 1D 30q depth 24), and then needs bit 3. In a swarm where no bidder
has bit 3, such a task gets no bids, although a whole-gate tree would have
run. The orchestrator does not fall back to the whole-gate tree. Shipping
nodes before the orchestrator avoids this while every node is ours.

Sliced edges have a capability bit too. Core lists `NETWORK_EDGE_SLICE` in
`GET /gates`, just before `NETWORK_GATE_SPLIT`; a node that reads it sets
`supported_features` bit 17 (`1 << 17`). The node's tree keeps `sliced` after
`peak_bytes` and omits it when empty, so an unsliced tree's signed bytes are
unchanged. A core without the bit refuses a tree with assignments, and an
older node re-encodes a sliced tree without `sliced` and rejects its
signature, so a sliced tree must go only to nodes with bit 17. The
orchestrator asks for bit 17 in `required_features` of every task whose tree
slices edges, so only such nodes bid.

A network tree's task also announces the tree's `traffic` and `flops` as
`work` and asks for bit 4 (`1 << 4`), so only nodes that judge whether they can
finish it in time bid ([`work-budget.md`](work-budget.md)). `traffic` counts,
per join, both operands and the result, plus twice an operand that must be
reordered first.

The node checks that signature and copies `contraction_tree` onto
`POST /compute`. It does not build another tree. Omitting the field on
`/compute` keeps today's `contract_slice` path.

## 6. Quote and gas

`POST /api/v1/economy/quote` gains no fields. Coefficients stay
`α · VRAM_MiB + β · GateCount + γ · TraceRows` with `α = β = γ = 1`.

For a scalar whose tree fits unsliced, `estimated_slices` is 1 and `VRAM_MiB` is
`⌈peak_bytes / 2^20⌉`, which is 0 when the peak is 0. The time-split bond
override does not apply. Settlement of that sub-task uses the same peak, so
the escrow and the payment see one workspace.

A scalar with no tree keeps `⌈N · χ² · 32 / 2^20⌉` and, when a time split is
planned, the boundary bond from [`mps-scalar.md`](mps-scalar.md) §5.5.

For a sliced tree, `estimated_slices` is `2^k`, and `VRAM_MiB` and `per_slice`
are one slice's (every slice has the same tree). Only the all-zero slice is
proved (§7), so the others carry no PCS reward, and the escrow is the all-zero
slice in full plus 60% of `per_slice` for each other slice
([`economics.md`](economics.md) §3.1):

```text
escrow = per_slice × (1 + 0.6 × (2^k − 1)) × safety_factor
```

On testnet, a 6×6 depth-16 task forced to 2 sliced edges locked
`3.173 × 2.8 = 8.8844` WQC and spent all of it: the all-zero slice paid compute,
PCS and burn, and the other three paid compute and burn.

## 7. Proof

The leaf STARK is the unitary AIR of the MPS sweep ([`zk-STARK.md`](zk-STARK.md)).
`proof_scope` stays empty. There is no overlap tail and no new auxiliary
segment. Core runs that sweep at `χ = min(mps_max_bond_dim, 16)`, and it may
truncate. That truncation does not change the exact amplitude this path
returns, and it is not a reason to drop the tree. Where the circuit needs a bond the
MPS path cannot run, that path fails instead
([`mps-scalar.md`](mps-scalar.md) §5.3). That is why the tree is attached.

The cap exists because the sweep feeds only the trace. At `χ = 128` it cost
far more than the tree: on a 2D 8×8 depth-11 grid (1720 gates), the tree
contracted in 0.96 s and the sweep took 121 s; at `χ = 16` the whole compute
took 1.35 s. The trace keeps the same number of rows at any `χ`, so
`TraceRows` and gas do not change. Quorum compares amplitudes, not traces, so
nodes with and without the cap still agree.

**Sliced trees.** The sweep proves the whole circuit, whatever the slice, so
`2^k` slices would prove the same thing `2^k` times. Only the slice whose
sliced values are all 0 carries the leaf STARK. Every other slice returns its
amplitude with an empty proof (`stark_proof_b64` empty, `output_result_hash`
over the slice's amplitude), and its node keeps no leaf PCS for it.

The orchestrator verifies the STARK of the all-zero slice only. It refuses any
other slice that brings a proof, and stores no proof record for one. It asks
only the all-zero slice's winner for a leaf PCS, so the task's root proof has
one leaf. Votes on a slice are compared on its grid $g_k$ (§4), in quorum, in
recovery and for stragglers. When every slice is resolved, the finalizer sums
the slices' amplitudes in f64 in ascending slice ID and snaps the sum to
$10^{-6}$. The manifest carries that sum as its top-level `complex_result`,
beside `slices`, and `root_hash` covers it. On testnet, 6×6 depth 16 and 7×7
depth 12, forced to 2 sliced edges, gave the unsliced amplitudes exactly on the
$10^{-6}$ grid.

With contraction proofs on ([`zk-STARK.md`](zk-STARK.md) §6.8), a
`statevector_scalar` task whose tree is within the proof's line is proved after
its slices are locked. Its proof tree is this tree. The manifest's top-level
`complex_result` is then the proved slices' canonical values plus the unproved
slices' locked results, snapped once to $10^{-6}$, for an unsliced tree too.
`cproof` beside it gives:

* `bound`: `proofs`, `quorum` or `partial`;
* `tree_hash`: the proof tree's blake3, hex;
* `m`;
* `slices`, by slice ID:
  * `bound`;
  * for a proved slice, `x_re` and `x_im` as signed decimal strings, `e`, `proof_hashes` (SHA-256 hex of each job's proof, which the orchestrator stores under that name), and `agrees`.

`root_hash` covers both.

Without a contraction proof, the AIR does not bind the exact amplitude to the circuit. Quorum agreement on
the snapped amplitude is what clients can rely on. This is the same kind of
trust as a time-split amplitude, and it is not a proof of a general circuit.

## 8. Out of scope

- Refusing at quote a sliced task whose total work (`2^k` slices) is too large.
- Choosing the edges to slice by the peak they leave rather than the width,
  and making the planning faster than §3.3 measures.
- Splitting `CCNOT`, or any gate other than `CNOT` and `CZ`.
- Any cotengra-shaped planner (hypergraph partitioning, simulated annealing
  over trees).
- Born-rule or expectation values on this tree. Those modes stay dense, host
  ≤ 20 qubits and zk ≤ 16.
- Binding the tree to the circuit inside the AIR.
- Making WebGPU the default.
- Comparing `peak_bytes` with the node's memory budget. Acceptance stays
  `max_mps_qubits` (§1). The planner's cap and core's check are separate from
  that admission.
- Rewriting [`circuit-payload.md`](circuit-payload.md). A scalar `RESET` is
  ignored here and by the MPS sweep (§3). That document still describes `RESET`
  as a projection onto `|0⟩`.
