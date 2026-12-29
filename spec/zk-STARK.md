# Zero-Knowledge STARKs for Trustless Distributed Quantum Simulation

**A Formal Protocol Specification for the World Quantum Computer (WQC) Cryptographic Proof Engine**

- **Tier:** A (canonical protocol spec)

---

## Abstract

The World Quantum Computer (WQC) architecture replaces traditional energy-intensive, non-deterministic hash-based Proof-of-Work (PoW) with *Deterministic Proof of Useful Work* (D-PoUW). Under this paradigm, distributed worker nodes contract tensor-network or statevector slices of quantum circuits and generate succinct, cryptographically verifiable proofs of correct execution. This document presents the formal technical specification for WQC's zero-knowledge Scalable Transparent Argument of Knowledge (zk-STARK) proof system. We define the public-input binding mechanism anchoring proofs to dispatched sub-tasks, the Algebraic Intermediate Representation (AIR) for unitary gate execution traces, auxiliary proof extensions for Born-rule sampling and mid-circuit measurement trajectories, and a recursive binary composition tree driven by an aggregation STARK that achieves $\mathcal{O}(1)$ verification time. Designed for post-quantum transparency (requiring no trusted setup), the engine operates natively over the Mersenne31 field using Circle Polynomial Commitment Schemes (PCS). The protocol ensures that proving costs track useful quantum simulation while verification costs remain polylogarithmic to support light-client and on-chain consensus settlement.

---

## 1. Introduction

### 1.1 Background: From Fortress Computing to a Neural Swarm

High-performance quantum computation has historically been centralized within monolithic, closed-access physical infrastructure. This concentration introduces significant trust boundaries. A client delegating quantum state vector evolution or variational algorithm evaluation to an unverified third party cannot independently validate whether the returned probability distribution was computed honestly, truncated early, or entirely fabricated.

Conversely, public blockchain networks establish decentralized consensus at the expense of computational utility. Conventional PoW mechanisms convert massive electrical power into thermodynamic entropy solely for Sybil resistance. WQC unifies these two paradigms by redirecting consensus work toward useful quantum circuit execution. By partitioning complex quantum circuits across a heterogeneous network of worker nodes—termed the *Neural Swarm*—computational energy spent securing the consensus layer directly translates into scientific simulation throughput. Each worker contracts assigned sub-circuits, emitting verifiable cryptographic arguments of correct execution.

### 1.2 The Verification Bottleneck

Centralized re-execution of distributed simulation slices eliminates the performance and decentralization benefits of the network. Furthermore, verifying full $2^n$-dimensional state vectors on-chain is computationally intractable. Succinct arguments of knowledge ($\pi$) address this bottleneck by allowing a verifier to validate execution integrity in time polylogarithmic to the trace length.

Applying STARKs to quantum circuit simulation requires addressing three distinct technical hurdles:

1. **Dimensional Scaling:** Quantum state spaces grow exponentially as $2^n$. WQC resolves this by applying tensor-network cuts and idle-wire assignments to create smaller circuit slices, proving per-slice contractions rather than global state vectors.
2. **Result Polymorphism:** Client execution requests vary by output mode, including scalar amplitudes (`statevector_scalar`), shot counts (`sample_counts`), or Pauli operator expectation values (`expectation`). Non-deterministic quantum sampling requires deterministic pseudorandom generator (PRNG) binding and Born-rule state commitments to prevent output manipulation.
3. **Dynamic Circuit Execution:** Mid-circuit operations (`MEASURE`, `RESET`, and conditional gate execution) break pure unitary evolution. WQC bifurcates proofs into unitary sub-segments and measurement trajectory segments, cryptographically chaining them through state commitments.

### 1.3 Cryptographic Foundation: zk-STARKs

STARKs provide specific structural properties tailored for distributed quantum proof generation:

| Property | Protocol Relevance |
| --- | --- |
| **Transparency** | Eliminates trusted setup ceremonies and toxic waste, enabling anonymous worker participation. |
| **Hash-Based Security** | Relies on collision-resistant hash functions and the Fast Reed-Solomon Interactive Proof of Proximity (FRI), avoiding pairing assumptions. |
| **Asymmetric Scalability** | Prover time is quasi-linear in trace length $\mathcal{O}(N \log N)$, whereas verifier time is polylogarithmic $\mathcal{O}(\log^2 N)$. |
| **AIR Compatibility** | Transition polynomials naturally model discrete statevector gate transitions across field registers. |
| **Post-Quantum Security** | Symmetric cryptographic foundations provide resilience against quantum cryptanalytic attacks. |

Production proof generation is configured over the Mersenne31 prime field using Polygon Plonky3 with Circle PCS. Zero-knowledge extensions (`DistributionAir`, trajectory marginals, and per-shot Bernoulli AIRs) preserve privacy over dense probability tables while strictly enforcing Born-rule compliance.

### 1.4 Specification Scope

This document specifies the complete cryptographic proof architecture of WQC:

* Public-input binding schema linking task assignments to proof artifacts (including optional `MSH1` / `SEC1` fields).
* Algebraic Intermediate Representation (AIR) specifications for unitary execution.
* Auxiliary probability distribution and measurement trajectory constraints.
* Binary recursive composition trees, including v4 `AggregationAir` and v6 `RecursiveAggregationAir` with PCS certificates (host-bound Mmcs/FriFold/OOD digests; optional nested group STARKs).
* `security_level` → FRI query ladder for leaf unitary / Born / trajectory prove/verify and outer AggregationAir / RecAgg / leaf PCS certificates (§5.1). Nested Mmcs / FriFold group STARKs **default to the same outer query count**; an optional `WQC_PCS_NESTED_FRI_QUERIES` ≤ outer is a size lever (shrink profile), not the production default.
* Operational bounds, memory gating policies, and P2P Leaf PCS delivery workflows.

---

## 2. System Model

### 2.1 Network Actors

* **Client:** Formulates quantum circuit requests, specifies the target output mode, funds execution escrow, and receives final output results alongside a verified root proof $\pi_{\mathrm{Root}}$.
* **Orchestrator:** Performs circuit decomposition (slicing), manages task bidding and quorum assignment, dispatches execution tasks to workers, validates leaf/composition proofs, and seals the final proof manifest.
* **Worker Node:** Executes local slice contractions via `wqc-core`, generates corresponding leaf STARK proofs bound to public task parameters, and transmits results over P2P.
* **Aggregator / Finalizer:** Constructs binary composition trees, executes recursive aggregation STARKs, and registers `proof_root_hash` and `root.bin` artifacts.

### 2.2 Adversarial Threat Model

The STARK subsystem guards against malicious worker behaviors, specifically targeting:

1. Sub-task or circuit slice substitution.
2. Fabrication of state vector scalar amplitudes or shot measurement histograms.
3. Front-running or replaying proof artifacts from peer nodes.
4. Generating non-deterministic sample outputs inconsistent with the assigned seed and Born distribution.
5. Forging mid-circuit measurement outcomes.

### 2.3 Proof Obligations by Output Mode

| Output Mode | Primary Leaf Claim | Auxiliary Binding Obligation |
| --- | --- | --- |
| `statevector_scalar` | State-vector unitary leaf (§6.6) when the circuit has one: the final state's digest; the node publishes the state and the verifier reads the `\|0…0⟩` amplitude from it. Otherwise (v1): unitary contraction of a target amplitude scalar. | v2: none (the state hashes to the proved digest). v1: a network tree within the proof line carries contraction proofs, which bind its canonical value, the exact contraction of rounded integer leaves (§6.8). Otherwise none: an exact contraction tree adds no segment, and the amplitude stays outside the AIR ([`contraction-tree.md`](contraction-tree.md) §7). |
| `sample_counts` (Terminal) | State-vector leaf (sv-stark, §6.4): the final state's digest and the counts of the dispatched seed's shots, in one proof. Unmeasured qubits are marginalized by the sampler. | None; the counts are in the statement. |
| `sample_counts` (Mid-Circuit) | State-vector leaf over the circuit rewritten by deferring its measurements (§6.5). v1 (when the rewritten circuit has no leaf): unitary segment traces bounded by measurement gates. | None for the state-vector leaf. v1: sequential trajectory event stream + zk marginal/shot proofs. |
| `expectation` | State-vector unitary leaf (§6.6) when the circuit has one; the verifier computes each observable from the published state. Otherwise (v1): algebraic expectation calculation over contracted state. | v2: none (the state hashes to the proved digest). v1: result payload digest binding. |

A circuit with no rounding step (every gate, after fusion, maps each amplitude to one other times a unit phase: X, Y, Z, S, CNOT, CZ, CCNOT and rotations that quantize to such matrices, §6.4) has no state-vector leaf: there is no gate table to prove. From $|0\ldots0\rangle$ it reaches one basis state times $i^k$, exactly in the leaf's fixed-point arithmetic, so its results are a function of the circuit alone. For a sub-task whose result is the whole circuit's (no time split, no noise, and no wire fixed but idle ones at 0: a wire no gate, `MEASURE` or observable touches) the verifier recomputes them, the register every shot reads, the $|0\ldots0\rangle$ amplitude or each observable's value, and refuses a result that differs, as it refuses a proof that fails; the proof is not what carries the result.

### 2.4 Implementation Status (2026-11)

A terminal `sample_counts` task (only unitary gates before its `MEASURE`s, whether or not every qubit is measured) is proved by the state-vector leaf (§6.4) and its root (§8.5): the statement commits the dispatch context, the final state's digest, the seed and the counts, and the orchestrator verifies the proof against the statement it builds from the dispatch it signed, the digest and counts the node reported, and the seed it dispatched. That is the first path on which the proof, not the quorum, carries the result. A `statevector_scalar` or `expectation` task with a state-vector leaf is proved the same way, the node publishing its final state so the verifier can read the values off the proved digest (§6.6). A whole-register task whose circuit has no rounding step is recomputed by the orchestrator (§2.3; wqc-stark-engine's `wqc_sv_monomial_outputs`), whatever its v1 proof says. A terminal task whose circuit needs no rounding step (X, Z, CNOT, CZ and the like only) has no state-vector leaf: it is proved on the v1 Born path of §7, but its result is the recomputed one above. Every task stays on the v1 paths when the orchestrator runs with v2 off or under validity-proof settlement ([`p2p-protocols.md`](p2p-protocols.md) §6.1).

The other leaf STARKs (§6.1–§6.3, §7) do not yet meet §5–§7. They are proved with empty public inputs, so the §5 context is carried beside the proof rather than committed by it, and the unitary AIR does not yet enforce the §6.3 constraint sets soundly. Until they do, unitary results rest on quorum and the orchestrator's spot checks (recomputation of small slices), Born / marginal / shot-sampling results on the verifier's native recomputation from the published segment, and composition on `verify_root_proof` verifying every child (§8.2). A mid-circuit `sample_counts` task is proved by the state-vector leaf too, over its circuit rewritten with measurements deferred (§6.5, capability bit 6), when that rewritten circuit has a leaf; the trajectory proof (§7.4) remains for the rest. A circuit with an active noise model has no trajectory proof yet: wqc-core samples it one shot at a time without a trace, so its counts rest on the quorum and the spot checks. The contraction proof (§6.8) is implemented, and off unless the orchestrator runs with `WQC_CPROOF_ENABLED`. Where it is on, a `statevector_scalar` task whose network tree is within the line is bound by its proofs, slice by slice, and the manifest's `cproof` says which slices are. The proof tree is always the quorum's tree: the bisection candidates of §6.8 are not built yet. Where it is off, or a tree is outside the line, a network tree's amplitude rests on the quorum, and on the spot checks for a tree whose reference fits their cap. A v1 trace with a NaN or infinite value does not verify. Since a v1 Born or trajectory segment is checked against the counts but not bound to the circuit, the result manifest reports only a state-vector leaf's counts as distribution-bound (`distribution_scheme` `sv_stark_v2`).

---

## 3. Mathematical Preliminaries

### 3.1 Algebraic Intermediate Representation (AIR)

Computational logic is framed as an execution trace matrix $T \in \mathbb{F}^{T_{\mathrm{rows}} \times T_{\mathrm{cols}}}$. Valid state transitions are expressed as a set of multivariate transition polynomials $P_j(X_0, \dots, X_{W-1}, Y_0, \dots, Y_{W-1})$ such that $P_j(T_{i, \star}, T_{i+1, \star}) = 0$ for all valid row transitions $i$. The quotient polynomial $Q(X) = \frac{C(T(X))}{Z_H(X)}$ is committed via Circle PCS and evaluated at randomized out-of-domain challenge points using FRI.

### 3.2 Field & Polynomial Commitment Scheme

* **Base Field:** Mersenne31 ($\mathbb{F}_p$, where $p = 2^{31} - 1$).
* **Commitment Scheme:** Circle PCS implemented via Polygon Plonky3.
* **Serialization:** Postcard serialization format encoding `p3_uni_stark::Proof` structures.
* **FRI queries:** Circle config `num_queries` is selected from the Orchestrator `security_level` for leaf unitary / Born / trajectory STARKs and for outer AggregationAir / RecAgg proofs (see §5.1). Leaf and aggregation PCS certificates use runtime `n = proof.query_proofs.len()` (capped at 40). Nested Mmcs / FriFold group STARKs default to that same outer `n`; they may use a smaller nested count via `WQC_PCS_NESTED_FRI_QUERIES` (§5.1). Nested DeepRo uni-STARKs on leaf PCS bundles (single-chunk quotients only) use the same nested count; aggregation certificates carry their DeepRo steps host-only, with no nested STARK. Empty / unknown level defaults to $40$ (`DEVNET_FRI_NUM_QUERIES`). This ladder is an **operational cost/throughput control**, not a claim of calibrated soundness bits.

Legacy transcript profile v1 embeds uncompressed floating-point traces evaluated via explicit verifier sumchecks, whereas production profile v2 commits traces via Circle PCS.

### 3.3 Notation

Let $\pi$ denote a proof artifact, $\mathsf{PI}$ the public-input vector, and $H(x)$ the SHA3-256 cryptographic digest function. Binary strings are represented as NUL-terminated C-strings, and digest values are represented either as raw 32-byte arrays or 64-character ASCII hexadecimal strings.

---

## 4. Architecture Overview

The cryptographic proof pipeline below is the worker–compose–root path. The live process map (HTTP client, orchestrator, p2p-proxy, node, core, composer, CAS) is [`architecture-current.md`](architecture-current.md); the target-state system is specified in [`architecture.md`](architecture.md).

```
                    ┌─────────────────────────┐
  Client submit ──► │       Orchestrator      │
                    │  cut · bid · verify ·   │
                    │  compose · seal root    │
                    └───────────┬─────────────┘
                                │ dispatch (P2P)
           ┌────────────────────┼────────────────────┐
           ▼                    ▼                    ▼
      Worker / Core        Worker / Core        Worker / Core
      π_slice (v2)         π_slice (v2)         π_slice (v2)
           │                    │                    │
           └───────── compose tree (v3) ─────────────┘
                                │
                     RecursiveAggregationAir (v6)
                     + AggregationAir (v4)
                                │
                           π_Root (O(1) verify)

```

### Transcript Version Specification

| Version | Header Marker | Protocol Mechanism |
| --- | --- | --- |
| **v1** | `_M31_QUANTUM_AIR_V1_` | Embedded trace with host-side re-expanded AIR sum validation. |
| **v2** | `_M31_PLONKY3_STARK_V2_` | Production Plonky3 FRI STARK over Circle PCS. |
| **v3** | `_WQC_COMPOSE_V3_` | Binary child composition container supporting v4/v6 aggregation tails. |

---

## 5. Public Input Binding Schema

To prevent proof-swapping attacks, every leaf proof commits to a rigid `StarkContext` public input structure $\mathsf{PI}$:

| Field Identifier | Enforcement | Functional Description |
| --- | --- | --- |
| `circuit_id` | Mandatory | SHA3-256 of the canonical circuit JSON. A branched slice hashes the pruned compact circuit. An exact-tree dispatch has empty assignments, so the prune is the identity and the hash is of the parent circuit ([`contraction-tree.md`](contraction-tree.md)). |
| `sub_task_id` | Mandatory | Unique task dispatch identifier assigned by the Orchestrator. |
| `node_id` | Mandatory | Cryptographic identifier of the worker node generating the proof. |
| `slice_id` | Mandatory | Binary tree path designating tensor cut / idle-wire partition. |
| `output_hash` | Mandatory | SHA3-256 hash of the computed output payload (scalar or counts JSON). |
| `terminal_statevector_digest` | Optional | SHA3-256 digest linking unitary state vector to Born / trajectory claims. |
| `measurement_spec_hash` | Optional | SHA3-256 digest of measurement specification (`MSH1` prefix). |
| `security_level` | Optional | Orchestrator security tier (`low` \| `normal` \| `high` \| `ultra`); bound with `SEC1` prefix when non-empty on unitary leaves. Selects FRI `num_queries` for unitary / Born / trajectory / AggregationAir / RecAgg outer STARKs (§5.1). |

Formally, the mandatory public input tuple is defined as:

$$\mathsf{PI} = \{\,\texttt{circuit\_id},\ \texttt{sub\_task\_id},\ \texttt{node\_id},\ \texttt{slice\_id},\ \texttt{output\_hash}\,\} \quad \text{}$$

### 5.1 SecurityLevel → FRI Query Ladder

Client `security_level` drives quorum (`required_votes`), bid policy, and the fee multiplier on `TotalFee` (a table per tier, `normal` = 1× and `high` = 2×; normative values in [`economics.md`](economics.md) §2). The same tier is copied onto each signed `SubTask` dispatch and threaded orch → node → `wqc-core` for leaf prove/verify, then through compose / RecAgg for the whole task tree (CGO FFI passes the level into leaf and root verifiers).

`low` is confirmed by one vote, so it is offered only where the result is bound without votes: a state-vector leaf (§6.4, §6.6, or a tail, §6.7), or a circuit with no rounding step that the verifier recomputes (§2.3). A network tree with contraction proofs (§6.8) is not among them yet: its votes stay. A submission at `low` that is neither is refused before escrow, and a one-vote result that was neither proved nor recomputed is not accepted. A v1 leaf does not qualify, its Born and trajectory bindings included: they bind the counts to the segment the proof publishes, and the unitary proof does not yet bind that segment to the circuit (§2.4). Once it does (§6.3), and the link binds the amplitudes on the $10^{-6}$ grid the sampling draws from (it binds them on the $10^{-4}$ grid, §7.3, §7.4), `low` may take them.

| `security_level` | v1 leaf FRI `num_queries` | sv-stark (v2) leaf FRI `num_queries` |
| --- | ---: | ---: |
| `low` | 8 | 22 |
| `normal` | 16 | 32 |
| `high` | 32 | 37 |
| `ultra` (or empty / unknown) | 40 | 42 |

The sv-stark leaf ([`p2p-protocols.md`](p2p-protocols.md) §6.1, `wqc-sv-stark` on Goldilocks²) uses blowup 4 and a 16-bit query PoW at every tier; only the query count changes (`FriParams::leaf`). Its "v2" is the leaf generation, not the `_M31_PLONKY3_STARK_V2_` proof format (§10, Appendix A). The fee does not follow either column ([`economics.md`](economics.md) §2).

**Binding and authority:**

* When non-empty, unitary prove appends `SEC1<security_level>\0` after optional `MSH1…` in the leaf PI binding (Appendix B.1 / B.2). Born / trajectory inherit the parent context level without a separate `SEC1` tag.
* Orchestrator verify uses `SubTask.security_level` as authoritative. If a unitary proof binds a different `SEC1` value, verification fails.
* Prove and verify must use the **same** query count; mismatched ladders reject the Plonky3 proof.
* PCS certificates take `n` from `proof.query_proofs.len()` and optionally cross-check against `fri_num_queries_for_security_level(level)`. Wire vectors are length-prefixed with `1 <= n <= 40`.

**Scope:** Outer Circle STARKs (unitary, Born, trajectory, AggregationAir, RecAgg) and leaf/agg PCS query slots follow this ladder. Nested Mmcs / FriFold **group** uni-STARKs are separate attestation proofs (Merkle path / fold equation); their FRI `num_queries` is an implementation parameter of that sub-proof, not the number of outer FRI slots the parent opened.

**Production default (nested = outer):** Nested Mmcs / FriFold group STARKs use the **same** FRI query count as the outer leaf/agg proof (`n` from `proof.query_proofs.len()`). Prove and verify pair on that count (the nested proof carries its own query vector; verify rebuilds Circle config from the nested proof). This keeps the weakest attestation link aligned with the task’s outer operational tier.

**Optional size lever (`WQC_PCS_NESTED_FRI_QUERIES`):** Operators may set nested Mmcs / FriFold `num_queries` to any integer in `1..=n_outer`. Unset or out-of-range values fall back to `n_outer`. This is an **explicit shrink / experiment profile**, not a silent downgrade of `security_level`:

| Profile (idle two-leaf Poseidon, illustrative) | Outer | Nested | Role |
| --- | ---: | ---: | --- |
| Production / `security_level` default | ladder `n` | `n` | Weakest FRI link matches the task tier |
| Shrink tracking `chunk40/nested8q` | 40 | 8 | Historical size lever when nested group STARKs were on the wire |
| Shrink tracking `chunk40/nested4q` | 40 | 4 | Smaller nested residual (same historical knobs) |

Measured reference (Poseidon compose, `WQC_PCS_MMCS_GROUP_CHUNK=40`, host-only Mmcs/FriFold/OOD + prior merges): nested=outer ≈ 169 KiB root (`173_483` B). **Pre-wrap size KPI signed off (2026-09-04):** this profile meets the ≤500 KB idle two-leaf gate (see `wqc-contracts` `on-chain_settlement_scope.md` §7). Nested group STARKs are empty on this path (`mmcs_groups=0`, `fri_fold=0`, `ood=0`); siblings + digests remain on the wire. When nested group STARKs are proven, they follow `WQC_PCS_NESTED_FRI_QUERIES` (default = outer). Idle leaves currently ship `deep_ro=0` (multi-chunk quot).

**Aggregation children (host-only DeepRo):** When a child is itself a compose node (a `leaf:unitary_born` / `leaf:unitary_traj` leaf, or an inner node of a multi-level tree), the parent carries an `AggPcsCertificate` for it instead of a leaf bundle. Its DeepRo / DeepRoTrace steps (one pair per proven query) are host-only like Mmcs / FriFold / OOD: `deep_stark` is empty, the verifier recomputes every public value of a step from its inputs, and those inputs are bound to the child's FRI openings and FriFoldY leaves. A step that still carries a STARK (certificates from earlier composers) is verified with it. The AIR of these steps constrains public values only, so the nested STARK added no check; it did add one STARK per query, each with as many queries again under the default nested count (`WQC_PCS_NESTED_FRI_QUERIES` unset), so certificate size grew with the square of `n`. Measured on a single-leaf Born root (Bell circuit; the leaf is paired with itself). The first two columns are from 2026-11-07, when the root still carried the leaf and its certificate twice; the last is after the right side became a back-reference (§8.2). `wqc-stark-core` test `single_leaf_born_root_sizes` (ignored; run with `--features plonky3-stark -- --ignored --nocapture`) prints the right-hand column:

| `security_level` | Root with DeepRo STARKs | Root, host-only DeepRo | Leaf sent once |
| --- | ---: | ---: | ---: |
| `low` | 264 KB | 143 KB | 79 KB |
| `normal` | 734 KB | 262 KB | 145 KB |
| `high` | 2.37 MB | 504 KB | 277 KB |
| `ultra` | — | 624 KB | 344 KB |

At `normal` the remaining bytes are the embedded leaf (74 KB), its certificate (about 44 KB), and the RecAgg and AggregationAir STARKs (about 26 KB); all grow linearly with `n`.

**Multi-slice roots:** Every compose node embeds its children whole (§8.1), so a root holds every leaf, every inner node's certificate and every node's STARK tails, and grows linearly with the slice count. Measured 2026-11-08 with the composer's pairing (pairs per level, odd tail carried up); `wqc-stark-core` test `multislice_root_sizes` (ignored) prints these:

| Leaves | `security_level` | 2 slices | 3 slices | 4 slices | 8 slices |
| --- | --- | ---: | ---: | ---: | ---: |
| Born (Bell) | `low` | 143 KB | 245 KB | 347 KB | 757 KB |
| Born (Bell) | `normal` | 263 KB | 452 KB | 642 KB | 1.40 MB |
| Unitary (Bell prefix) | `low` | 33 KB | 85 KB | 128 KB | 319 KB |
| Unitary (Bell prefix) | `normal` | 60 KB | 156 KB | 236 KB | 589 KB |

An inner node over two Born leaves is 263 KB at `normal`, the same as a two-slice root. Each further Born slice adds about 190 KB at `normal`, most of it the leaf (74 KB), its certificate and the inner nodes' certificates and tails. Born roots stay under 500 KB up to 3 slices at `normal` (452 KB) and at least 4 at `low` (347 KB). Keeping larger trees under that bound needs nodes that do not embed their children.

**Why nested is not forced to 40 forever:** Outer `n` still dominates *how many* Mmcs paths / FriFold steps PCS materializes. When nested group STARKs are on the wire, each group’s own FRI query count dominates *group_stark* bytes; lowering nested remains a soft size lever. Host-only idle Poseidon compose no longer pays that residual.

**Risk of fewer queries (outer or nested):** FRI soundness error decreases as more random queries are checked. Lowering outer `n` (e.g. `ultra` $40$ → `low` $8$) or nested `n` below outer increases residual risk that a malicious or buggy *parent* proof or *attestation* sub-proof escapes detection for a given hash/FRI parameter set. In this stack both knobs are **operational cost/throughput controls**, not calibrated bit-security claims. Clients and operators must not infer cryptographic security levels from the tables above. Prove and verify must still use the same counts for each proof surface; a mismatch is a hard reject, not a soft downgrade. Do **not** ship production with nested below outer unless the deployment docs state that the nested residual is accepted independently of `security_level`.

---

## 6. Unitary Execution Proof Engine

### 6.1 Trace Geometry

The unitary execution trace consists of $\texttt{TRACE\_WIDTH} = 11$ double-precision columns per row (v2 multi-target AIR):

| Col | Field | Functional Role |
| --- | --- | --- |
| 0 | $\texttt{gate\_id}$ | Numeric gate opcode (see §6.2). |
| 1 | $\texttt{ctrl\_active}$ | Primary control activation: discrete `0.0` or `1.0` (marginal control probability thresholded at `0.5`). |
| 2 | $\texttt{ctrl\_active\_2}$ | Secondary control for CCNOT (same discretization). |
| 3 | $\texttt{p\_cos}$ | Rotation parameter cosine. |
| 4 | $\texttt{p\_sin}$ | Rotation parameter sine. |
| 5–6 | $v_0^{\mathrm{re}}, v_0^{\mathrm{im}}$ | Target-qubit $\vert{}0\rangle$ amplitude (real, imaginary). |
| 7–8 | $v_1^{\mathrm{re}}, v_1^{\mathrm{im}}$ | Target-qubit $\vert{}1\rangle$ amplitude (real, imaginary). |
| 9 | $\texttt{target\_qubit}$ | Logical wire index sampled in columns 5–8. |
| 10 | $\texttt{transition\_link}$ | `1.0` if the **next** row continues the same target wire; `0.0` otherwise. |

Each gate emits **two rows** on the gate's target qubit:

1. **Pre-gate row** — active $\texttt{gate\_id}$; amplitudes sampled before applying the gate.
2. **Post-gate row** — $\texttt{gate\_id} = 0$; amplitudes sampled after applying the gate (same target wire).

After all gates, a **terminal boundary row** ($\texttt{gate\_id} = 0$) samples the last gate's target qubit with $\texttt{transition\_link} = 0$. An empty circuit emits a single terminal boundary row.

`transition_link` is set after the full trace is built: pre → post for the same gate uses `link = 1`; post → next gate's pre uses `link = 1` when targets match and `link = 0` on the post row when they differ. AIR transition constraints apply only when $\texttt{transition\_link} = 1$ on the current row.

Executors may **fold** consecutive unary gates before emission (e.g. even-length `H(t)^n` or net-zero `RX` runs emit no rows). Physics always applies the full gate list; folding is an AIR-encoding detail only.

### 6.2 Supported Gate Alphabet

| `gate_id` | Opcode | Operational Semantics |
| --- | --- | --- |
| 0 | *(padding)* | Post-gate row or terminal boundary row. |
| 1 | `X` | Pauli-X. |
| 2 | `Y` | Pauli-Y. |
| 3 | `Z` | Pauli-Z. |
| 4 | `H` | Hadamard transformation. |
| 5 | `S` | Phase gate. |
| 6 | `T` | $\pi/8$ gate. |
| 7 | `CNOT` | Controlled-NOT. |
| 8 | `CZ` | Controlled-Z. |
| 9 | `CCNOT` | Toffoli (CCNOT). |
| 10–12 | `RX`, `RY`, `RZ` | Single-qubit parameterized rotations. |

`MEASURE`, `RESET`, and classically controlled `IF` gates do **not** appear in the unitary trace; mid-circuit measurement is handled by trajectory segmentation (§7.4).

### 6.3 Expanded AIR and Constraint Algebra

During proof generation, each 11-column trace row is expanded into 21 AIR columns: `gate_id`, ten one-hot gate selectors, then payload columns (`ctrl_active`×2, rotation params, amplitudes×4, `target_qubit`, `transition_link`). The AIR enforces five core constraint sets:

1. **Amplitude Continuity:** When $\texttt{transition\_link} = 1.0$, adjacent row registers sharing target wires must satisfy identity constraints.
2. **Linear Gate Semantics:** Enforces unitary transformations over $(v_0, v_1)$, e.g., Hadamard operations enforce:

$$\vert{}0\rangle \mapsto \frac{\vert{}0\rangle + \vert{}1\rangle}{\sqrt{2}}, \quad \vert{}1\rangle \mapsto \frac{\vert{}0\rangle - \vert{}1\rangle}{\sqrt{2}} \quad \text{}$$

3. **Selector Mutex:** Validates that exactly one gate selector column is active ($1.0$) per row, matching $\texttt{gate\_id}$.
4. **Control and Rotation Payload:** Validates $\texttt{ctrl\_active}$ / $\texttt{ctrl\_active\_2}$ discretization and rotation parameters ($\texttt{p\_cos}$, $\texttt{p\_sin}$) for controlled and parameterized gates.
5. **Boundary Identity:** Verifies that terminal row amplitudes match committed boundary values within $2^{30}$ fixed-point precision ($\texttt{FIXED\_POINT\_SCALE} = 10{,}000$).

### 6.4 State-Vector Leaf (sv-stark, v2)

The state-vector leaf proves a whole sub-task at once: applying the dispatched circuit to $\vert 0\ldots0\rangle$ yields a final state with a given digest, and, for `sample_counts`, the reported counts are that state's sampling under the dispatched seed. It is a Plonky3 STARK over Goldilocks² (not the Mersenne31 Circle PCS of §3.2 and §6.1–§6.3), with blowup 4, a 16-bit query proof of work, and the query count of §5.1's v2 column. The normative description of its arithmetic, gate fusion, digest, sampler and statement is `wqc-sv-stark`'s README in `wqc-stark-engine`; this section fixes what the protocol relies on.

* **Circuit as verifier.** The fused gate list and qubit count are preprocessed columns, so a proof verifies only against the verifier of the circuit it was built for. The orchestrator builds that verifier from the circuit it signed (`wqc_sv_leaf_new`, cached per circuit, shots, classical bits and tier) and never from anything the prover sends. The tier is part of the verifier too.
* **Statement.** `[context(4), digest(4), seed_lo, seed_hi, shots, counts_digest(4)]`, fifteen Goldilocks elements. `context` is SHA3-256 of `WQC_SV_CTX_V1` and the length-prefixed `circuit_id`, `sub_task_id`, `node_id`, `slice_id` of the dispatch, as four words reduced modulo the prime; `digest` is a Poseidon2 sponge over the final amplitudes; `counts_digest` is a Poseidon2 sponge over the counts vector indexed by register value. The verifier computes the expected statement from the dispatch it signed, the digest the node reported in its public inputs (for the root, the digest of the accepted result), the dispatched seed and the reported counts (which must be canonical: `counts_len` entries, each at most `shots`, summing to `shots`), and verifies the proof against it. The prover's own statement is never used.
* **Arithmetic.** Amplitudes are integers in units of $2^{-28}$; every gate output is rounded to nearest, ties up, and the rounding is proved by a range-checked identity. Execution is integer-only and bit-exact on any hardware; gate matrices are rounded once at build, after fusion, with rotation `sin`/`cos` from a pinned pure-Rust `libm`. The counts derive from that integer state, so honest nodes report the same counts and the same digest bit for bit; the quorum compares the counts.
* **Poseidon2.** The digests and the sampling draws use one Poseidon2 permutation over Goldilocks: width 8, S-box $x^7$, 4 + 4 full rounds and 22 partial rounds, with Plonky3's Goldilocks linear layers. Its round constants are a fixed table (`LEAF_*` in `wqc-sv-stark/src/poseidon2_constants.rs`), not drawn from a library generator when the program runs, so every build computes the same permutation. The permutation of $[0, 1, \ldots, 7]$ is `[0xd8b219534ccbb433, 0xed6e50800f15ddde, 0x98a713551b481188, 0x4d734178616e4176, 0xc45ae1ca8c3c094d, 0x0b554095897f8bf7, 0xa4fb11ec084a454f, 0xd3c73d50a93e0787]`. A different constant changes every digest, draw and proof, so it needs a new capability bit. The SNARK wrap's recursion circuit uses a second Poseidon2 of the same shape with its own table (`RECURSION_*` in the same file, equal to Plonky3-recursion's `fixed_goldilocks_poseidon2_8`). Those constants do not touch the leaf digests or draws; they fix the SNARK keys, so changing them needs new keys.
* **Sampling.** Draws are words of a Poseidon2 permutation of the seed and a counter, rejected when at or above the total weight, so each shot picks basis state $b$ with probability $p_b / T$ exactly. This is not v1's sampling PRNG (§7.1): the same seed gives different counts, from the same distribution.
* **Size.** $1 \le n \le 20$ qubits (ancillas included, §6.5), $W \le 2^{22}$ gate rows ($W$ = rounding steps $\times\ 2^{n-1}$; monomial gates such as X, Z, CNOT, CZ add no rows), $1 \le$ `shots` $\le 2^{16}$, $1 \le$ `cbits` $\le 16$. The boundary, digest and sampling tables have $2^n$ rows, so above $n = 16$ the basis states, not only the gate rows, set a prover's memory: about 4.7 KB per gate row plus 6.0 KB per basis state (11.5 KB with sampling). A leaf is therefore budgeted as its effective rows $W_{\mathrm{eff}} = W + 3 \cdot \max(0,\ 2^n - 2^{16})$, which is $W$ up to $n = 16$. A sampling leaf's Born tables cost memory at every $n$: about 6 KB per basis state, and up to 6.4 KB per row of its draw table, which holds $d(s) = 2s + 14\lceil\sqrt{2s}\,\rceil + 128$ draws, rounded up to a multiple of 4, padded to a power of two $D(s)$ ($2^{18}$ rows for $s = 2^{16}$). A sampling leaf of `shots` $= s$ adds $\lfloor 3 \cdot 2^n / 2 \rfloor + \lfloor 3 D(s) / 2 \rfloor$ to $W_{\mathrm{eff}}$. Without it, a leaf of $2^{17}$ rows on 16 qubits with $2^{16}$ shots, budgeted as $2^{17}$ rows, peaked at 2.64 GiB on a node whose budget held 2.25 GiB. A node advertises the effective rows it proves (`sv_max_rows`); the orchestrator dispatches a leaf only to nodes that cover its $W_{\mathrm{eff}}$, and a leaf over 16 qubits only to nodes that set capability bit 9 ([`p2p-protocols.md`](p2p-protocols.md) §6.1). A terminal circuit over the row limit is proved by its tail (§6.7).
* **Gate fusion.** Runs of single-qubit gates on a qubit are multiplied in `f64` by one fixed rule and rounded once, and monomial gates are folded into a permutation-and-phase frame. The rule is part of the leaf format: changing it changes digests, so a new rule needs a new capability bit.

### 6.5 Mid-Circuit Circuits on the State-Vector Leaf

A `sample_counts` circuit with mid-circuit semantics (`RESET`, `IF`, or a unitary gate after a `MEASURE`) is proved by the state-vector leaf of §6.4 over the circuit `wqc-sv-stark`'s `wire::parse_leaf` rewrites it into, which defers every measurement to the end. The orchestrator, the node and the composer all derive the leaf from the signed circuit through that function; its README is normative. The rewriting is part of the leaf format (capability bit 6, [`p2p-protocols.md`](p2p-protocols.md) §4).

* `MEASURE q → c` emits nothing; `c` is now held by `q`.
* `IF(c == v) U` emits `U` with the qubit holding `c` added to its controls, between two X on that qubit when `v == 0`. A cbit never measured is 0, so `U` is kept for `v == 0` and dropped for `v == 1`. `U` is a one-qubit gate, CNOT or CZ; an IF of CCNOT has no state-vector leaf.
* `RESET q` emits nothing when `q` is untouched since the start or its last `RESET`; otherwise it swaps `q` into a fresh ancilla (two CNOTs), which keeps every cbit `q` held. No gate targets the ancilla again; it can only be the control an IF on one of those cbits adds. "Untouched" is conservative: a qubit used only as a control counts as touched.
* Each measured cbit is measured at the end from the qubit holding it.

The rewriting is exact because no gate may touch a measured qubit before its `RESET` ([`circuit-payload.md`](circuit-payload.md) §2.1): a measured qubit stays frozen in the Z basis, so measuring it at the end or using it as a quantum control gives the register the distribution the per-shot simulation samples, and an ancilla left unmeasured is traced out as `RESET` discards the old value. The counts are the leaf's sampling of that distribution, so they differ from the per-shot simulator's for the same seed. Each ancilla doubles the gate rows, and the qubit and row limits of §6.4 count the ancillas. A circuit without mid-circuit semantics is read exactly as before, so its leaf and digest are unchanged.

### 6.6 Scalar and Expectation Results on the State-Vector Leaf

A `statevector_scalar` or `expectation` task with a state-vector leaf is proved by the unitary leaf of §6.4 (no sampling), whose statement is `[context(4), digest(4)]`. The digest binds the final state but not the value the task reports, so the node also publishes the final integer state ([`p2p-protocols.md`](p2p-protocols.md) §7). The verifier checks that the state hashes to the proved digest and computes the values from it with `wqc-sv-stark`'s `outputs` (its README is normative):

* the `|0…0⟩` amplitude, the state's first amplitude divided by $2^{28}$;
* for each observable, $\sum_k c_k \langle\psi|P_k|\psi\rangle$ with $\langle\psi|P|\psi\rangle = \sum_i \overline{\psi_{P(i)}}\,\varphi_i\,\psi_i$, where $P|i\rangle = \varphi_i|P(i)\rangle$ (labels in the order of [`circuit-payload.md`](circuit-payload.md) §7; the formula is `outputs::pauli_expectation` in the README), summed exactly in integers and scaled once;
* every value rounded onto the $10^{-6}$ grid.

A node's reported values must equal these exactly. The leaf, its root (§8.5) and its format are unchanged; the published state is the only addition, gated by capability bit 7. The state is revealed, which WQC's results never hid.

### 6.7 Circuits Deeper Than One Leaf

A terminal circuit (every `MEASURE` after every unitary gate) whose $W$ is over the limit a leaf may have is cut once, at a unitary gate index $c$, into a head (gates $0..c$) and a tail (gates $c..$). Only the tail is proved, by a **segment leaf**: the leaf of §6.4 over the tail's gates, started from the state the head reaches instead of $\vert 0\ldots0\rangle$. The normative description is `wqc-sv-stark`'s README (`segment`, `leaf::build_segment`, `leaf::segment_start`); this section fixes what the protocol relies on.

* **Start state as verifier.** The start state is a preprocessed column (each stored position's initial value, in a separate boundary table), so, like the gates, it is part of the circuit the verifier is built for. Every verifier computes it from the signed circuit and the cut with `leaf::segment_start` (the head fused on its own and applied in the leaf's fixed-point arithmetic) and never takes it from the prover; a proof made from another state fails. Proving the head too would add nothing: its result is already what each verifier computes.
* **Statement and result.** The statement is the leaf's (§6.4, or §6.6 for `statevector_scalar` and `expectation`). The head and the tail are each fused on their own, so the result is that of the head then the tail applied in order, which rounds differently from the whole circuit fused at once: the cut is part of what is proved, and every party derives it from the dispatch.
* **Cut.** Any cut is sound, since every verifier computes the head. The orchestrator cuts at the earliest gate, within the last $2^{13}$ gates (so the plan stays linear in the circuit), whose tail fits the orchestrator's tail limit (`segment::plan_tail`; [`p2p-protocols.md`](p2p-protocols.md) §6.1). A smaller tail fits more nodes and costs every verifier less. The circuit travels whole with the cut and the tail's index ([`p2p-protocols.md`](p2p-protocols.md) §3.2), so the orchestrator, the node, the composer and a challenger derive the same segments. A circuit with mid-circuit semantics (§6.5) is not cut.
* **Cost.** The head costs every verifier, and the node, one native run of its gates over $2^n$ amplitudes, with no proof. That run keeps only the $2^n$ amplitudes, not the head's rows, so its memory does not grow with the head: about 10–30 ns per gate row (0.1 s at $2^{22}$ rows; 14 s for the $1.6 \cdot 10^9$ rows of a 100,000-gate head at $n = 16$). The tail costs what a leaf of its rows costs. A segment leaf proves, verifies and wraps like any other: at $n = 16$ and $2^{21}$ rows its proof is within a few KB of an uncut leaf's.

### 6.8 Network Trees: Exact Contraction Proof

A `statevector_scalar` task on an exact network tree ([`contraction-tree.md`](contraction-tree.md)) has no state-vector leaf, and the v1 AIR does not bind its amplitude (§2.3). A **contraction proof** does.

It defines the task's amplitude as a **canonical value**: $X / 2^{e}$, where $X$ is the exact Gaussian integer contraction of integer leaves, built by a fixed rule from the signed circuit and a leaf cut. Proof jobs then prove $X$ modulo small primes, each with one sumcheck chain over the tree. The verifier rebuilds the leaves, checks every chain and recovers $X$. So the canonical value is fixed by the circuit, whatever the votes say.

The canonical value is not the circuit's amplitude in exact arithmetic. Its leaves are rounded, and no a priori bound ties the two together. Rounding a leaf by $2^{-b}$ of its largest entry can be amplified by the contraction above it. Measured on the trees within the line, the canonical value and the `f64` contraction of the same network differ by at most $2 \cdot 10^{-14}$.

The proof is added to the quorum: it does not replace it. How far it is implemented is in §2.4.

* **Proof tree.** The orchestrator dispatches a proof tree: a binary tree over the network's leaves, numbered leaves first and joins after them, each join after both its children.
  * Its **leaf cut** marks the maximal subtrees whose tensors all have at most $K = 16$ legs. Each such subtree is one **merged leaf**. Given the tree, the cut is unique.
  * $X$ depends only on the cut. The tree above it sets only the cost.
  * The proof tree need not be the quorum's tree. Over the same network, and the same sliced edges, the orchestrator picks among candidates by its cost estimate: the quorum's tree, or trees built above blocks of a bisection. Its choice, ties included, does not affect soundness: every party uses the tree it dispatched.
  * A sliced task has one proof tree for all its slices: each slice's network drops the same sliced legs, so every slice has the same cut. Its canonical encoding, and the blake3 hash of that encoding, belong to the dispatch field that carries it: `contraction_tree` ([`p2p-protocols.md`](p2p-protocols.md) §3.2, §6.2).
* **Merged leaves.** A tensor is held as Gaussian integer entries $M$ and one binary exponent $E$, so it stands for $M \cdot 2^{E}$. Let $\beta(M)$ be the bit length of $\max(\lvert\mathrm{re}\rvert, \lvert\mathrm{im}\rvert)$ over its entries.
  * A gate's entries are its `V1_PORTABLE_MATH` values rounded, half to even, to $M \cdot 2^{-44}$.
  * Each join inside the subtree multiplies and sums the children's integers exactly (128-bit), and adds their exponents. While $\beta > 44$, the result is shifted right one bit, rounding half to even, and $E$ grows by one.
  * The leaf's scale is $s = -(\beta + E)$, so its largest entry times $2^{s}$ lies in $[1/2, 1)$. The leaf is then shifted to the $2^{-(b+s)}$ grid, rounding half to even, with $b = 24$, so every component is at most $2^{b}$.
  * An **unrounded leaf** is one whose gates are all monomial with entries in $\{0, \pm 1, \pm i\}$ (X, Y, Z, S, CNOT, CZ, CCNOT, and the like), plus basis states. With every open leg fixed, each of its internal legs is fixed by the gate that writes it, so each entry has at most one nonzero term, and lies in $\{0, \pm 1, \pm i\}$. It keeps those integers, is not normalized ($s = 0$, outside the rule above), and is not rounded.
  * Let $R$ count the other, **rounded** leaves, and $e = bR + \sum s$, over those leaves. A rounded leaf whose entries are all 0, as a slice can make one, takes $s = 0$.

  Any node, on any hardware, gets the same integers.
* **Residues.**
  * The primes $p_0 > p_1 > \ldots$ are those below $2^{21}$ with $p \equiv 1 \pmod{20}$, largest first.
  * Each prime is taken under both maps $i \mapsto \pm\iota$, with $\iota^2 = -1$. From the two residues the verifier recovers $\mathrm{Re}\,X$ and $\mathrm{Im}\,X$ modulo the prime.
  * $m$ is set from the plan without contracting, from the cut, the merged leaves' legs, and which leaves are rounded. Let $\lceil\log_2\rceil$ of an integer $v$ be the bit length of $\max(v, 1) - 1$. Then $B_{\mathrm{shape}} = (b + 1)\,R + L/2$, where $L$ counts the legs of the slice's merged leaves. An unrounded leaf adds nothing, since $\max(\lvert\mathrm{re}\rvert + \lvert\mathrm{im}\rvert) \le 1$. $m$ is the least with $\prod_{j=0}^{m-1} p_j \ge 2^{B_{\mathrm{shape}} + 2}$. All the slices of a task share $R$, $L$ and $m$.
  * A verifier recomputes $m$ from $B_{\mathrm{shape}}$, not from its $B$ below, and refuses a dispatch whose $m$ differs. So $m$, and the gas, cannot be inflated.
* **Chain.** One prime under one map is one chain.
  * The node contracts the tree over $\mathbb{F}_p$ and claims the root.
  * Each join $C = A \cdot B$, with shared legs $S$, reduces the claim $\tilde C(r)$ by a sumcheck over $S$ of $\tilde A \cdot \tilde B$, where $\tilde{\ }$ is the multilinear extension. It leaves one claim on each child.
  * Challenges lie in $\mathbb{F}_{p^5} = \mathbb{F}_p[x]/(x^5 - w)$, with $w$ the least non-fifth power.
  * The transcript is blake3 in derive-key mode with context `WQC_CPROOF_V1`. It absorbs, in this order:
    * The dispatch context, once: `task_id` and `slice_id`, each as a u32 LE length and its bytes (not NUL-terminated as in B.8); the 32-byte proof tree hash; $m$ and the prime index $j$ as u16 LE; and the map as one byte, 0 for $+\iota$ and 1 for $-\iota$.
    * The root, as its 4 B.8 bytes.
    * For each join, from the root down in descending node index (as in B.8): for each shared leg, its `g0` and `g2` (20 bytes each, as in B.8), then a challenge. After the join's last leg, its `a` and `b`.
    * A challenge is the next 40 bytes of the hasher's output at that point, read as five u64 LE each reduced modulo $p$. Those 40 raw bytes are then absorbed, not the reduced element.
  * A leaf's claim is checked against the merged leaf the verifier built.
* **Bound.** The verifier computes $B$ from its own merged leaves: $B = \sum_{\text{rounded}} \lceil \log_2 \max(\lvert\mathrm{re}\rvert + \lvert\mathrm{im}\rvert) \rceil + L/2$. It uses $B$ only to check the dispatched $m$, and refuses the slice's proofs unless $\prod_{j=0}^{m-1} p_j \ge 2^{B+2}$.
  * Since $\lvert \mathrm{Re}\,X \rvert, \lvert \mathrm{Im}\,X \rvert \le 2^{B}$, the Chinese remainder theorem then gives $X$ exactly.
  * $B \le B_{\mathrm{shape}}$, since a rounded leaf's components are at most $2^{b}$, so their $\lvert\mathrm{re}\rvert + \lvert\mathrm{im}\rvert$ is at most $2^{b+1}$. So the orchestrator's $m$ always passes.
* **Soundness.** With $p = p_{m-1}$, the smallest prime used, each sumcheck round errs with probability at most $2/p^5$: its message is a polynomial of degree 2. A leaf check adds no error, since the verifier evaluates the leaf's multilinear extension exactly. While $p > 1.2045 \cdot 10^{6}$, the per-round error is below $2^{-100}$. That holds for the first 7,812 primes, enough for $B_{\mathrm{shape}}$ up to about 161,200 bits. The chains are round-by-round sound, so under Fiat–Shamir an adversary making $Q$ hash queries succeeds with probability at most about $2Q/p^5$.
  * The non-adaptive error of a task is $\varepsilon = \sum_h 2m \cdot 2 \sum \lvert S_h \rvert / p_{m-1}^5$: one round per shared leg of every join, over every slice $h$, with $S_h$ the slice's.
  * The requirement is $\varepsilon \le 2^{-64}$: the orchestrator proves a task only if it holds, and a verifier refuses one over it. On a closed network every leg between merged leaves is summed once, so $\sum \lvert S_h \rvert = L_h/2$. The 8×8 depth-12 task of [`economics.md`](economics.md) §7 has 432 chains with $L_h = 374$ a slice, and $\varepsilon \approx 2^{-87.7}$, well inside the requirement.
* **Slices.** Each slice $h$ of a sliced tree has its own merged leaves (those of its sliced network), its own $X_h$ and $e_h$, and its canonical value $C_h = X_h / 2^{e_h}$. When every slice is proved, the task's canonical value is the exact sum $\sum_h C_h$, snapped once to $10^{-6}$ with halves away from zero. The task's value needs no finer grid. A slice's comparison with its votes still uses the slice's own grid (Quorum, below). The manifest carries every proved slice's $X_h$, as a signed decimal string, and its $e_h$, so a client also gets the unsnapped value.
* **Proof jobs.** A proof job is one slice and a range of primes, $j_{\mathrm{first}} \le j < j_{\mathrm{first}} + j_{\mathrm{count}} \le m < 2^{16}$, each under both maps.
  * **Split.** One prime is estimated at $t = 3\,(c_T T + c_F F)$: two maps, plus half again for the sumchecks (cost model below). A job takes $q = \max(1, \lfloor 600\ \mathrm{s} / t \rfloor)$ primes at most. So a slice gets $n = \lceil m / q \rceil$ jobs over consecutive primes, the first $m \bmod n$ of them with one prime more than the rest. A job is then estimated at no more than 10 minutes, unless a single prime takes longer.
  * **Dispatch.** After a slice's quorum result is locked, its jobs are announced and assigned by bid like other sub-tasks, one node each, to nodes with capability bit 18. The bit is listed in [`p2p-protocols.md`](p2p-protocols.md) §4. Each job has a deadline of $\max(3 j_{\mathrm{count}} t,\ 60\ \mathrm{s})$. The minute leaves room for a node's fixed overhead on a short job. The deadline is at most 30 minutes, unless a single prime takes longer than 10.
  * **Retry.** A job whose proof fails verification slashes its node. One that times out is treated as any timed-out sub-task. Either way the job is dispatched again, up to 3 attempts in all.
  * **Result.** When every job of every slice verifies, the orchestrator recovers each $X_h$, and the task's result is its canonical value, whatever the votes were. The manifest lists the hash of every proof, and `root_hash` covers the manifest, so the root binds them. The orchestrator verifies natively (well under 1 s a slice), and so can a challenger on the optimistic path.
  * Under validity-proof settlement the root proof does not verify the chains, so the contraction proofs bind only through the manifest. Proving their verification inside the wrap is future work.
  * **Unproved.** A slice is unproved if its jobs are not all verified by the end of the task's dispatch window: no node with bit 18 bid, or a job ran out of attempts.
    * The task's result is then the sum, snapped once to $10^{-6}$, of $C_h$ for each proved slice and the locked result for each unproved one.
    * The manifest marks each slice as bound by its proofs or by its quorum, and the task as bound by its proofs when every slice is, by its quorum when none is, and partly proved otherwise. It lists the proved slices' $X_h$, $e_h$ and proof hashes.
    * Verified jobs are paid, and the rest of the proof escrow is refunded ([`economics.md`](economics.md) §3.1).
* **Quorum.** Votes, quorum and their rewards stay as they are. After a slice is proved, $C_h$ is snapped, with halves away from zero, to the grid its votes were compared on: $10^{-6}$ for an unsliced tree, and $g_k$ for a slice of $k$ sliced edges ([`contraction-tree.md`](contraction-tree.md) §4). The result is compared with the slice's locked result on that grid, as an integer count of grid steps.
  * A difference of at most one step counts as agreeing. The two computations differ: the quorum rounds a different tree in `f64`, and the bound above is only measured. Agreeing affects only the rewards: the task's result is still built from $C_h$ (Result and Unproved, above).
  * A difference of more than one step burns the majority's `R_compute` for that slice rather than paying it ([`economics.md`](economics.md) §2.1). Nobody is slashed for it.
  * A task with contraction proofs is still voted on, so `low` (one vote, §5.1) is not offered for it yet.
* **Which trees.** The orchestrator estimates one contraction pass from its plan as $c_T T + c_F F$:
  * $T$ counts the entries the pass reads and writes, $\sum (\lvert A \rvert + \lvert B \rvert + \lvert C \rvert)$.
  * $F$ counts its multiply-adds, $\sum 2^{\lvert \mathrm{legs}(A) \cup \mathrm{legs}(B) \rvert}$.
  * The defaults, from x86 miners on one thread, are $c_T = 8.6$ ns and $c_F = 0.068$ ns over $\mathbb{F}_p$, and $c'_T = 10.1$ ns and $c'_F = 0.25$ ns for the quorum's complex `f64`.

  A task is proved only when all of these hold, for every slice:
  * The proof tree has a join above its cut. A tree that is one merged leaf has nothing to prove, since the verifier builds that leaf itself. Such a task stays on the quorum.
  * $m$ exists: $B_{\mathrm{shape}} + 2$ is at most $\sum_j \log_2 p_j$ over all 19,431 primes, about 377,662 bits.
  * $2m\,(c_T T_{\mathrm{above}} + c_F F_{\mathrm{above}}) \le 80\,(c'_T T_q + c'_F F_q)$, where *above* is the proof tree above its cut, and $q$ is the quorum's tree.
  * The merged leaves and the stored intermediates above the cut (4 bytes an entry) fit in 1 GiB.
  * $\varepsilon \le 2^{-64}$.

  The sumchecks add about 0.3–0.7 of a pass on x86, and are not in the ratio. Building the merged leaves happens once a job, not once a chain, and is not in the ratio either. Near-cap 2D networks fall outside the line: a 10×10 grid of depth 10 needs more than 100 times the quorum's work and 3.5 GB. They stay on the quorum, and the manifest says so. Measured below the line, an 8×8 grid of depth 10 costs 22–53 times its quorum contraction. One of depth 12, sliced in 4, took about 15 minutes a slice on one x86 thread.

---

## 7. Distribution and Trajectory Subsystems

### 7.1 Deterministic Sampling Pipeline

For `sample_counts` tasks, sample output histograms are validated by binding execution to a deterministic sampling pipeline:

```
Unitary STARK
  → Born / marginal probabilities (deterministic function of state)
    → PRNG(sample_seed) + inverse-CDF / Bernoulli draws (deterministic)
      → counts → output_hash

```

**Sampling PRNG.** Every draw outside the state-vector leaf comes from one generator, defined here and not by any library's generator or conversion, so that every build of every party draws the same numbers from the same seed. That covers terminal sampling, mid-circuit `MEASURE` and `RESET` outcomes, and simulator noise. The state-vector leaf draws from its Poseidon2 PRF instead (§6.4).

* *Stream.* The ChaCha20 block function of RFC 8439 §2.3, with a key of the seed's 8 little-endian bytes followed by 24 zero bytes, a zero nonce, and a block counter from 0. Draw $i$ is the little-endian 64-bit word $w_i$ at bytes $8i \ldots 8i+7$ of the keystream.
* *Uniform.* $u_i = \lfloor w_i / 2^{11} \rfloor \cdot 2^{-53} \in [0, 1)$.
* *Index below $n$.* $\lfloor w_i \cdot n / 2^{64} \rfloor$, for $n \ge 1$. Each index is off uniform by at most $n / 2^{64}$.
* *Terminal sampling.* One stream under `sample_seed`. The outcome probabilities are those of the final amplitudes snapped to the $10^{-6}$ grid, $x \mapsto \mathrm{round}(10^{6} x) / 10^{6}$ with halves away from zero ([`circuit-payload.md`](circuit-payload.md) §4), summed per key; a basis state of probability 0 on that grid gives no key. Keys are the counts keys, one width, in ascending order. With $P$ the sum of the keys' probabilities $p_j$ in that order, the cumulative value of key $j$ is $c_j = c_{j-1} + p_j / P$ in `f64`, from $c_{-1} = 0$: each probability is divided by $P$ before it is added. Shot $k$ takes the first key with $u_k \le c_j$, or the last key when rounding leaves none.
* *Mid-circuit and noisy shots.* Shot $k$ has its own stream under $\texttt{shot\_seed} = \texttt{sample\_seed} + k \bmod 2^{64}$, and takes its draws in gate order:
  * a `MEASURE` reads 0 when $u < p_0 / (p_0 + p_1)$, where $p_0$ and $p_1$ are the Z marginals of the measured qubit in the state the shot has reached, unrounded (the $10^{-4}$ grid of the trajectory proof, §7.4, is not the state drawn from), and a readout error then flips the recorded bit when the next $u < p$;
  * depolarizing noise after a one-qubit gate fires when $u < p$, and then applies $[X, Y, Z]$ at the next index below 3;
  * a noise channel that is absent or has $p = 0$ takes no draw;
  * `RESET` takes its $u$ from a second stream under $\texttt{shot\_seed} \oplus \texttt{0x5245534554524e47}$, so that a reset does not shift the measurement draws the trajectory proof replays (§7.4). It reads 0 when $u < p_0 / (p_0 + p_1)$ of the state reached, as a `MEASURE` does, and the qubit then ends in $\lvert 0 \rangle$.

A party that draws otherwise reports other counts than the honest quorum and the spot-check reference, so a change to this generator is a wire change: a core that draws by this generator says so with capability bit 14 ([`p2p-protocols.md`](p2p-protocols.md) §4), and a `sample_counts` task proved by v1 leaves requires it. A core that draws a `MEASURE` from the unrounded marginals says so with bit 15, which a `sample_counts` task sampled one shot at a time and proved by v1 leaves requires. An earlier core drew from the marginals of the state on the $10^{-4}$ grid; at 20 qubits that moves $p_0$ by up to 0.04.

### 7.2 Probability Table Commitment

Distribution segments commit directly to `sample_seed`, target shot counts, `measurement_spec_hash`, a 32-byte `probability_digest`, and the explicit probability table.

The `probability_digest` is constructed as:

$$\texttt{probability\_digest} = \mathrm{SHA3\text{-}256}\left( \mathop{\parallel}_{i=0}^{2^n-1} \mathrm{LE\_f64}(P_i) \right)$$

### 7.3 Born Zero-Knowledge Proofs (`DistributionAir`)

`DistributionAir` constructs a streaming row trace over basis outcomes. Constraints enforce probability normalization, fixed-point conversion bounds, digest matching, and link consistency with the unitary execution proof. Soft limits cap streaming Born zk proofs to 16 qubits and 64 active table outcomes.

The bound amplitudes are those snapped onto the $10^{-6}$ grid (§7.1), so their probability mass is $1$ only to within what snapping can move it. Snapping moves a component $x$ by at most $h = 5 \cdot 10^{-7}$, and so $x^2$ by at most $2|x|h + h^2$. The verifier accepts a mass $M$ when $|M - 1| \le 10^{-5} + \sum_x (2|x|h + h^2)$, summed over the real and imaginary parts of every bound amplitude. The $10^{-5}$ covers floating-point error. The same check applies to a v1 terminal proof's distribution tail (§7.2, Appendix B.4), which binds the same snapped amplitudes. For a uniform state on 16 qubits the bound is about $2.7 \cdot 10^{-4}$, and snapping moves the mass by $1.28 \cdot 10^{-4}$.

The mass bound does not bind the probabilities: the verifier recomputes them from the carried amplitudes, and those are bound to the unitary proof only through `terminal_statevector_digest`, which hashes them on the $10^{-4}$ grid, as $\text{state\_digest}_k$ does (§7.4). A prover may therefore carry any state in the grid cell of the honest one whose mass passes, and move the outcome probabilities with it, in total by up to about $10^{-4} \cdot 2^{n/2}$ (about $0.026$ at 16 qubits; $0.011$ on one qubit's marginal of a uniform 16-qubit state). The quorum and the spot-check reference, which compute the state, catch it, which is why a v1 Born binding does not confirm a one-vote result (§5.1).

### 7.4 Mid-Circuit Trajectory Proofs

Non-unitary dynamic circuits split execution into state trajectory segments containing ordered measurement events:

$$\text{Event}_k = \left\{ \text{qubit}_k,\, \text{outcome}_k,\, \text{state\_digest}_k,\, p_0,\, p_1 \right\} \quad \text{}$$

Trajectory zk extensions evaluate Z-basis marginals per event and enforce $u \sim U[0, 1)$ Bernoulli draws driven by the sampling PRNG under $\texttt{shot\_seed}$ (§7.1) via gap-bit decomposition AIRs. Caps enforce $\le 16$ qubits for trajectory marginals and $\le 2048$ measurement events per path. A leaf PCS bundle carries at most 64 certificates: one per marginal witness, one for the shot sampling, and one for the unitary leaf when the segment links to it (`unitary_link_digest`). So a trajectory is proved in zk with at most 62 marginal witnesses (distinct pre-measure states and qubits), or 63 without a unitary link. A segment over any of these caps carries no `_M31_TRAJ_STARK_V1_` tail: the verifier checks its marginals and draws on the carried states instead. A verifier requires the zk tail exactly when the segment is within every cap.

An event's $p_0, p_1$ are the unrounded marginals the shot drew from (§7.1). The marginal AIR works in fixed point on the $10^{-4}$ grid, which is also what $\text{state\_digest}_k$ hashes. Each marginal witness therefore carries the state as reached, with reference marginals of that state on the grid. The verifier recomputes both from the witness: the reference must match the grid's marginals, and each event must match, to within $10^{-5}$, the marginals of a witness with its digest and qubit. States that differ off the grid share a digest, so one digest may have several witnesses. A proof from a core before bit 15 still verifies. Such a core carried the state on the grid, so its events carry the grid's marginals, and those are the carried ones. The carried state is bound only through its digest, which is to the $10^{-4}$ grid. A prover may therefore carry any state in the grid cell of the honest one, and so move $p_0$ by up to a few hundredths at 20 qubits. That matches the bias the earlier draw from the grid had. The quorum and the spot-check reference, which draw from the state reached, catch it.

This is the v1 path. A mid-circuit circuit whose rewritten form has a state-vector leaf (§6.5) is proved by that leaf instead; the trajectory proof remains for the rest: noisy circuits (not yet proved, §2.4), an IF of CCNOT, more than 20 qubits with ancillas (16 where the orchestrator does not dispatch wider leaves), more than $2^{22}$ gate rows, no rounding step, and orchestrators running with v2 off.

---

## 8. Composition, Aggregation, and Recursive Verification

### 8.1 Binary Composition Structure (v3)

Multi-slice proofs are structured into a binary tree using v3 composition containers:

```
parent_task_id\0
<_WQC_COMPOSE_V3_>
compose_label\0; manifest_root_hash\0;
left_child_hash:32; right_child_hash:32;
left_len; left_bytes; right_len; right_bytes;   (right_len 0xFFFFFFFF: same bytes as left, none follow)
[AggregationAir tail (v4)]
[RecursiveAggregationAir tail (v6)]

```

Verifiers assert $\mathrm{SHA3\text{-}256}(\mathrm{child\_bytes}) == \mathrm{child\_hash}$ prior to dispatching child verification. Canonical leaf labels structure child dependencies:

| Composition Label | Left Child Target | Right Child Target |
| --- | --- | --- |
| `leaf:unitary_born` | Unitary STARK v2 + digests. | Born Leaf (`_M31_BORN_LEAF_V1_`). |
| `leaf:unitary_traj` | Unitary STARK v2 + link digest. | Trajectory Leaf (`_M31_TRAJ_LEAF_V1_`). |

### 8.2 Aggregation Modes and Soundness

| Aggregation Mode | Protocol Mechanism | Verifier Complexity | Soundness & Verification Bounds |
| --- | --- | --- | --- |
| **Direct Walk** | Structural binary traversal of v3 tree. | $\mathcal{O}(N)$ | Evaluates every child leaf natively. |
| **Digest Attestation** | `AggregationAir` (v4) tail. | $\mathcal{O}(1)$ | Asserts child digest integrity and host flags in-circuit. |
| **Recursive Aggregation** | `RecursiveAggregationAir` (v6) tail. | $\mathcal{O}(N)$ at the root: children are verified in full (§8.2 below) | RecAgg AIR asserts child digests / `pcs_ok`; PCS openings verified at compose/root via host digest + native FriFold/OOD (optional nested group STARKs when present). |

#### RecursiveAggregationAir (v6 Architecture)

The v6 recursive engine operates over an AIR width of 330. It validates left and right child proofs via side flags:

* `0`: Legacy composition (no PCS bundle).
* `1`: `AggPcsCertificate` (child aggregation node).
* `2`: `LeafPcsBundle` (leaf node: unitary, Born, or trajectory).
* `3`: right side only — same certificate or bundle as the left side, which is not repeated.

**Leaf DeepRo:** A `LeafPcsBundle` carries no DeepRo / DeepRoLeafTrace steps. The FriFold bind rebuilds each proven query's reduced opening the way `CirclePcs::verify` does: the DEEP quotient of the trace at $\zeta$ and $\zeta g$ and of every quotient chunk at $\zeta$, the $\lambda$ correction, and the first-layer `fold_y`, then folds it to `final_poly`; the opened rows are bound to the commitments by the Val Mmcs paths. A DeepRo step's AIR constrains only values that this recomputation already fixes. Leaf quotients in production are multi-chunk (16 chunks for a unitary leaf), and no leaf DeepRo STARK was produced before this change either; earlier builders proved them only for single-chunk quotients, and such bundles still verify with their steps. `wqc-stark-core` test `host_only_deep_ro_leaf_rejects_tampered_openings` changes a trace or quotient opening and expects the FriFold bind to reject it.

**Root fast path and aggregation children:** An `AggPcsCertificate` opens the child's `AggregationAir` proof, which attests the child's digests and nothing it proves. So when `verify_root_proof` takes the RecAgg path, it first checks each embedded child against its header digest and verifies every child in full, as the audit walk would. Aggregation children (an inner node, or a `leaf:unitary_born` / `leaf:unitary_traj` leaf) need it because their certificate attests digests only; leaf children are verified too, because a `LeafPcsBundle` checks PCS openings rather than the whole leaf STARK. Before this check, a root whose inner node embedded bytes that are no proof verified on the fast path. Verifying a Born root at `normal` takes 32 ms for one slice and 254 ms for eight (local, release build).

A composer pairing a lone child with itself (a single-slice task) sends that child once: the v3 `right_len` is `0xFFFFFFFF` and the v6 right side flag is `3`. The verifier reads the left bytes in their place, so every hash and check is the one it would run on the repeated form, which older composers wrote and which still verifies. The encoder uses the back-reference whenever the two sides are byte-equal; a verifier that predates it rejects such a root on the fast path and in the audit walk, so verifiers ship before composers.

Certificates embed Merkle commitments, FriFold evaluations, DeepRo trace bindings (host-native on both `AggPcsCertificate` and `LeafPcsBundle`; see **Leaf DeepRo** below), Val/Challenge Mmcs openings (host digest verify by default; optional nested group STARKs), and OOD witnesses (host-native fold by default; optional `OodCheckAir` STARK).

### 8.3 Leaf PCS Workflow and Delivery Architecture

#### Leaf PCS Bundles

Leaf nodes attach specialized PCS bundles matching their computational domain:

| Leaf Domain | LeafPcsBundle Composition |
| --- | --- |
| **Unitary** | $1 \times$ `LeafPcsCertificate` (`QuantumExecutionAir` OOD). |
| **Born** | $1 \times$ `LeafPcsCertificate` (`DistributionAir` OOD). |
| **Trajectory** | $N \times$ Marginal Certificates $+ 1 \times$ Shot Sampling Certificate. |

#### P2P Delivery Protocol

To keep PCS generation off the critical path, proof creation is delegated to a single quorum majority worker node at a time:

```
Orchestrator ─── /wqc/tensor-pcs-req/1.0.0 ───► Candidate Worker Node
                     │
                     │  (internal) POST /leaf_pcs ──► wqc-core
                     │  (internal) bundle or HTTP 422 ◄── wqc-core
                     │
Orchestrator ◄─── /wqc/tensor-pcs/1.0.0 ────── Candidate Worker Node
                     { leaf_pcs_b64 }  or  { refused: true, refuse_reason }

Orchestrator ─── /wqc/tensor-pcs-open/1.0.0 ──► All connected nodes (majority exhausted)
                     │
                     │  spill nodes: GET /sysinfo (core) → bid
                     │
Orchestrator ◄─── /wqc/tensor-pcs-bid/1.0.0 ── Spill-policy nodes
                     { pcs_memory_policy: "spill", leaf_proof_hash, ... }

```

1. **Request Dispatch:** At quorum, the orchestrator records the quorum majority node list and transmits an Ed25519-signed request containing `sub_task_id` and `node_id` over `/wqc/tensor-pcs-req/1.0.0` to the first slice proof winner.
2. **Candidate Build & Response:** The nominated node calls core `POST /leaf_pcs` with its retained leaf STARK proof. On success, core returns the encoded `LeafPcsBundle`; the node streams it to the orchestrator on `/wqc/tensor-pcs/1.0.0` as `leaf_pcs_b64`. If the PCS memory gate refuses (core HTTP 422, `PCS memory: ... (policy=refuse)`), the node permanently reports `refused: true` on `/wqc/tensor-pcs/1.0.0` (no retry). It does the same for the other answers the same request would get again: 400 for a proof core cannot read and 413 for a body over core's limit ([p2p-protocols.md](p2p-protocols.md) §8). Only the currently nominated node may submit PCS for a slice.
3. **Failover & Compensation:** Upon refusal, the orchestrator records the refusing node, updates the slice proof winner (`StoreFinalSliceProof`) to the next quorum majority candidate that still holds a valid pending proof, and re-sends `/wqc/tensor-pcs-req/1.0.0` to that node. Storing a valid bundle compensates the successful candidate with $R_{\mathrm{pcs}}$ (40% of the slice fee).
4. **PCS Open Call (CAS builder market):** When all quorum majority candidates are exhausted and `WQC_PCS_OPEN_CALL_ENABLED` is true (default), the orchestrator uploads the proof winner's leaf STARK bytes to S3 (CAS key = SHA-256 hex), records `Phase=open_call`, and fans out a signed announcement on `/wqc/tensor-pcs-open/1.0.0`. Spill-policy nodes probe connected `wqc-core` `GET /sysinfo` → `pcs_memory_policy` and bid on `/wqc/tensor-pcs-bid/1.0.0` with `pcs_memory_policy: "spill"`. The orchestrator nominates the first valid bidder (first-wins), sends `/wqc/tensor-pcs-req/1.0.0` with `request_kind: "open_call"` and `leaf_proof_hash`, and pays $R_{\mathrm{pcs}}$ to the builder that delivers the bundle. The builder fetches the proof from the presigned CAS URL (no local retained proof required), verifies SHA-256, and calls core `POST /leaf_pcs`. On builder refusal or timeout (`WQC_PCS_OPEN_CALL_TIMEOUT_SECS`, default 1800s), the orchestrator re-publishes the open call with updated `refused_builders` until exhausted.
5. **Finalization & Fallback:** Compose waits until PCS is **satisfied** — a bundle is stored, or all quorum majority candidates are exhausted and (if enabled) the open-call round is exhausted (`OpenCallExhausted`). While `Phase=open_call` without a bundle, `Exhausted=true` alone does **not** satisfy compose. If no bundle arrives, the orchestrator waits up to `WQC_PCS_TIMEOUT_SECS` (default 7200s) for majority nomination when open call is disabled, then triggers a local fallback build (`build_leaf_pcs_bundle_from_child`), leaving $R_{\mathrm{pcs}}$ unpaid.

#### Artifact Footprint Analysis

Default deployment profiles set `WQC_PCS_MMCS_GROUP_CHUNK` to **24** (Mmcs group batch size; smaller values reduce peak RAM at the cost of larger wire payloads):

| Proof Artifact Type | Typical Binary Footprint |
| --- | --- |
| Single Leaf PCS Certificate | $\approx \text{5 MiB}$ |
| Encoded `LeafPcsBundle` | $\approx \text{6 MiB}$ |
| Two-Leaf Composed Root Artifact | $\approx \text{16 MiB}$ |

### 8.4 PCS Memory Gating Policy

To prevent Out-Of-Memory (OOM) failures during leaf/aggregation PCS build, core evaluates peak RAM usage prior to prove when `WQC_MAX_MEMORY_GB` is set. When unset, the memory gate is **disabled** (no refuse/spill enforcement).

**Host-only PCS (production):** nested Mmcs / FriFold / OOD group STARKs and DeepRo STARKs are empty; the estimate is dominated by proof decode, sibling buffers, and native digest/fold checks (typically well under a 2 GiB devnet budget at 40q). The historical blowup-16 Keccak group-prove matrix is no longer the dominant term.

When the gate is active and estimated RAM exceeds the budget, `WQC_PCS_MEMORY_POLICY` governs execution:

| Environment Variable | Default | Role |
| --- | --- | --- |
| `WQC_MAX_MEMORY_GB` | *(unset)* | Enables the PCS memory gate when set; unset disables gating. |
| `WQC_PCS_MEMORY_POLICY` | `refuse` | `refuse` (fail prove) or `spill` (auto-lower Mmcs chunk). Set on **wqc-core**; exposed via `GET /sysinfo` → `pcs_memory_policy` for node open-call bid gating. |
| `WQC_PCS_MMCS_GROUP_CHUNK` | `24` | Mmcs group chunk size for leaf/agg PCS prove (time vs wire trade-off). |
| `WQC_PCS_MEMORY_ESTIMATE_SCALE` | *(unset)* | Optional multiplier on the peak-RAM estimate. |

* **`refuse` (Default):** Terminates bundle generation with a stable error (`PCS memory: ... (policy=refuse)`), returning HTTP 422 from core. The node maps this to P2P `refused: true`; the orchestrator tries the next quorum majority node or, when exhausted, compose fallback.
* **`spill`:** Decrements the active Mmcs group chunk size (via session override of `WQC_PCS_MMCS_GROUP_CHUNK`) toward 1 until estimated memory falls within budget. If memory still exceeds budget at chunk size 1, the engine defaults to `refuse`.

### 8.5 State-Vector Root (v2)

A task whose leaves are state-vector leaves (§6.4) has a v2 root instead of the v3 / v6 tree above. The composer puts one recursion layer over each leaf proof, then aggregates the layers two at a time (an odd one is carried up) until one proof remains; a single leaf's root is its layer. The root's statement is the concatenation of the leaves' statements in leaf order, so it names every dispatch context, digest, seed and counts digest the leaves proved; a unitary leaf (`statevector_scalar`, `expectation`, §6.6) contributes its context and digest only. The root bytes (`application/wqc-sv-root-v2`) are every recursion proof of the tree, layers first, root last.

The verifier rebuilds the tree from the leaves' circuits: for each leaf it derives the layer's verifier from the leaf's verifier (§6.4, never from the prover), checks the carried intermediate proof against the statement it expects, and uses the verified layer as the child of the next aggregation, up to the root. The orchestrator builds the expected statements from the results it accepted (the winning dispatch inputs of each slice and the final counts of each sampling slice), so a leaf proof that does not carry them yields a root it rejects (`wqc_sv_verify_root`). The orchestrator also compares the estimated peak of that verification (`wqc_sv_root_peak_bytes`, about 320 MB for one leaf) with the memory it can spare before it dispatches the task.

A v2 task today has one leaf ([`p2p-protocols.md`](p2p-protocols.md) §6.1), the tail when its circuit is cut (§6.7; the leaves JSON then gives the cut and the segment index of the leaf), so its root is one layer (about 195 KB at `low`), verified in about 4 s. The root is the task's proof root for the manifest and settlement like a v3 / v6 root (`wrap_root_hash` is the Keccak of its bytes), with one difference: it binds nothing beyond the leaf statements, so the manifest is matched against them by the verifier, outside the proof, where a v3 / v6 root carries `manifest_root_hash` in its statement. Its SNARK wrap is specified in [`zk-SNARK.md`](zk-SNARK.md) §11; validity-proof settlement wraps v2 roots on SettlementV4 only, and keeps tasks on v1 on SettlementV2 / V3.

A proof's bytes do not identify it. The recursion proof carries `stark_common`, metadata the verifier ignores (it uses its own relation and preprocessing commitment), so whoever holds a valid leaf or root proof can re-encode it into other bytes that still verify for the same statement. `proof_root_hash` and `wrap_root_hash` name the bytes the orchestrator verified and stored, not the statement. Nothing uses them, or a leaf proof's hash, to tell whether a statement was already proved.

---

## 9. Soft Operational Bounds

Operational caps for the noiseless simulation regime are defined as follows:

| Parameter Constraint | Soft Limit Value |
| --- | --- |
| Maximum Algebraic Born / Marginal Qubits | 16 qubits |
| Maximum Plonky3 Born zk Qubits | 16 qubits |
| Maximum Born zk Active Table Outcomes | 64 outcomes |
| Maximum Born Recursion Outcomes ($K$; RecAgg) | $K \le 21$ ($W \le 68$) |
| Maximum Trajectory Marginal zk Qubits | 16 qubits |
| Maximum Per-Shot Trajectory Events | 2048 events |
| Maximum Trajectory Marginal zk Witnesses | 62 (63 without a unitary link) |
| Maximum Leaf PCS Bundle Certificates | 64 |
| Maximum FriFold Steps per Nested Group STARK | 256 |
| Maximum FriFold Steps per Host-Only YX Marker (no nested STARK) | 960 (40 queries × (4 fold_y + 20 commit rounds)) |
| Default / `ultra` FRI queries (outer STARKs + PCS cert slots) | 40 |
| `low` / `normal` / `high` FRI queries (outer ladder) | 8 / 16 / 32 |

Note: These constraints represent software engineering boundaries for current streaming AIR layouts and do not reflect fundamental cryptographic limits of the underlying zk-STARK protocol. FRI query counts by `security_level` are operational (see §5.1), not calibrated soundness claims.

---

## 10. End-to-End Verification Algorithm

A verifier executes the following deterministic validation pipeline upon receiving a proof artifact:

```
  ┌─────────────────────────────────────────────────────────┐
  │ Step 1: Marker Detection & Protocol Routing             │
  └────────────────────────────┬────────────────────────────┘
                               │
  ┌────────────────────────────▼────────────────────────────┐
  │ Step 2: Public Input (PI) Context Validation            │
  └────────────────────────────┬────────────────────────────┘
                               │
  ┌────────────────────────────▼────────────────────────────┐
  │ Step 3: Core STARK & Verification (v1/v2/v3 Traversal)  │
  └────────────────────────────┬────────────────────────────┘
                               │
  ┌────────────────────────────▼────────────────────────────┐
  │ Step 4: Sampling PRNG & Hash Determinism Check          │
  └────────────────────────────┬────────────────────────────┘
                               │
  ┌────────────────────────────▼────────────────────────────┐
  │ Step 5: Root Seal Registration & Digest Ledger Commit   │
  └─────────────────────────────────────────────────────────┘

```

1. **Marker Detection:** Reads protocol header markers (`_M31_QUANTUM_AIR_V1_`, `_M31_PLONKY3_STARK_V2_`, `_WQC_COMPOSE_V3_`), rejecting legacy or invalid markers.
2. **Public Input Context Binding:** Asserts equality between proof context $\mathsf{PI}$ and dispatch parameters (`circuit_id`, `sub_task_id`, `node_id`, `slice_id`, `output_hash`). When present, checks optional `MSH1` / `SEC1` bindings; Orchestrator `SubTask.security_level` must match any bound `SEC1` value (§5.1).
3. **Core STARK Verification:**
* *v1:* Re-expands execution trace, verifying $\texttt{air\_sum} == 0$ and matching boundary fixed-point constraints.
* *v2:* Reconstructs AIR from execution parameters, validating FRI proofs over Circle PCS with `num_queries` from `security_level` (unitary), alongside attached auxiliary segments.
* *v3:* Evaluates binary tree child hashes and recursively verifies child STARKs (and `AggregationAir` tails if present).
4. **Sampling Determinism Check:** Re-runs deterministic PRNG sampling over committed probability tables, asserting that calculated counts reproduce `output_hash`.
5. **Root Verification & Settlement:** Seals `proof_root_hash` and commits `root.bin` artifacts for network consensus settlement.

---

## 11. Discussion and Future Work

The WQC proof engine implements a scalable D-PoUW framework. By shifting proving overhead—including wide-memory state vector evolution, Number Theoretic Transforms (NTTs), and FRI commitments—to worker nodes, verification costs remain polylogarithmic.

Key research and optimization priorities include:

1. **Proof Footprint Reduction (pre-wrap size KPI signed off):** Idle two-leaf Poseidon compose roots are ≈ **169 KiB** (`173_483` B) under the ≤500 KB pre-wrap gate (host-only Mmcs/FriFold/OOD + Poseidon2 ValMmcs). Keccak-era documented baseline remains ≈ **10.2 MiB**.
2. **SNARK wrap of $\pi_{\text{Root}}$:** Normative wrap statement, thin wrap guarantees, root parity, and on-chain finalize are specified in [`zk-SNARK.md`](zk-SNARK.md). Thin wrap toolchain and thin wrap KPI lock are done. The v2 wrap (§8.5 roots; [`zk-SNARK.md`](zk-SNARK.md) §11) re-runs the v2 root's verifier circuit in Groth16 for SettlementV4 and ran end to end on devnet; remaining for the wrap gate: an external audit, production keys (MPC ceremony, once the audit's fixes are in), and target-L2 gas; the challenger for the settle claims the proof does not bind is in place ([`zk-SNARK.md`](zk-SNARK.md) §11.6). v1 roots have no wrap toward parity (the earlier thick wrap track is withdrawn). Thin wrap is not full on-L2 root validity.
3. **Recursive Protocol Refinements:** Streamlining prove-time witness extraction. The `security_level` → FRI query ladder (§5.1) covers Born / trajectory STARKs and variable-length leaf PCS / RecAgg certificates. Nested Mmcs / FriFold group STARKs default to the outer query count when proven; idle Poseidon host-only paths leave them empty (§5.1).
4. **Extended Zero-Knowledge Limits:** Expanding Born and trajectory zero-knowledge AIR capacity beyond current 16-qubit streaming bounds.
5. **Noise-Aware STARK Constraints:** Formally incorporating stochastic physical noise models (e.g., depolarizing channels and readout error operators) directly into the transition AIR.

---

## Appendix A. Protocol Transcript Markers

| Identifier Constant | Marker Byte String |
| --- | --- |
| `V1_MARKER` | `_M31_QUANTUM_AIR_V1_` |
| `V2_MARKER` | `_M31_PLONKY3_STARK_V2_` |
| `V3_COMPOSE_MARKER` | `_WQC_COMPOSE_V3_` |
| `LEGACY_MARKER` | `_M31_QUANTUM_AIR_STARK_` *(Rejected)* |
| `BORN_LEAF_MARKER` | `_M31_BORN_LEAF_V1_` |
| `TRAJ_LEAF_MARKER` | `_M31_TRAJ_LEAF_V1_` |
| `DIST_MARKER_V1` / `V2` | `_M31_DIST_V1_` / `_M31_DIST_V2_` |
| `BORN_TAIL_MARKER` | `_M31_BORN_TAIL_V1_` |
| `TRAJ_MARKER` | `_M31_TRAJ_V1_` / `_M31_TRAJ_V2_` |
| `TRAJ_STARK_MARKER` | `_M31_TRAJ_STARK_V1_` |
| `AGG_TAIL_MARKER` | `_WQC_AGG_TAIL_V4_` |
| `V4_AGG_INNER_MARKER` | `_WQC_AGG_STARK_V4_` |
| `REC_TAIL_MARKER` (v6) | `_WQC_REC_TAIL_V6_` |
| `V6_REC_AGG_INNER_MARKER` | `_WQC_REC_AGG_V6_` |
| `REC_TAIL_MARKER` (v5, legacy) | `_WQC_REC_TAIL_V5_` |
| `V5_REC_AGG_INNER_MARKER` | `_WQC_REC_AGG_V5_` |
| `CPROOF_MARKER` | `_WQC_CPROOF_V1_` (blake3 key `WQC_CPROOF_V1`, §6.8) |
| Measurement Spec Prefix | `MSH1` |
| Security Level Prefix | `SEC1` |

---

## Appendix B. Normative Binary Wire Layouts

A field written `<name\0>` is UTF-8 followed by one NUL byte. The leading `sub_task_id` of a leaf proof has no NUL: the verifier knows it and reads that many bytes. Multi-byte integers and floats are Little-Endian (LE). A tail is its marker, `<len: u32 LE>`, and `len` bytes of payload.

B.1, B.2, B.4 and B.5 are the layouts of the unitary leaves, embedded-trace (B.1) and Plonky3 (B.2), and of their tails (§2.4, §6.1–§6.3, §7.2–§7.4); B.3, B.6 and B.7 are composition's. A state-vector leaf (§6.4–§6.7) uses none of the leaf layouts: its proof format is `wqc-sv-stark`'s (its README, §6.4), and the result carries it in `stark_proof_b64` ([`p2p-protocols.md`](p2p-protocols.md) §7).
B.8 is the layout of a contraction proof job (§6.8).

### B.1 v1 Unitary Proof Format (Embedded Trace)

```
<sub_task_id>                                  (no NUL)
<_M31_QUANTUM_AIR_V1_>
<circuit_id\0><node_id\0><slice_id\0><output_hash\0>
[optional terminal_statevector_digest\0]
[optional MSH1<measurement_spec_hash>\0]
[optional SEC1<security_level>\0]
<trace_rows: u32 LE>
<trace: f64 LE array of size (trace_rows × 11)>
<air_sum: u32 LE>
<boundary_v0_re: u32 LE><boundary_v0_im: u32 LE>
<boundary_v1_re: u32 LE><boundary_v1_im: u32 LE>
[optional _M31_DIST_V2_ tail (B.4) or _M31_TRAJ_V2_ tail (B.5)]

```

### B.2 v2 Unitary Proof Format (Plonky3 STARK)

```
<sub_task_id>                                  (no NUL)
<_M31_PLONKY3_STARK_V2_>
<circuit_id\0><node_id\0><slice_id\0><output_hash\0>
[optional terminal_statevector_digest\0]
[optional MSH1<measurement_spec_hash>\0]
[optional SEC1<security_level>\0]
<proof_len: u32 LE>
<proof: postcard-encoded p3_uni_stark::Proof>
[optional _M31_DIST_V2_ tail (B.4) or _M31_TRAJ_V2_ tail (B.5)]

```

### B.3 v3 Binary Composition Container

```
<parent_task_id\0>
<_WQC_COMPOSE_V3_>
<compose_label\0>
<manifest_root_hash\0>
<left_child_hash: 32 bytes>
<right_child_hash: 32 bytes>
<left_len: u32 LE><left_child: left_len bytes>
<right_len: u32 LE><right_child: right_len bytes>   (right_len 0xFFFFFFFF: right child = left child, no bytes follow)
[optional _WQC_AGG_TAIL_V4_ tail]
[optional _WQC_REC_TAIL_V6_ tail]

```

### B.4 Distribution Segment Format (v2)

```
<_M31_DIST_V2_>
<len: u32 LE>
payload (len bytes):
  <sample_seed: u64 LE>
  <shots: u64 LE>
  <measurement_spec_hash\0>
  <probability_digest\0>                       (SHA3-256, 64 hex chars)
  <outcome_count: u32 LE>
  for each outcome, keys strictly ascending:
    <outcome_key\0><probability: f64 LE>
  [optional Born binding: the rest of the payload, when any remains:
    <qubit_count: u32 LE>
    <classical_bit_count: u32 LE>
    <measure_count: u32 LE>
    for each measure, in program order: <qubit: u32 LE><cbit: u32 LE>
    <amplitude_count: u32 LE>
    for each amplitude: <re: f64 LE><im: f64 LE>
    <terminal_statevector_digest\0>]
[optional _M31_BORN_TAIL_V1_ <len: u32 LE> <Born STARK transcript>]

```

### B.5 Trajectory Segment Format (v2)

```
<_M31_TRAJ_V2_>
<len: u32 LE>
payload (len bytes):
  <sample_seed: u64 LE>
  <shots: u64 LE>
  <measurement_spec_hash\0>
  <trajectory_digest\0>                        (SHA3-256, 64 hex chars)
  <qubit_count: u32 LE>
  <unitary_link_digest\0>                      (empty when absent)
  <shot_count: u32 LE>
  for each shot:
    <shot_index: u64 LE><shot_seed: u64 LE>
    <final_outcome\0>
    <classical_bit_count: u32 LE><classical_bits: 1 byte each>
    <event_count: u32 LE>
    for each event:
      <gate_index: u32 LE><qubit: u32 LE><cbit: u32 LE>
      <p0: f64 LE><p1: f64 LE>
      <outcome: u8>
      <pre_measure_statevector_digest\0>
  <witness_count: u32 LE>
  for each marginal witness:
    <qubit: u32 LE>
    <reference_p0: f64 LE><reference_p1: f64 LE>
    <amplitude_count: u32 LE>
    for each amplitude: <re: f64 LE><im: f64 LE>
    <pre_measure_statevector_digest\0>
[optional _M31_TRAJ_STARK_V1_ <len: u32 LE> <trajectory STARK bundle>]

```

A segment with no marginal witnesses and no `unitary_link_digest` is written under `_M31_TRAJ_V1_` instead, with `qubit_count`, `unitary_link_digest`, each event's `pre_measure_statevector_digest`, and the witness list left out.

### B.6 Aggregation Tail Format (v4)

```
<_WQC_AGG_TAIL_V4_>
<agg_len: u32 LE>
  <parent_task_id\0>
  <_WQC_AGG_STARK_V4_>
  <compose_label\0>
  <manifest_root_hash\0>
  <left_hash: 32 bytes><right_hash: 32 bytes>
  <proof_len: u32 LE>
  <proof: postcard-encoded p3_uni_stark::Proof>

```

### B.7 Recursive Aggregation STARK Format (v6)

```
<_WQC_REC_TAIL_V6_>
<rec_len: u32 LE>
  <parent_task_id\0>
  <_WQC_REC_AGG_V6_>
  <compose_label\0>
  <manifest_root_hash\0>
  <left_hash: 32 bytes><right_hash: 32 bytes>
  <left_stark_digest: 32 bytes><right_stark_digest: 32 bytes>
  <left_kind: u8><right_kind: u8>
  <left_side_bundle> <right_side_bundle>
  <proof_len: u32 LE>
  <proof: postcard-encoded RecursiveAggregationAir>

```

### B.8 Contraction Proof Job Format (v1)

```
<sub_task_id>                                  (no NUL)
<_WQC_CPROOF_V1_>
<task_id\0><slice_id\0>
<proof_tree_hash: 32 bytes>                    (blake3 of the dispatched proof tree)
<m: u16 LE><j_first: u16 LE><j_count: u16 LE>  (primes j_first .. j_first + j_count − 1, 0-based;
                                                j_count ≥ 1, j_first + j_count ≤ m)
for each prime, in order, and each map, +ι then −ι:
  <root: u32 LE>                               (the claimed root residue)
  for each join, from the root down (descending node index of the proof tree):
    for each shared leg, in the order the proof tree lists it:
      <g0: 5 × u32 LE><g2: 5 × u32 LE>         (the round polynomial at 0 and 2; g1 = claim − g0)
    <a: 5 × u32 LE><b: 5 × u32 LE>             (the children's claimed values, a·b = final claim)
```

An element of $\mathbb{F}_{p^5}$ is its five coefficients, lowest first, each below $p$. A job whose length differs from what its proof tree implies is refused.

---

## Appendix C. Execution Trace AIR Reference

### C.1 Primary Execution Trace Columns

| Column Index | Field Name | Description |
| --- | --- | --- |
| 0 | `gate_id` | Operation opcode (§6.2). |
| 1 | `ctrl_active` | Primary control activation (`0.0` or `1.0`). |
| 2 | `ctrl_active_2` | Secondary control for CCNOT. |
| 3 | `p_cos` | Rotation parameter cosine. |
| 4 | `p_sin` | Rotation parameter sine. |
| 5 | `v0_re` | Target-qubit $\vert{}0\rangle$ amplitude (real). |
| 6 | `v0_im` | Target-qubit $\vert{}0\rangle$ amplitude (imaginary). |
| 7 | `v1_re` | Target-qubit $\vert{}1\rangle$ amplitude (real). |
| 8 | `v1_im` | Target-qubit $\vert{}1\rangle$ amplitude (imaginary). |
| 9 | `target_qubit` | Logical wire index for columns 5–8. |
| 10 | `transition_link` | `1.0` if the next row continues the same target wire. |

### C.2 Expanded AIR Column Layout

`wqc-stark-core` expands each 11-column trace row into $\texttt{AIR\_WIDTH} = 21$ columns:

| AIR Col | Source | Description |
| --- | --- | --- |
| 0 | trace col 0 | `gate_id` |
| 1–10 | `gate_id` expansion | One-hot selectors (`X`, `Y`, `Z`, `H`, `S`, `T`, `CNOT`, `CZ`, `CCNOT`, `ROT`) |
| 11–12 | trace cols 1–2 | `ctrl_active`, `ctrl_active_2` |
| 13–14 | trace cols 3–4 | `p_cos`, `p_sin` |
| 15–18 | trace cols 5–8 | `v0_re`, `v0_im`, `v1_re`, `v1_im` |
| 19 | trace col 9 | `target_qubit` |
| 20 | trace col 10 | `transition_link` |

Selector index for gate id $g$: $1..=6 \to g-1$; CNOT ($7$) $\to 6$; CZ ($8$) $\to 7$; CCNOT ($9$) $\to 8$; RX/RY/RZ ($10..=12$) $\to 9$. Padding ($g = 0$) activates no selector.

---

## References

1. World Quantum Computer Whitepaper v0.6, §3.3–3.5 — Recursive Aggregation, Polymorphic Outputs, and SNARK Wrap.
2. Polygon Plonky3 Architecture — Uni-STARK Engine, Circle PCS, and FRI over Mersenne31.
3. Eli Ben-Sasson, Iddo Bentov, Ynon Horesh, and Michael Riabzev. *Scalable, transparent, and post-quantum secure computational integrity* (STARK Foundations).
4. WQC [`zk-SNARK.md`](zk-SNARK.md) — SNARK wrap of $\pi_{\text{Root}}$ for L2 settlement.
