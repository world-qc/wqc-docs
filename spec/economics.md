# WQC D-PoUW economics

- **Status:** Draft
- **Tier:** A (canonical protocol spec)
- **Audience:** Protocol designers, contract authors, and implementers who need the normative fee and settlement rules
- **Related:** [`architecture.md`](architecture.md), [`architecture-current.md`](architecture-current.md), [`zk-SNARK.md`](zk-SNARK.md), [`../whitepaper/WHITEPAPER_0.6_en.md`](../whitepaper/WHITEPAPER_0.6_en.md)

This document is the **normative** economics specification: units, gas, reward splits, escrow, economics receipts, and on-chain settlement. It does not define Redis keys, environment variables, or HTTP paths — those live in [`architecture-current.md`](architecture-current.md) §4.

The Mining Pool's release rate and reward rules are in §6. The foundation allocation narrative and vesting story remain in the whitepaper. A dedicated `/tokenomics` package (fair-launch ops, vesting contract surface) may still be added later; it must not contradict this file.

---

## 1. Token units

| Unit | Symbol | Scale | Usage |
| --- | --- | --- | --- |
| **WQC** | \$WQC | $10^{0}$ | Human-facing token (max supply **210,000,000 WQC**) |
| **Shannon** | sWQC | $10^{-9}$ WQC | **BaseFee** — price per gas unit |
| **Planck** | pWQC | $10^{-18}$ WQC | All ledger and settlement integers |

All fee, reward, burn, and escrow amounts are **Planck integers**. No floating-point settlement math.

---

## 2. Billing unit and gas

The atomic billing unit is one **sub-task** (one slice execution + one leaf STARK, except on an unproved slice, §2.1). An exact-tree scalar slice is the full parent register ([`contraction-tree.md`](contraction-tree.md)). Every other slice is a compact register.

```
Gas_quantum = α·VRAM_MiB + β·GateCount + γ·TraceRows + SampleCost + ObservableCost
                                              (v1 leaf, exact tree, MPS)
Gas_quantum = α·VRAM_MiB + γ·TraceRows_v2 + SampleCost + ObservableCost
                                              (v2 leaf)
TraceRows_v2 = ⌈(20480 + W + ⌈5 · 2^n / 4⌉) / 128⌉
fri_bps     = tier table (below): low 5000, normal 10000, high 20000, ultra 25000
TotalFee    = Gas_quantum × BaseFee × 10^9 × fri_bps / 10000
              (pWQC; BaseFee in sWQC / gas; normal tier is fri_bps = 10000)
R_compute   = TotalFee × 40 / 100 / required_votes
                                              (pWQC, per quorum majority node)
            = TotalFee × 80 / 100 / required_votes
                                              (v2 leaf)
R_pcs       = TotalFee × 40 / 100             (pWQC, once per slice PCS delivery)
            = 0                               (v2 leaf: no PCS delivery)
R_net       = required_votes × R_compute + R_pcs
                                              (80%, worker budget)
Burn        = TotalFee − R_net                (pWQC: 20%, and what the divisions leave)
```

An unproved slice (§2.1) is a sub-task with no leaf STARK. It pays `R_compute` and `Burn` as above, and its `R_pcs` is neither paid nor charged, so `Burn` stays what it is on a proved slice.

A v2 (sv-stark) leaf has no PCS delivery. Every majority node proves the leaf, its vote carries that proof and is verified with it, and the composer builds the root on one of those proofs ([`zk-STARK.md`](zk-STARK.md) §8.5): no node delivers anything after the vote. So the 40% that pays the PCS delivery of a v1 leaf goes to the majority with the compute part, 80% in all, and `Burn` stays 20%. A v2 leaf costs the client its `TotalFee` as any other proved slice.

| Symbol | Meaning | Normative source |
| --- | --- | --- |
| `VRAM_MiB` | Peak workspace size | Scalar with an exact tree ([`contraction-tree.md`](contraction-tree.md)): $\lceil \mathrm{peak\_bytes} / 2^{20} \rceil$. Other scalar (`statevector_scalar`, or an empty `output_mode`) with no tree: $\lceil N \chi^{2} \times 32 / 2^{20} \rceil$ with $\chi = \min(\mathrm{task}, 128)$ (task χ 0 means 128). `sample_counts` and `expectation`: $\lceil 2^{q} \times 16 / 2^{20} \rceil$ for compact width $q$. A v2 leaf, in every output mode: $\lceil 2^{n} \times 16 / 2^{20} \rceil$, its dense state |
| `GateCount` | Pruned gate list length | Length of the dispatched circuit. Not charged on a v2 leaf: `W` counts its gates |
| `TraceRows` | STARK execution trace rows | $\max(4, \mathrm{GateCount}+1)$ of the dispatched sub-task. A worker's work report is not signed or bound by its proof: it is an observation and sets no fee, reward or slash |
| `TraceRows_v2` | A v2 leaf's proving work, in trace rows | $\lceil (20480 + W + \lceil 5 \cdot 2^{n} / 4 \rceil) / 128 \rceil$. `W` is the leaf's gate rows (`sv_leaf_rows`, the tail's on a cut circuit) and `n` its qubits with ancillas (`sv_leaf_qubits`), both from the orchestrator's plan of the dispatched sub-task, never from a worker. A sub-task stored without `sv_leaf_qubits` takes `n` = its register, at most 16 |
| `SampleCost` | Shots drawn | $\lfloor \mathrm{shots} / 1024 \rfloor$ of the dispatched sub-task; 0 without shots. No coefficient (fixed at 1) |
| `ObservableCost` | Pauli terms evaluated | $\lfloor \mathrm{terms} / 64 \rfloor$, counting the Pauli terms of all the sub-task's observables; 0 without observables. No coefficient (fixed at 1) |
| `BaseFee` | WQC per gas, stored as sWQC | Locked per parent task at submit; may adjust globally between tasks |
| `fri_bps` | TotalFee scale vs `normal`, per tier | `low` 5000, `normal` 10000, `high` 20000, `ultra` / empty / unknown 25000 |

`fri_bps` prices prove and verify work. It is a table per tier, not a function of a proof system's query count: the fee is quoted before a sub-task is sent as a v1 or a v2 leaf, and the two ladders differ (v1 8 / 16 / 32 / 40 queries, sv-stark v2 22 / 32 / 37 / 42; [`zk-STARK.md`](zk-STARK.md) §5.1). `low` uses `required_votes = 1` and is limited to tasks whose result is bound without votes ([`zk-STARK.md`](zk-STARK.md) §5.1). Quorum size (`low` 1, `normal` and `high` 2, `ultra` 3) does not change what a client pays: the majority nodes share the compute part (40%, 80% on a v2 leaf) equally, so a sub-task costs its `TotalFee` at every tier, and `fri_bps` alone prices the tier (`high` = 2× `normal`). Quote and settlement apply the same `fri_bps` to `TotalFee` before the 40/40/20 split (80/0/20 on a v2 leaf). Integer division is in Planck.

VRAM is measured in **MiB**, not KiB, so default coefficients keep per-slice rewards compatible with the 210M supply.

Default coefficient intent: $\alpha = \beta = \gamma = 1$. Implementations may expose overrides; changing defaults is a Tier A substantive change.

**Why a v2 leaf is priced by its rows.** A v2 (sv-stark) leaf's proof costs far more than its gates suggest, and does not grow with its depth once only the tail is proved ([`zk-STARK.md`](zk-STARK.md) §6.4). On the testnet miners (2026-12-28, up to 17 qubits, the widest that fit), one leaf took about 2.0 s + 9.5·10⁻⁵ s per gate row + 1.2·10⁻⁴ s per basis state to prove, whatever its output mode and depth. `TraceRows_v2` counts that time in gate rows: 20480 rows for the 2 s, `W`, and 5/4 of a row per basis state, 128 rows to a trace row, about 80 gas per second of proving. Its gates are in `W`, so `GateCount` is not added. Before `SampleCost` and `ObservableCost`, a leaf on 8 qubits of depth 8 costs 222 gas, one on 17 qubits 2466, and one on 14 qubits 1345 whatever its depth.

**Contraction proof jobs.** A network tree within the proof line ([`zk-STARK.md`](zk-STARK.md) §6.8) adds proof jobs to its slices. A job is a sub-task of its own: one slice and `j_count` primes, each under two maps. It is priced by its proving work and pays the node whose proof verifies:

```
Gas_cproof     = ⌈ 2 · j_count · (T_above + ⌈F_above / 128⌉) / 2^20 ⌉
TotalFee_cproof = Gas_cproof × BaseFee × 10^9      (pWQC; fri_bps fixed at 10000)
R_cproof       = TotalFee_cproof × 80 / 100        (pWQC, once, to the job's prover)
Burn_cproof    = TotalFee_cproof − R_cproof        (20%)
```

`T_above` and `F_above` are the entries read and written and the multiply-adds of one contraction pass of the proof tree above its leaf cut, from the orchestrator's plan of the dispatched job, never from a worker. Building the merged leaves is done once a job, not once a chain, and is not charged. A pass over $\mathbb{F}_p$ takes about $8.6\,T + 0.068\,F$ ns on one x86 thread, and the sumchecks add about half of that. Against that model the formula counts about 74 gas per second of proving, and about 83 against the measured slice of §7. That is close to `TraceRows_v2`'s 80. `fri_bps` does not apply. A contraction proof's soundness ($\varepsilon \le 2^{-64}$ a task, [`zk-STARK.md`](zk-STARK.md) §6.8) does not follow the tier's query ladder, so a job costs the same at every tier. A job has no vote, no PCS delivery and no straggler bonus. One whose proof fails verification is slashed (§2.1). Either that or a timeout dispatches the job again, up to 3 attempts in all, and the replacement is paid from the same escrow.

A proved slice whose locked quorum result is more than one step off its canonical value, on the grid its votes were compared on ([`zk-STARK.md`](zk-STARK.md) §6.8), has its majority's `R_compute` burned rather than paid, at the task's settlement. Nobody is slashed for it: no a priori bound ties the `f64` contraction to the canonical value. A slice whose proofs do not all verify keeps its locked result in the task's sum. Its majority is paid as today, the task's verified jobs are paid, and the rest of the proof escrow is refunded (§3.1).

### 2.1 Roles paid from `TotalFee`

| Role | Count | Earns |
| --- | --- | --- |
| **Quorum majority** | `required_votes` | `R_compute` each, an equal share of the 40% compute part (80% on a v2 leaf) |
| **PCS delivery** | exactly one successful delivery per proved slice; none on a v2 leaf | `R_pcs` once |
| **Burn reserve** | per slice | `Burn` (may fund stragglers; remainder burned) |
| **Contraction prover** | one per proof job whose proof verifies ([`zk-STARK.md`](zk-STARK.md) §6.8) | `R_cproof` once |

PCS delivery may be: the nominated leaf-proof winner, an open-call spill builder, or a composer-operator fallback when the swarm does not deliver. Prebuilt PCS is paid once; composer fallback is not double-paid.

Every slice is proved except, in a network tree whose `k` edges are sliced ([`contraction-tree.md`](contraction-tree.md) §3.3), the `2^k − 1` slices that give a sliced edge the value 1. The leaf STARK proves the whole circuit whatever the slice, so the all-zero slice alone carries it ([`contraction-tree.md`](contraction-tree.md) §7), and quorum alone stands behind the others. Such an unproved slice has no PCS delivery: it pays `R_compute` to its majority and reserves `Burn`, which together are 60% of its `TotalFee`, and its `R_pcs` part is not charged.

| Kind | Payout | Burn interaction |
| --- | --- | --- |
| Quorum majority | `R_compute` | 20% reserved; settled at task finalize |
| PCS delivery | `R_pcs` (none on a v2 leaf) | none |
| Straggler (correct late result) | 5% of the slice's canonical `R_compute` (of the 80% part on a v2 leaf) | paid from deferred burn |
| Slash | the slashed operator's balance loses up to the sub-task's `TotalFee`, and its stake reserved for the assignment is forfeited. On mainnet rewards are paid out and no balance is kept, so both come from stake: the assignment's reservation first, then up to `TotalFee` of free stake and then of a pending withdrawal, never another assignment's reservation; a shortfall is not carried as a debt (§6.7, Staking path) | everything confiscated is burned |

Every amount in this table is computed from the dispatched sub-task (§2), never from a worker's report. A reward or slash on a sub-task goes to the operator whose stake was reserved when it was dispatched, whatever operator the worker's later bids name (§4). A spot check ([`architecture.md`](architecture.md) §5) is the orchestrator's own recomputation of a dispatched slice: it pays no reward and holds no share of the escrow. A node whose vote is off the reference is slashed (row above) and banned, and its vote is not counted. Straggler bonuses use the **canonical** slice `R_compute`. Effective burn may be **below 20%** when stragglers are paid from the reserve; the client is still charged the 20% portion exactly once (as payout or burn).

### 2.2 Accrual vs chain settlement

Off-chain ledgers (testnet Redis) may **accrue** rewards at quorum / PCS / straggler time for operator UX. That accrual is an implementation detail.

**Normative on-chain settlement** finalizes a parent task in **one atomic settlement** after the economics receipt is determined (see §5). Partial on-chain transfers per slice are not required.

---

## 3. Escrow and BaseFee

1. Client obtains a quote from compact-register bounds and current BaseFee.
2. At submit, escrow is locked and **BaseFee for that task is fixed**.
3. Global BaseFee may move with queue depth between tasks (supply/demand signal).
4. After work completes (and any straggler grace), burns settle and unused escrow is refunded.
5. Every payment is taken from the task's escrow and is no more than what the escrow still holds. A payment the escrow cannot cover is not made, or is made only up to what the escrow holds; it is never funded from elsewhere.

### 3.1 Quote bound

```
estimated_slices = 1, or 2^k for a network tree with k sliced edges
                   (2^30, and rejected, for a scalar that cannot run as one leaf or a sliced tree)
TotalFee         = Gas_quantum × BaseFee × 10^9 × fri_bps / 10000
per_slice        = TotalFee                (40% compute, shared by the votes + 40% R_pcs + 20% burn;
                                            a v2 leaf: 80% compute + 20% burn)
per_unproved     = per_slice − R_pcs        (60%: a slice that carries no proof, §2.1;
                                            only a v1 slice, never a v2 leaf, so R_pcs is 40%)
escrow           = (per_slice + (estimated_slices − 1) × per_unproved) × safety_factor
```

`safety_factor` is at least 1. With one slice the escrow is `per_slice × safety_factor`. A sliced tree's slices all have the same tree and the same `Gas_quantum`, and only one of them is proved (§2.1), so the bound is that slice in full and every other slice at 60%: `per_slice × (1 + 0.6 × (2^k − 1)) × safety_factor`, up to Planck rounding.

A task whose tree is within the proof line at quote ([`zk-STARK.md`](zk-STARK.md) §6.8) adds its proof jobs, planned at quote as they would be dispatched:

```
escrow_cproof    = Σ over every slice's proof jobs of TotalFee_cproof × safety_factor
```

Each slice of a sliced tree has its own merged leaves, so its jobs are planned on its own sliced network. A task outside the line adds nothing. Escrow for a job that is never verified is refunded: none was dispatched (no node with bit 18 before the task's window ends), or it ran out of attempts. Proof jobs are split by the rule of [`zk-STARK.md`](zk-STARK.md) §6.8, so the quote and the dispatch plan the same jobs.

Escrow holds nothing for spot checks, which the orchestrator computes itself (§2.1).

Slicing fixes only wires no gate touches, each with its `0` branch, so every task is one leaf ([`mps-scalar.md`](mps-scalar.md) §4) and `estimated_slices` is 1. The exception is a scalar whose network fits only with `k` edges sliced and whose state tree does not fit ([`contraction-tree.md`](contraction-tree.md) §3.3): its `2^k` slices contract parts of the network whose amplitudes sum to the task's, `estimated_slices` is `2^k` (at most 256), and `VRAM_MiB` is one slice's peak. A test switch can also slice a tree that fits ([`contraction-tree.md`](contraction-tree.md) §3.3); it is quoted the same way. For `sample_counts` and `expectation` the leaf is priced at a compact width of at most 26 qubits (the slice scheduler's dense width, implementation default). A scalar task (`statevector_scalar`, or empty `output_mode`) is priced at a stand-in width of 2048 qubits (one χ=128 MPS in 1 GiB) when no circuit is given. With a circuit whose exact tree (state or network) fits unsliced, `estimated_slices` is 1 and `VRAM_MiB` is the tree peak ([`contraction-tree.md`](contraction-tree.md)); that quote is not saturated, including when the MPS rules would reject the circuit. Otherwise, with a circuit, `estimated_slices` follows the MPS rules of [`mps-scalar.md`](mps-scalar.md) §§4–5, and is 1 or a rejection. On the MPS path, and only on it, the node is given the parent site order: fixed qubits are removed and the survivors are packed into the compact register. It does not recompute a new order on the pruned circuit. A tree dispatch leaves `mps_site_order` empty. A cut crossed by w two-qubit gates, with m sites on its smaller side, has width `2^min(w, m)`. A one-site side stays at width 2 however many gates touch that qubit. The estimate is 1 when the wires a gate touches fit in 2048 qubits and every cut is within χ=128, for example a nearest-neighbor chain, or when the register fits and a time split keeps both halves under the overlap budget (χ≤16, or ≤8 with swap margin). Otherwise it is 2^30, and the quote or submit is rejected; fixing a touched wire would drop its gates, and fixing an idle wire does not narrow a cut. The estimate also refuses more than 100000 gates or 4096 qubits, and reports 2^30. The quote gate and qubit check applies to every output mode. Stragglers do not increase the escrow bound; they draw from deferred burn.

---

## 4. Identities (economic)

| Identity | Role |
| --- | --- |
| **peer_id / node_id** | libp2p transport and STARK public-input binding |
| **operator** | Economic subject (Ed25519 key; testnet often derived from a Node Key `nk_…`) |
| **operator_id** | `sha256(operator Ed25519 pubkey)` — off-chain ledger key on testnet |
| **payout address** | EVM `0x` address that receives on-chain rewards |

A worker's peer is bound to the operator of its last bid that passed both the operator signature and the stake check; a refused bid does not move it. Each assignment records the operator whose stake it reserved, and the assignment's release, forfeit, reward and slash use that operator.

Testnet may keep balances under `operator_id` without a chain address. Mainnet payouts require a registered **payout address**.

**Payout registration (mainnet):** the operator Ed25519 key signs a binding of the payout address (and chain id / nonce). The orchestrator (Phase 3) stores the binding and uses it when building the settlement payout list. An on-chain registry is optional later; Phase 3 does not require PeerID bytes on-chain if settle calldata already lists `0x` recipients.

**Operator keys (mainnet):** an operator public key is accepted only if its encoding is canonical (its y below 2^255 − 19, and its sign bit 0 when x = 0) and it is not of small order (eight times the point is not the identity). Signatures for a small-order key can be forged without its private key. Go's `crypto/ed25519` accepts both kinds, so this is a check of its own, besides the signature. The orchestrator refuses other keys whenever it stores an operator key (the payout binding, a bid's key), and every on-chain check of an operator signature (the bond's exit, the `StakeVault` withdrawal, §6.7) refuses them too. An operator key that the orchestrator accepted can therefore always withdraw its stake.

---

## 5. Settlement lifecycle

Testnet may **accrue** the fee, escrow, and ledger rules from §§2–4 off-chain. Mainnet adds **atomic on-chain settlement** (§5.2) after an economics receipt (§5.1). The rules are the same; only the settlement layer changes.

### 5.1 Economics receipt

After finalize, an economics receipt commits to escrow locked / debited / refunded, burns, rewards, per-slice breakdown, and the **payees** (each rewarded operator once, with its total reward, ordered by `operator_id`), hashed (SHA3-256) separately from the compute manifest. The receipt is published with its `receipt_hash` field empty, and the hash is over exactly the published bytes, so a checker hashes the file as downloaded. With on-chain settlement each payee carries its payout binding on the settle chain as it is at finalize (address, nonce, the operator's public key and signature), and settlement pays exactly the payees at those addresses; a later change of address does not apply to the task. The reward of an operator without a binding at finalize is refunded to the client: that operator is not a payee, and the receipt lists it with its amount (`unbound_payees`) and the total (`unbound_refund_pwqc`, included in the refund). The hash is what settlement references. An open task's receipt also lists, per payee, the bond withheld, and its settlement carries the bond credits (§6.5).

### 5.2 On-chain settlement (decided)

Phase 3 keeps a **single orchestrator** for routing. Settlement moves on-chain as follows:

1. **Atomic finalize.** After off-chain work and the economics receipt, one settlement transaction (or one logical settlement action) applies: verify commitment, pay recipients, burn, refund remainder. No mandatory per-slice on-chain debits.
2. **Optimistic root commitment.** The chain stores `task_id`, `root_hash`, `manifest_digest` / receipt commitment, and the payout vector. Full in-EVM verification of $\pi_{\text{Root}}$ is **out of scope for the initial on-chain design** (current root artifacts are multi-MiB). A challenge window allows dispute via re-verification with the off-chain verifier; unresolved fraud proofs escalate per governance.
3. **SNARK-wrap validity path.** Mainnet validity finalize verifies a succinct Groth16 wrap $\pi_{\text{snark}}$ of $\pi_{\text{Root}}$ (thin wrap as an intermediate statement; the v2 wrap re-runs the v2 root's verifier). Normative wrap protocol: [`zk-SNARK.md`](zk-SNARK.md).
4. **Signed payout registration.** Operators bind an `0x` payout address with an Ed25519 signature before they can receive on-chain rewards. The orchestrator publishes each binding with the operator's public key and signature, so anyone can check that a settled payout address is the operator's own.
5. **Relayer.** Phase 3 may use the orchestrator (or a designated relayer) to submit settle transactions. Permissionless settle using the same commitments is a compatible extension.

Settlement has hard deadlines for `settle`, challenge resolution and finalize, for client tasks too: a correct result settled or finalized after them is not paid, and the escrow is returned (§6.5). Escrow lock / client deposit UX, token contract, burn address, and challenge duration are deployment parameters; they must preserve Planck integer accounting and the split intent above (40/40/20, 80/0/20 on a v2 leaf).

Out of scope for on-chain settlement: DHT multi-orchestrator, replacing libp2p PeerID with an EVM address, or requiring testnet to issue `0x` balances before mainnet.

---

## 6. Mining Pool

The Mining Pool holds 85% of the supply (178,500,000 WQC) and releases it only as payment for open tasks: tasks the protocol itself issues, whose results are published (whitepaper §4.1.3). This section defines the release rate, the price the Pool pays, how open tasks are chosen and scheduled, and how workers take open tasks before they hold any stake. All amounts are Planck integers (§1). Values marked *provisional* or *open* in §6.9 are to be set before mainnet, most of them from devnet measurements.

### 6.1 Issuance

The whole supply is issued at genesis: 178,500,000 WQC to the `MiningPool` contract and 31,500,000 WQC to the `FoundationVesting` contract. The token has no mint and no `burn()` after genesis, so `totalSupply()` stays 210,000,000 WQC and burned tokens can never be issued again. Burning is a transfer to the burn address only.

Circulating supply is read from a separate view, not from the token:

```
circulating = 210M − balance(MiningPool) − balance(FoundationVesting)
                   − balance(burnAddress) − balance(settlement) − balance(bond contract)
                   − balance(StakeVault)
```

`balance(settlement)` is the escrow still locked in settlement, for client and open tasks alike. `balance(bond contract)` is the bonds (§6.7) held on chain. `balance(StakeVault)` is the stake (§6.7, Staking path), pending withdrawals included.

### 6.2 Release rate

```
releasable(t) = POOL × (1 − 2^(−t / 4 years))        (0 for t < 0; POOL = 178,500,000 WQC in Planck)
dayCap(d)     = 2 × (releasable(start(d) + 1 day) − releasable(start(d)))
committed     = paid + outstanding
```

- `releasable` is the exponential with a 4-year half-life: half the Pool by year 4, 75% by year 8. The contract evaluates it from a table published before deployment and rounds down. The table has 1201 monthly points (a month is 365.25 / 12 days), for 100 years, with linear interpolation between them. Interpolation lies below the curve, so within the table it never exceeds it. From 100 years on, `releasable = POOL` and grows no more, so `dayCap` is 0 from that day and no further lock is possible. The 2^−25 of the Pool (about 5.3 WQC) that the curve still holds back at 100 years is never released, like any part of a late tail.
- `outstanding` is open-task escrow locked and not yet settled. `paid` is what settled open tasks paid out, net of refunds (§6.5).
- Day d runs from `start(d) = GENESIS + d × 1 day` to the next day's start, not a rolling 24 hours. `lockedOn[d]` is the escrow locked by open tasks on day d.
- A lock of `amount` in epoch e on day d is accepted only if `committed + amount ≤ releasable(now)`, `lockedOn[d] + amount ≤ dayCap(d)` and `lockedIn[e] + amount ≤ B_e` (§6.3), where `lockedIn[e]` is the escrow locked by open tasks in epoch e. `lockedIn[e]` and `lockedOn[d]` start at 0 and only grow. Refunds lower `committed` (§6.5) and so raise later budgets; they reopen neither `lockedIn[e]` nor `lockedOn[d]`.
- The day cap limits catch-up: an amount not released on time is released at no more than one extra day's rate per day, and part of a late tail may never be released. The Pool does not stream tokens on a timer: every release pays for an open task.

### 6.3 Price and count

At the start of each epoch e (one day, *provisional*), the relayer (§6.5) posts `G_raw,e` (the verified capacity, in gas per epoch), `idle_e` and `BaseFee_start,e`, and the contract fixes:

```
B_e        = max(0, min(releasable(t_e) − committed, dayCap(day_e) − lockedOn[day_e]))   (budget, pWQC)
G_ref,e    = max(G_raw,e, G_min)                                          (unweighted gas)
P_e        = ⌊B_e × 10000 / (G_ref,e × 5000)⌋                            (posted price, pWQC / gas)
```

The contract computes `B_e`, `G_ref,e`, `P_e` and `count_e(f)` itself. `G_raw,e`, `idle_e` and `BaseFee_start,e` are the relayer's figures (§6.8). `G_min` is positive, so `G_ref,e` is never 0.

- `G_ref` is the network's **verified** capacity: capacity that operators advertise and that the orchestrator has confirmed by measuring the open tasks they complete (Verification, below). Unconfirmed capacity is not counted, and false advertisement is penalized. `G_ref` is not completed gas and not idle capacity: completed gas would raise the price when miners withhold work or demand is low, and idle capacity would make the price diverge early. Open tasks are not counted in it. `G_min` sets the genesis price, before any capacity is verified.

**Verification.** What a node advertises is its bids: the capability of every valid bid, signed by its node key, so it cannot later deny it. What the orchestrator confirms is how fast the node finishes the work it advertised.
- A node's speed `r_n(t)` (gas / s) is the median of its last `K` samples accepted before t. A sample is an open task dispatched to the node whose result was accepted (it matched the reference and its proof verified): `gas_f / (accepted − dispatched)`. A timeout, a failure or a result off the reference is not a sample; each is penalized by the rules that already apply to it. With fewer than `K_min` samples, or none within `T_rate` before t, `r_n(t) = 0`. Times are the orchestrator's, in milliseconds: a sample is `⌊gas_f × 1000 / (accepted − dispatched)⌋` gas / s, with the time at least 1 ms, the dispatch time taken just before the task is sent, and the median of an even number of samples is the lower of the two middle ones.
- An open task goes only to an idle node (§6.6), and never to a node already running one, so the time from dispatch is the time of the computation. Which node receives an open task is decided by bid selection, so a node cannot tell a measured task from any other. There is no separate benchmark.
- `G_raw,e+1 = Σ_n r_n(start(e+1)) × present_n(e)`, where `present_n(e)` is the seconds of epoch e in which node n was present (§6.6, Presence), rounded down to whole seconds. `r_n` is fixed at `start(e+1)`; samples accepted later belong to the next record. Completed gas is not used, so withholding output does not lower `G_ref`.
- The direction is conservative: a node that has received no open task counts 0, so while `count_e` is small `G_raw` is below the network's true capacity and `P_e` stays high. Capacity that is not confirmed is not counted.
- False advertisement: a node that advertises more than it has receives work that does not fit, and fails it or times out, which is penalized as any failure is. A node that advertises less is counted by the refusal rule once its record is larger (§6.6), and one that never advertises a larger capability receives no open task of a larger family (§6.4). Speed is not advertised, so it cannot be overstated; a node that runs slowly lowers only its own `r_n`.
- One machine run under many node ids is measured once per id, and can inflate `G_raw` when its open tasks do not overlap. That lowers `P_e` for everyone. It is not bounded yet: the record publishes every node's `r_n`, `present_n` and operator (§6.6), and the bootstrap records measure it.
- With several families, `r_n` takes the samples of every family together, as one list of the last `K`: each sample is already gas per second over its own task (`gas_f / (accepted − dispatched)`), so a sample of a large family counts as one sample, like one of a small family. A family's speed per gas may differ from another's; a node is then measured on the mix of families it receives, and one that receives only the smallest family on that family. The record keeps each sample's family. Keeping a median per family instead would need `K_min` samples of each family a node receives before it counts, and would leave a node that never receives a larger family measured on nothing else, as it is now.
- An open task's escrow is weighted by `5000 / 10000`, the `low` tier's `fri_bps` (§2), so 1 gas paid at `P_e` costs `P_e / 2`. Dividing by `G_ref × 5000 / 10000` makes a full epoch of `G_ref` at `P_e` cost at most `B_e`. The two floors leave the rest unspent: `P_e` loses less than `G_ref / 2` pWQC, and each task's `amount` less than 1 pWQC. The effective price `q_e = B_e / G_ref` (pWQC / gas; `P_e = ⌊2 q_e⌋`) is the figure to compare with a client's normal-tier `BaseFee × 10^9`.
- If `P_e` is 0, every `count_e(f)` is 0 and `lockOpenTask` refuses every task of the epoch. That budget is not added to later days beyond the day cap.

An open task is paid at

```
p_pay  = max(P_e, min(BaseFee_dispatch × 10^9, FEE_CAP))                (pWQC / gas)
amount = ⌊gas_f × p_pay × 5000 / 10000⌋                                  (open-task escrow, pWQC)
```

- `gas_f` is the `Gas_quantum` (§2) of the task's family f, fixed in the family list (§6.4).
- `BaseFee_dispatch` is the global BaseFee (sWQC / gas, §3) when the open task is dispatched. Below `FEE_CAP`, the Pool never pays less than a client would pay for the same task at `low`. Clients pay the market BaseFee as before: the Pool puts no floor under it.
- `FEE_CAP` (pWQC / gas) is a contract value that bounds the BaseFee the relayer can claim. While the market is above `FEE_CAP` and `P_e` is below the market, the Pool pays less than the market, and open tasks are not taken. Governance updates `FEE_CAP`, with effect no earlier than one epoch after the change is announced, and raises it with the orchestrator's BaseFee ceiling.
- An open task whose `amount` is 0, or whose v2 leaf split (§2, 80/0/20) leaves its compute share or its burn at 0, is not issued.
- Open tasks are not counted in the queue that adjusts BaseFee (§3, step 3). Otherwise the Pool's own tasks would raise the BaseFee it then pays.

**Count.** At the start of epoch e the contract computes, for each family f of the epoch's list:

```
p_est      = max(P_e, min(BaseFee_start,e × 10^9, FEE_CAP))              (BaseFee_start,e: sWQC / gas, posted)
gas_max,e  = min(idle_e, ⌊B_e × 10000 / (p_est × 5000)⌋)                  (gas)
count_e(f) = ⌊w_f × gas_max,e / (gas_f × Σ w)⌋
```

- `idle_e` is the orchestrator's estimate of the capacity that client tasks will leave idle in epoch e, from the client queue and the nodes. `w_f` is family f's weight in the family list.
- If `P_e = 0`, every `count_e(f)` is 0 and the formula is not evaluated. Otherwise `p_est ≥ P_e > 0`.
- `Σ w` is the sum of `w_f` over the epoch's family list. The list requires `gas_f > 0`, `w_f ≥ 0` and `Σ w > 0`.
- The contract computes `count_e(f)` from the posted `idle_e` and `BaseFee_start,e`, which rest on the orchestrator (§6.8). `lockOpenTask` accepts only tasks of the current epoch with `index < count_e(f)`. Because BaseFee moves within the epoch, the count is only an upper bound. The lock checks of §6.2 are what bind.

### 6.4 Open tasks

- **Families.** Open tasks come from published families of research and benchmark circuits. A family fixes the circuit's shape (qubits, gate count, output mode, shots and observables), so every task of the family has the same `Gas_quantum`, `gas_f`. The family list gives, for each family, its id f (a `uint32` that is never reused), generator, `gas_f` and weight `w_f`. It is published in this repository. On chain, the `MiningPool` stores each family's `gas_f`, `w_f` and generator hash, and the hash of the whole list. Governance (the Foundation) changes the list. A new list is stored with the epoch at which it takes effect, at least one epoch after it is announced. Choosing a family chooses what is computed, never who is paid.
- **Families by size.** A family's shape fixes what a node needs to run it: qubits, `max_mps_qubits`, `sv_max_rows`, `max_bond_dim` and features ([`p2p-protocols.md`](p2p-protocols.md) §5). The list has families of different sizes. An open task of family f is dispatched only to a node whose capability record (§6.6) and whose bid both meet f's needs in every item. The smallest family goes to any eligible node; small nodes are not served first. How much of the Pool goes to larger families is set by the list's `w_f` and `gas_f` (§6.3, Count); `gas_f` stays the family's `Gas_quantum`, with no premium for size.
  - While the Pool's price is above the client market (§6.6), a large machine gains by advertising small: it meets no large client sub-task and spends that time on open tasks. Larger families make advertising its size worth more than that. This gives every node a reason to advertise what it has. It does not choose who is paid: a node that does not meet a family's needs cannot run its circuit.
  - Serving small nodes first is not done. It would make advertising small pay more, not less.
- **Hashes.** `H` in this section is Keccak-256 over the ABI encoding (`abi.encode`) of its arguments: epochs as `uint64`, family ids and indices as `uint32`, addresses as `address`, and `r`, `X_e` and beacon values as `bytes32`. A beacon value is the round's 32-byte drand `randomness`.
- **Seed.** `seed_e` is fixed before epoch e starts, from a public randomness beacon (drand) and commitments. Times are block timestamps.
  - Commits and reveals are recorded in the `MiningPool`. From `start(e − 1)` until `t_commit,e = start(e) − Δ_seed − Δ_reveal`, any address may commit `H(e, address, r)` once for epoch e. From then until `t_reveal,e = start(e) − Δ_seed`, each committer may reveal `r` once, sent from the committing address itself (`msg.sender`), and the contract accepts it only if it matches that address's commit. A reveal is accepted only in a block whose timestamp is before `t_reveal,e`. The contract keeps `X_e`, the XOR of the accepted reveals (0 if there are none). A commit without a reveal is ignored.
  - `round_e` is the first beacon round scheduled at or after `t_reveal,e + Δ_close`. Beacon rounds are scheduled at fixed times, so `round_e` follows from the epoch number.
  - `seed_e = H(X_e, beacon(round_e))`. Once `round_e` is published, the relayer posts it and the contract fixes `seed_e`. Open tasks of epoch e are generated and dispatched only after that. If `seed_e` is not fixed when e starts, e's open tasks wait for it; `count_e` and the epoch's budget do not change.
  - The windows satisfy `Δ_reveal > 0`, `Δ_close` longer than the chain's tolerance on block timestamps, `Δ_seed ≥ Δ_close + one beacon period + Δ_post` (so `round_e` is scheduled before e starts with `Δ_post` to spare; `Δ_post` covers the beacon's publication delay and the inclusion of the relayer's transaction, several blocks at least), and `Δ_seed + Δ_reveal < epoch` (so the commit window is not empty).
  - A revealer cannot steer the seed: reveals close strictly before `round_e` is published, so its value is unknown to every revealer. Block hashes are not used.
  - How the contract verifies `beacon(round_e)` (a signature check or an oracle) is open (§6.9). Until it is fixed, `seed_e` rests on the relayer.
- **Task identity.** `taskId = H(e, f, index)` with `index < count_e(f)`. The circuit is generated from `(f, seed_e, index)` with family f's generator. Its circuit id cannot be computed on chain, so the relayer passes it to `lockOpenTask`, which stores it with the task and emits it. Anyone can regenerate the circuit and compare. The escrow depends only on `gas_f` and `p_pay`, so a wrong circuit id cannot change what the Pool pays (§6.8).
- **Shape.** An open task is a single v2 leaf at `security_level = low` (`required_votes = 1`, [`zk-STARK.md`](zk-STARK.md) §5.1). Its result is bound by the leaf STARK: `sample_counts` by §6.4, and `statevector_scalar` or `expectation` by §6.6 of [`zk-STARK.md`](zk-STARK.md). It lies within the v2 leaf's size limits: `1 ≤ n ≤ 20`, `W ≤ 2^22`, `1 ≤ cbits ≤ 16`, and for `sample_counts`, `1 ≤ shots ≤ 2^16`.
  - Tails (§6.7 of [`zk-STARK.md`](zk-STARK.md)) may run at `low`, but they are excluded: an open task must be one leaf that runs from |0…0⟩, so that its cost and its length (`T_p`) are fixed by its family.
  - Contraction trees and large MPS tasks are excluded because their results are outside the proof ([`contraction-tree.md`](contraction-tree.md) §7).
  - With one vote per task there is no second vote slot, so an operator cannot place a second identity in the same quorum and collect a second compute share.
- **Length.** An open task's family is chosen so that it runs in at most `T_p` (§6.9), measured from dispatch to a delivered proof.
- **Results.** Open-task results and receipts are published.
- **No self-dealing.** The Pool pays only for its own open tasks. It never adds payment to a task a participant submitted.

### 6.5 Escrow and settlement

The Pool is an ordinary client of settlement (§5.2). Only the orchestrator's **relayer** may call `lockOpenTask`. Otherwise anyone could lock an epoch's tasks without dispatching them and stop the release. For the same reason settlement accepts the lock of an open task only from the `MiningPool`, and the lock of a client task only from the relayer, after the client's approval or permit: open task ids are public (§6.4), so a lock by anyone else could take an id first and stop the Pool's task.

`lockOpenTask(e, f, index, circuitId, baseFee, operator_id)`, called at the first dispatch, with `baseFee` the BaseFee at dispatch (`BaseFee_dispatch`, sWQC / gas):
- checks that e is the current epoch, `index < count_e(f)` and f is in the epoch's family list;
- computes `taskId`, `gas_f`, `p_pay` and `amount` (§6.3);
- refuses a task whose `amount` is 0, or whose v2 leaf split (§2, 80/0/20, `required_votes = 1`) leaves its compute share or its burn at 0;
- checks the limits of §6.2;
- records `lockedAmount[taskId] = amount` and `taskAmount[taskId] = amount` (kept after settlement, for forfeits, §6.7), `outstanding += amount`, `lockedOn[d] += amount` and `lockedIn[e] += amount`;
- records the first assignee, `assigned[taskId][operator_id] = true`, and refuses an `operator_id` whose exit is recorded. Each later dispatch of the task to another operator calls `assign(taskId, operator_id)`, relayer only, which records it the same way and refuses an exited operator too;
- locks `amount` in settlement as the task's escrow, with the Pool as the client; settlement records `lockedAt[taskId]`.

Settlement pays the receipt's payees from that escrow with the same split as any `low` v2 leaf (§2: 80% to its one node, no `R_pcs`, 20% burned), and refunds go back to the Pool.

Settlement gives every task, client and open alike, hard deadlines. Each is strict (`<`), and after it the task can only be reverted:
- `settle` is accepted only while `block.timestamp < lockedAt + escrowTimeout`; settlement records `lockedAt` at lock;
- `challenge` only before the challenge deadline (`deadline = settle time + challengeWindow`), as now;
- `resolveChallenge` only before the challenge time `+ resolveTimeout`. A rejected challenge sets `deadline` to the resolution time, as now;
- `finalizeWithProof` only while `block.timestamp < deadline + finalizeGrace`.

So a task locked at `lockedAt` is `Finalized`, if ever, before `lockedAt + T_life`, where `T_life = escrowTimeout + challengeWindow + resolveTimeout + finalizeGrace`. A correct result that arrives later is not paid, and its escrow is returned. The bond's exit (§6.7) rests on this bound.

Escrow that never settles is returned to its client by settlement's reclaim path (also needed for client tasks):
- an `EscrowLocked` task, `escrowTimeout` after its lock;
- a `SettledCommitted` task not finalized `finalizeGrace` after its challenge deadline;
- a `Challenged` task not resolved `resolveTimeout` after the challenge; the challenger's bond is returned.

The path opens at `opensAt`: `lockedAt + escrowTimeout`, `deadline + finalizeGrace`, or the challenge time `+ resolveTimeout`, by state. It reverts the task (status `Reverted`, the whole escrow to the client). Only the client may reclaim: it decides when to recover its escrow, and the task cannot be paid after `opensAt` in any case. For open tasks the client is the `MiningPool`, and `MiningPool.reclaim(taskId)` calls the path. It requires `msg.sender == relayer` once the path is open, or anyone from `opensAt + reclaimDelay`, so that escrow is not stranded if the relayer stops.

Once a task is `Finalized` or `Reverted`, anyone may call `onSettled(taskId)`:

```
a = lockedAmount[taskId]; require a > 0
refund = settlement refund of taskId     (Finalized: the receipt's refund; Reverted, reclaims included: a)
require refund ≤ a
lockedAmount[taskId] = 0                 (a second call fails)
outstanding −= a
paid        += a − refund
```

Until `onSettled` is called, a returned amount stays in `outstanding`. The budget is then lower than it could be, never higher.

The economics receipt (§5.1) of an open task also carries the epoch, family, index and circuit id, `P_e`, the relayer's `BaseFee_dispatch` and `p_pay`. Each payee carries its gross reward and the bond withheld from it (§6.7). With on-chain settlement, the task's settlement commitment covers two lists, both in `operator_id` order:
- the **payouts**: each payee's net amount (gross − withheld) at its payout binding, as for any task. A payee whose net amount is 0 (withholding rounds up) has no payout entry and stays a payee in the receipt;
- the **bond credits**: `(operator_id, payout address, withheld)` for each payee whose withheld amount is not 0, in strictly increasing `operator_id` order, so no operator appears twice.

`settle` takes the bond credits with the payouts, checks `Σ payouts + Σ bond credits + burn + refund == escrow` and `keccak256(abi.encode(bondCredits)) == bondCreditsHash`, and stores the list with `bondCreditsHash` in the task's commitment, as it does the payouts and `payoutsHash`. Finalize transfers the payouts, transfers the bond credits' total to the bond contract, and calls the bond contract's `credit(taskId, operator_id, address, withheld)` for each bond credit. The bond contract's address is fixed at deployment and needs no payout binding, and it accepts `credit` only from settlement. At `settle`, settlement asks the bond contract to accept each bond credit, and the bond contract refuses one:
- for an operator already forfeited for taskId;
- for an operator whose exit was recorded before the task was locked. The order is by sequence, not by time. The `MiningPool` keeps a counter that starts at 0. `lockOpenTask` increments it and records the new value as `lockSeq[taskId]`. An exit reads the current value, without incrementing it, and the bond contract records it as `exitSeq[operator_id]`. The credit is refused when `lockSeq[taskId] > exitSeq[operator_id]`; equality means the lock came first. A lock and an exit in the same second are therefore still ordered.

The accepted credits are then pending for the task, so a finalize never meets a refused credit. `credit` accepts each `(operator_id, taskId)` at most once, and only for a bond credit that `settle` accepted for that task. A bond forfeit is accepted only while the task is `EscrowLocked`, before `settle` (§6.7); stake forfeits are instead recorded at `settle` and taken at finalize (below). A forfeit and a credit for the same operator and task therefore exclude each other, whichever comes first. Whenever the task reverts, by an upheld challenge or by a reclaim after a deadline, its pending credits are dropped and nothing can be forfeited for it any more; `credit` takes only pending credits, so a dropped one can never be credited. The per-operator amounts are therefore bound by the settlement commitment and its challenge window, not by the relayer. A client task has no bond credits.

Every task's settlement commitment, client and open alike, also covers a third list, the **stake forfeits** (§6.7, Staking path): `(operator_id, n, reserved, fee)` per slashed operator, in strictly increasing `operator_id` order, with `stakeForfeitsHash`. They are taken from stake, not from the escrow, so they are not in the escrow equality above. `settle` checks their bounds (§6.7) and stores the list with its hash. Finalize, after the payouts and the bond credits, calls `StakeVault.forfeit` for each entry; a forfeit that takes less than its entry, or nothing, does not stop the finalize. A task that reverts forfeits no stake (§6.8). On an open task an entry has `fee = 0`: there the bond forfeit replaces the balance slash, and only a result off the reference forfeits the reservation (§6.7).

An operator without a payout binding at finalize is not a payee (§5.1). Its whole gross reward is refunded to the Pool and listed in `unbound_payees` at the gross amount. Nothing is withheld from it, and the task is not a completed open task for it (§6.7).

### 6.6 Scheduling and the refusal rule

While the Pool's price is above the market, an operator gains by declining client tasks and waiting for open tasks. Unchecked, that waiting spreads to everyone and clients are not served. The **refusal rule** has three parts: the queue gate, refusal, and the penalty. After bootstrap all three apply. During bootstrap only the queue gate applies (§6.7).

**Order.** Client tasks come first. A running open task is not preempted. A client task assigned to a node that is running an open task starts when that open task finishes, before any further open task. A client therefore waits at most `T_p` behind one open task.

**Presence.** A node is *present* while its peer is connected to the orchestrator's proxy. The connection is authenticated by libp2p, and the peer is tied to its node and operator by the bids it places (§6.7, Required stake). The orchestrator samples presence in two ways:
- *Window sample.* Before it sends a client sub-task's announcement, it asks the proxy for the connected peers, and the answer fixes who was connected when the window opened. A node that disconnects on seeing the announcement was still connected. If the answer fails or takes more than `T_peers`, the announcement goes out anyway and the window is *unread*: it counts for no node, in opportunities or in presence.
- *Time sample.* Every `T_poll` it asks again. A query that succeeds at t covers `(t − min(t − t_prev, T_poll), t]` as read time, where `t_prev` is the previous success, and a node connected at t is present over it. Time that no success covers is unread and counts for no node.

**Open-task eligibility.** After bootstrap, a node receives open tasks of epoch e only if it was present when at least `π_min` of the client windows of its range `R_n(e) = [max(genesis, start(e − W), t_first,n), start(e))` opened, where `t_first,n` is when the orchestrator first saw the node (its first connection or bid). The windows counted closed in `R_n(e)`, opened at or after `t_first,n`, and were read.
- With fewer than `k_win` such windows, the node needs instead to have been present for at least `π_min` of the read time in `R_n(e)`, and absent from at most `m_max = ⌊(1 − π_min) × k_win⌋` of the windows. A node cannot then keep its time share by disconnecting only for the few windows.
- With fewer than `k_win` windows and less than `T_read_min` of read time, the previous epoch's value stands. A value is *yes*, *no* or *not applied* (during bootstrap, and epoch 0 when bootstrap ended there); *not applied* counts as yes only if the node meets the minimum observation. If the record of e − 1 is missing, the latest record with the node gives the value; a node in no record has *no*.
- Minimum observation: `t_first,n ≤ start(e − 1)`, so a new node is watched for an epoch before it receives open tasks. A node first seen before `start(1) − T_read_min` is excepted in epoch 1, and so is every node when bootstrap ended in epoch 0.
- Presence during bootstrap is counted, so that eligibility is known when bootstrap ends. It is not a penalty.

**Queue gate.** The client queue is the client sub-tasks announced and not yet dispatched; open tasks are not in it. An open task is not dispatched to a node while the client queue holds a sub-task that the node has the capability (its record, below), stake and idle slot to take.

**Idle.** A node is *idle* while it holds no client sub-task: none dispatched to it without a result or a failure yet, including one queued behind an open task. Open-task load does not make a node busy. Idleness is taken from the orchestrator's dispatch record, not from the load a bid reports.

**Capability record.** A node's record is, item by item (`max_qubit_capability`, `max_mps_qubits`, `sv_max_rows`, `max_bond_dim`, and the union of features), the largest its valid bids named over the last `T_cap`, client and open-task bids alike, capped by the limit its operator has declared for it. A bid updates the record when it is accepted, and windows that open after that use it: each window takes a copy of the records when it opens. A node's capability moves with its free memory ([`p2p-protocols.md`](p2p-protocols.md) §5), so a node may bid below its record.
- **Declared limit.** An operator lowers a node's record by declaring a limit per item. It signs the 32-byte `keccak256(abi.encodePacked("wqc-capability-limit-v1", chainId, operator_id, keccak256(node_id), action, max_qubit_capability, max_mps_qubits, sv_max_rows, max_bond_dim, supported_features, nonce))` with its Ed25519 operator key, where `chainId` and `nonce` are `uint256`, `operator_id` a `bytes32`, `node_id` the peer id's binary form (its multihash, not its base58 text), `action` a `uint8` (1 declares the limits, 0 lifts them), `max_qubit_capability`, `max_mps_qubits`, `max_bond_dim` and `supported_features` `uint32`, and `sv_max_rows` a `uint64`; and it sends it to the orchestrator's API (`POST /api/v1/pool/capability-limit`) with its public key.
  - The orchestrator accepts it only if the node is bound to that operator (its latest bid that passed the stake check named it), `operator_id = sha256(pubkey)` with a key that passes §4 (Operator keys), the signature verifies, and the nonce is greater than the last one it accepted for that operator and node. Declaring and lifting share one nonce. A request for a node bound to another operator, or to none, is refused, so no one can limit a node before its operator binds it.
  - A declared limit applies from the windows that open after it is accepted, without penalty and without a new node id. A lift is accepted only `T_cap` after the last declaration accepted for the node; until then the limit stands. A declaration while a limit stands is refused if it raises any item, and restarts the wait. Once lifted, the record is again the largest bid of the last `T_cap`, which the node kept bidding meanwhile.
  - The limit belongs to the operator and the node together. If the node binds to another operator, the limit no longer applies. A new operator starts penalized after bootstrap (Penalty, below), so rebinding does not lift a limit sooner for gain.
  - While a limit stands, the node may still bid what it has, and can be selected for a client sub-task that its bid meets: selection checks the bid (below). The limit removes only the windows it no longer meets from the node's opportunities and judgement, and the families it no longer meets from its open tasks (§6.4).
  - Declarations and lifts are published in the record (below).
- The refusal rule cannot tell a node short of memory from one that declines. An operator whose node stays below its record for long (as a guide, for more than a day) should lower the node's configured budget or declare a limit, and a node that has memory for no window should leave the proxy until it has: a node that is not present has no opportunity, and loses only presence.

**Refusal.** Each client sub-task's bid window is an *opportunity* for every node that, when the window opened, was present (window sample), had a record meeting the sub-task's needs, had the stake of §6.7 (Required stake: usable stake in the window's snapshot) and was idle. A node that disconnects during the window keeps the opportunity. A node to which the orchestrator dispatches another client sub-task during the window loses it. The node *refuses* the opportunity when it places no valid bid in the window that meets the sub-task's needs: no bid, or a bid whose capability or features fall short. Load is not counted. Bids carry no price ([`p2p-protocols.md`](p2p-protocols.md) §5), so a bid cannot lose on price.
- A window is *large* when the sub-task needs more, in any item, than the smallest family of the epoch's list (§6.4), or a feature that family does not need; otherwise it is *small*. The threshold is taken from the list in force when the window opens and recorded with it. When no list is in force (no Pool, or before any list is in force), it is a configured value.
- **Selection.** The orchestrator weights the bids it selects from, not the bids themselves. A client-task bid's weight is its operator's usable stake in the window's snapshot, at most `S_bid_max`; an open-task bid's, its operator's free stake, at most `S_bid_max`; a task whose `required_stake` is 0 weights every eligible bid 1. The weight does not depend on what the bid names, so a node cannot lower its chance of selection by advertising less or more load. It is separate from the reservation, which is still the bid's `stake_amount` (§6.7). The weights are published with the window.
- A client-task bid is selected from only if it passed the stake check on the window's snapshot and its node was present when the window opened (unless the window was unread). A node that connects during a window to bid would otherwise take work it had no opportunity for. Bids from nodes that were busy or had no record when the window opened may be selected; they are neither opportunities nor refusals. An open-task bid is selected from once it passes the free-stake check of §6.7.

**Penalty.** At the end of each epoch, an operator is penalized if, over the records of the last `W` epochs, either holds:
- in small windows, it had at least `k_min` opportunities and refused at least `θ` of them (`refusals × 10000 ≥ θ_bps × opportunities`);
- in large windows, it had at least `k_min_L` opportunities and refused at least `θ_L` of them (with `θ_L_bps`). A large window counts only for the nodes whose record, at the judgement, still meets that window's needs item by item. A node that declared a limit is judged no longer on the large windows it no longer meets, so its refusals before the declaration do not stay behind while its opportunities stop.

The operator's figures are the sums over its nodes. Large windows are judged apart because a node that declines only large work refuses few windows in all when large windows are rare, and would pass a single threshold.

The penalty runs for the next `N` epochs. A new detection during a penalty restarts it from that epoch, without adding the two. Records of bootstrap are not judged: the first judgement is at the end of epoch `e_end + 1`, where `e_end` is the epoch start that records the end of bootstrap, and its penalty applies from `e_end + 2`. The starting penalty of a new operator (below) applies from `e_end`.
- A penalized operator receives no open tasks.
- While only penalized operators remain, no open tasks are dispatched.
- After bootstrap, a new operator starts penalized for `N` epochs, so renaming an operator does not clear a penalty. An operator is exempt only if, at the epoch start that records the end of bootstrap, it had no exit recorded by that epoch start and at least `S_min` of stake (reservations included; on mainnet, aged stake only, with its reservations: §6.7, Staking path, Aged stake). An operator that met this at an earlier epoch start only is not exempt, so one `S_min` cannot be moved from name to name to exempt many. Registering or bidding with stake 0 does not exempt an operator. A spare name holding `S_min` at that epoch start is exempt, at the cost of that stake; that cost is accepted. The orchestrator publishes the exempt operators with the epoch record that ends bootstrap.

Allocation is never proportional to completed client work: an operator could submit client tasks to itself and earn a larger open-task share.

**Record.** What belongs to epoch e is fixed by the orchestrator's clock, with `start(e) ≤ t < start(e + 1)`: a window by the time it closes, a speed sample by the time its result is accepted, presence by the seconds themselves. The orchestrator stores what it needs (each window's sample, record copies, stake snapshot, idleness and bids; the time samples; the speed samples) as it happens, so a restart does not change the record; a window whose material could not be stored counts as unread. After `start(e + 1)`, it waits until its view of the vault has caught up past `start(e + 1)`; until then it builds no record and posts none of `e + 1`'s parameters (the beacons, which do not read the vault, still go out), and it raises an alert once the wait exceeds `T_sync_alert`. It also waits for e's material: a time sample taken at or after `start(e + 1)`, which covers e's last seconds, but no longer than `2 T_poll` past `start(e + 1)` by its clock (time not covered by then is unread), and the material of e it is still storing. Once caught up, it builds the record of e, writes it to its content store, and only then posts `e + 1`'s parameters with the record's hash. If the write fails, the post waits. While the post waits, no open task of `e + 1` is issued.
- The record is a JSON file, `pool-records/{e}.json`, with two files it refers to: `pool-records/{e}/windows.json` (each window: its times, whether it was read and if not why, its threshold, the nodes with an opportunity and their material (connection, record copy, stake split into free stake and open-task reservations, idleness), the bids, open-task bids included, with their weights, the bids left out of selection and why, refusals, the node selected) and `pool-records/{e}/rate-samples.json` (the samples behind each `r_n(start(e + 1))`). The record holds its format version, the epoch and its bounds; the parameters in force; the bootstrap state (whether it lasts, `e_end`, and how it ended); per operator its opportunities and refusals in small and large windows (the large ones split into those judged and those left out by a declared limit) and its judgement (penalized or not, under which condition, until which epoch); per node its operator, `t_first`, its capability record at judgement (after its declared limit), the declarations and lifts accepted (time, nonce, signature, limit per item), its eligibility for e + 1 with the figures behind it (range, the numerator and denominator of the window and time shares, whether the previous epoch's value was kept), `r_n`, `present_n(e)`, and the share of its windows in which it bid below its record; `G_raw,e+1`; the windows and time left unread, counted by reason (connections not read, material not stored); and the hash of each file it refers to. The record of `e_end` also holds the exempt list: `S_min`, the operators, and its state, a list (possibly empty) or none built for lack of candidates.
- Each hash is Keccak-256 over the file's bytes as published; the record's is the hash posted on chain. The files are kept in the orchestrator's content store, as receipts are, and served at `GET /api/v1/pool/record/{e}`, `…/{e}/windows` and `…/{e}/rate-samples`, with 404 for an epoch not yet recorded.

Anyone can then recompute the eligibility, opportunities, refusals, penalties and `G_raw` from the record.

### 6.7 Stake and bootstrap

At genesis nobody holds WQC to stake.

- **Required stake.** Each task carries `required_stake` (pWQC, per assignment). Free stake is the operator's stake less what is reserved for assignments in flight. The reservation is the bid's `stake_amount` (§4), for open tasks as for client tasks. An operator's *usable* stake is its free stake plus its open-task reservations.
  - A client-task bid passes the stake check only if its `stake_amount` is at least the task's `required_stake` and at most the operator's usable stake in the window's snapshot: the ledger as it stood when the window opened (§6.6, Refusal). A bid whose stake falls during the window still passes, and one whose stake rises during it does not; the operator had, or had not, the opportunity when the window opened. Dispatch checks the stake again as it reserves (below), and selects another bid if the reservation cannot be made.
  - An open-task bid passes only if its `stake_amount` is at least `required_stake` and at most the operator's free stake when it arrives, and its dispatch reserves from free stake. An open task never takes another open task's reservation.
  - **Moving a reservation.** A client sub-task's dispatch reserves from free stake first, and moves what is missing from the operator's open-task reservations: first the one of the same node, then others, oldest dispatch first, in part or in full. The move and the reservation are one ledger transaction, and the client reservation records where each part came from. The open task keeps running with what is left, at least 0; its collateral is then mostly its bond (Bond, below). A move does not change the operator's total reserved. Without it, an operator holding only `S_min` could avoid every client opportunity by keeping an open task running.
  - When the client reservation is *released*, the moved parts return to the open tasks they came from that still run, last moved first, and the rest to free stake. When it is *forfeited*, the whole of it is forfeited, the moved parts included, and nothing returns to the open tasks. Release and forfeit follow the client task's own outcome (a missed deadline the node is responsible for, or a result off the reference or the majority, forfeits; other ends release).
  - An open task whose reservation was moved forfeits less if its result is off the reference, by the amount moved; its bond forfeit does not change.
  - A client task requires `S_min`, a deployment parameter (positive), at every tier. A task whose `required_stake` is 0 skips the stake-amount check and the stake check, at bid and at dispatch: a bid passes whatever `stake_amount` it names, and its dispatch reserves 0. The operator signature check of the bid still applies. A bid that passes it counts as passing the stake check for §4, so the peer is bound to the bid's operator and the assignment records that operator. During bootstrap, open tasks require 0, so an operator with no stake bids with its node's configured `stake_amount`, unchanged. A bid below the task's `required_stake` is not valid (§6.6), nor, on mainnet, one above `S_bid_max` (Staking path below). That floor is `S_min` for client tasks and, after bootstrap, for open tasks; during bootstrap it is 0 for open tasks. `S_min` is published, and an operator configures its node to bid at least `S_min`.
- **Completed.** An open task is *completed* for an operator when it is `Finalized` and the operator is one of its payees (so it held a payout binding at finalize, §6.5). On chain, a completed open task is exactly a `credit` call for that operator: no share is 0 (§6.3), so every payee's withheld amount is at least 1 pWQC. Forfeits apply only to tasks that the operator is not a payee of, so a completed task forfeits nothing. Bond release and `cap_op` count completed open tasks in this sense, and nothing else. The unbonded cap looks only at whether the bond is 0.
- **Bond.**
  - From each payee's gross reward on an open task (its compute share: an open task is a v2 leaf and has no proof share, §2), `withheld = ⌈gross × bond_share_bps / 10000⌉` is withheld as a bond. Rounding up makes every completed open task add at least 1 pWQC.
  - Each withheld amount is a *credit*: `(k, address, remaining)`, where k is the operator's count of completed open tasks including this one, address is the payout address of the task's binding, and remaining starts at the withheld amount. The operator's bond is the sum of its credits' `remaining`.
  - A credit is released, its `remaining` to its address, once the operator's completed count reaches `k + bond_tasks`. Release goes to the credit's own address, not to a later binding, for the reason of §5.1: a later change of address does not apply to the task. Release requires further completed open tasks. An operator that stops leaves its bond in place until it exits (below).
  - An operator is *bonded* while its bond is not 0. Its first completed open task makes it bonded. A forfeit that empties the bond makes it unbonded again.
  - The bond is not stake. It is not counted as free stake for any task and is never reserved, so it does not count toward `S_min`.
  - **Forfeit.** An open task assigned to the operator forfeits `min(bond, taskAmount[taskId])` of its bond in two cases: its dispatch deadline (`deadline_secs`, [`p2p-protocols.md`](p2p-protocols.md) §6) passes with no valid result, or its result is off the reference. Both are decided before the economics receipt, so the operator is not a payee of that task, and the task is never completed for it. The amount is taken from the credits oldest first. A credit may be consumed in part: its `remaining` falls, and its k and release point do not change. A shortfall is not carried as a debt. Each task forfeits at most once per operator, only an operator recorded as its assignee (§6.5), and only while the task is `EscrowLocked` and before its `lockedAt + escrowTimeout`. Everything forfeited is burned. After a forfeit the bond is what is left of the most recent credits.
  - For an open task, the forfeit replaces §2.1's balance slash. A result off the reference also gets the node banned and its stake reservation forfeited, as in §2.1; the reservation is the bid's `stake_amount` less what a client dispatch moved from it (Required stake), 0 during bootstrap. A missed deadline forfeits bond only, and its reservation is returned, as for a client task that expires.
  - **Exit.** Exit is permanent for an `operator_id`.
    - The operator signs an exit request with its Ed25519 operator key. The signed message is the 32-byte `keccak256(abi.encodePacked("wqc-bond-exit-v1", chainId, bond, operator_id))`, where `chainId` is a `uint256`, `bond` the bond contract's address and `operator_id` a `bytes32`. Every on-chain check of an operator signature takes such a 32-byte digest as its message, never the fields themselves, so that the verifier hashes `R ‖ A ‖ M` (96 bytes) in one SHA-512 block. Each digest starts with its own domain tag and includes `chainId` and the address of the contract that checks it, so that a signature for one action, chain or contract is not valid for another. Anyone may submit it with the public key. The bond contract checks `operator_id = sha256(pubkey)`, the key (§4, Operator keys) and the signature, and records the time. Exit happens once per `operator_id`, so a replay changes nothing. Neither the relayer nor anyone else can exit an operator without its key, or stop it from exiting.
    - From then the operator receives no open tasks: `lockOpenTask` and `assign` refuse it, and `settle` refuses its bond credit for any task locked after its exit (§6.5). Its client tasks, its stake and the refusal record are unchanged; a penalty withholds only open tasks, which it no longer receives. Exit does not return stake; that is the staking path's withdrawal.
    - Tasks still in flight finish as usual: a finalized one adds a credit and counts as completed, and a forfeit still applies.
    - From the recorded time plus `bond_exit`, anyone may call the bond contract's withdrawal, which releases every credit's `remaining` to its address. The withdrawal may be done in several calls, each releasing some of the credits, oldest first; the first call already ends `credit` and `forfeit` for the operator. `bond_exit ≥ T_life` (§6.5). Every task that can still credit the operator was locked before the exit (by `lockSeq`), so it is finalized before `lockedAt + T_life`, and a forfeit comes before `lockedAt + escrowTimeout`. No forfeit or credit can then arrive after withdrawal.
    - After withdrawal the contract refuses `credit` and `forfeit` for that `operator_id`, and the orchestrator never dispatches an open task to it. To mine open tasks again the operator uses a new key, hence a new `operator_id`, a new payout binding and new stake. It is a new operator: `cap_op0`, no bond and, after bootstrap, a starting penalty (§6.6). The old `operator_id`'s stake stays with it.
  - **Where bonds are held.** With on-chain settlement, the bond contract holds them (§6.5). It keeps, per operator, the credits in order and the completed count, which `credit` advances by one. It releases by that count, to anyone's call. The relayer calls `forfeit(taskId, operator_id)`. The contract keeps `credited[operator_id][taskId]` and `forfeited[operator_id][taskId]` permanently, whatever later forfeits consume. It refuses a forfeit unless the task is `EscrowLocked` in settlement, the `MiningPool` records the operator as its assignee, and `block.timestamp < lockedAt[taskId] + escrowTimeout`; and it refuses a forfeit for a credited or pending task. It caps the amount at `min(bond, taskAmount[taskId])` (read from the `MiningPool`), takes it oldest first, refuses a second forfeit for the same task and operator, and transfers it to the burn address. It also records exits and runs withdrawal. With off-chain settlement (testnet), the orchestrator's ledger applies the same rules, and the bond is a part of the operator's ledger balance that cannot be spent.
- **Staking path.** On mainnet, stake for client and open tasks alike is held by a `StakeVault` contract. The orchestrator keeps the reservations in its ledger (§6.8); only deposits, withdrawals and forfeits are on chain. With off-chain settlement (testnet), the ledger is the stake and none of this applies.
  - **Deposit.** Anyone may call `deposit(operator_id, amount)`, which transfers `amount` to the vault for that operator. A deposit for someone else's `operator_id` costs only the depositor and changes nothing the operator is counted by (aged stake, below).
  - **Withdrawal.** The operator signs a withdrawal request with its Ed25519 operator key. The signed message is the 32-byte `keccak256(abi.encodePacked("wqc-stake-withdraw-v1", chainId, vault, operator_id, amount, destination, nonce))`, where `chainId`, `amount` and `nonce` are `uint256`, `vault` (the vault's address) and `destination` are `address` and `operator_id` a `bytes32`. Anyone may submit it with the public key, and the vault checks `operator_id = sha256(pubkey)`, the key (§4, Operator keys) and the signature, with the verifier used for the bond's exit. The destination is the one signed; it is not tied to the payout binding. An operator has at most one pending withdrawal. A new request first returns the old pending amount to the lot of the current lot period, then moves its own amount from the operator's lots (newest first, below) to the pending withdrawal, and replaces the destination and `unlockAt`; `unlockAt` is counted again from the new request. If the lots, with the returned amount, do not hold the new amount, the vault refuses the request: the old pending withdrawal stays as it was, and the nonce is not used. A request for amount 0 cancels: it returns the old pending amount and leaves no pending withdrawal, with the destination and `unlockAt` cleared. The returned amount is new stake again, in the current period's lot whatever lot it came from: an operator that only changes the destination loses its age (Aged stake, below). This is intended; the vault does not record which lots a pending withdrawal came from. The vault keeps the operator's last accepted nonce and refuses a request whose nonce is not greater, so an old signed request cannot be submitted again to replace a newer one. From `unlockAt = request time + unbond`, anyone may call `withdraw(operator_id)`, which sends the pending amount, less what forfeits took from it, to the destination.
  - **Unbonding.** `unbond ≥ T_life + Δ_index`, where `T_life` is the task lifetime of §6.5 and `Δ_index` bounds how late the orchestrator takes in a vault event (it reads only finalized L2 blocks). Once the orchestrator has taken in a request, it reserves none of the pending amount. An assignment dispatched before that belongs to a task locked before `request time + Δ_index`, which is finalized or reverted before `request time + Δ_index + T_life ≤ unlockAt`. Every forfeit that can concern the pending amount therefore reaches the vault before it can be withdrawn.
  - **Stake and free stake.** The ledger's stake of an operator mirrors the vault's lots: its deposits less forfeits and less its pending withdrawal. Free stake is `max(0, stake − reserved)`. A pending withdrawal larger than the free stake leaves free stake at 0 and the running assignments as they are; their forfeits can still take the pending amount.
  - **Forfeit.** A slash (§2.1) on mainnet takes from stake, in order: the assignment's reservation, then up to the sub-task's `TotalFee` of free stake, then of the pending withdrawal. It never takes another assignment's reservation, and a shortfall is not carried as a debt. The vault does not know reservations, so the orchestrator sets an entry's `fee` to no more than the free stake and pending withdrawal that cover it when the slash is decided. The forfeits of a task are an entry per operator in its settlement commitment (§6.5): `n` is the operator's slashed assignments in the task, over all its sub-tasks, `reserved` their reservations and `fee` their `TotalFee`s, summed, so an operator slashed several times in one task has one entry. On an open task `fee` is 0 (above). `settle` accepts the list only if:
    - every entry has `reserved ≤ n × S_bid_max`, where `S_bid_max` is a published deployment value, and the orchestrator treats a bid whose `stake_amount` is above it as invalid;
    - every entry has `fee ≤ n × escrow`, where escrow is the task's: each slashed assignment's `TotalFee` is at most the escrow, which holds one slice's `TotalFee` in full and each proof job's `TotalFee_cproof`, times `safety_factor ≥ 1` (§3.1). Several assignments of one sub-task can be slashed (both votes time out, a redispatch times out again, several minority results), each up to the sub-task's `TotalFee` (§2.1), so the sum of the fees can exceed the escrow;
    - `Σ n ≤ n_max`, a deployment value at least the number of assignments a task can have (slices × votes × dispatch attempts).

    One task can therefore forfeit at most `n_max × (S_bid_max + escrow)` in all, a bound fixed by the task and the deployment, whatever stake the operators hold. Which assignments missed their deadline or were off the reference, and the reservations and fees behind an entry, rest on the relayer and the challenge window (§6.8). Finalize calls `forfeit(taskId, operator_id, reserved + fee)`. Only the settlement contract may call it, and only from finalize; the vault reads no task state, since the amount is bound by the commitment and its window. The vault takes at most that, at most once per task and operator, from the lots (newest first, below) and then from the pending withdrawal, and transfers it to the burn address. When the stake is short, it takes what there is.
  - **Aged stake.** The vault keeps each operator's deposits as lots, one per lot period: deposits in the same period add to that period's lot. The lot period `P_lot` and `Δ_age` (seconds) are fixed at the vault's deployment, and period k runs from `GENESIS + k × P_lot`; the vault reads no epoch, so a later change of the epoch length does not move them. A lot is aged at time t when its period ended at least `Δ_age` before t, so every deposit in it is at least `Δ_age` old, and a deposit becomes aged between `Δ_age` and `Δ_age + P_lot` after it is made; aged lots are merged into one, so an operator has at most `⌈Δ_age / P_lot⌉ + 2` lots however often anyone deposits. Withdrawal requests and forfeits take from the newest lots first. An operator's aged stake at t is the sum of its aged lots; a pending withdrawal is not in the lots. Its aged free stake is `max(0, aged stake − reserved)`, counting every reservation against aged stake. The ready count and the total stake (End of bootstrap, below) and the exemption from the starting penalty (§6.6) count aged stake only, so stake borrowed just before the epoch start that ends bootstrap does not count, and moving one `S_min` from name to name costs `unbond` each time.
  - **Ledger sync.** The orchestrator takes in the vault's events (deposit, withdrawal request, withdrawal, forfeit) from finalized L2 blocks, records the last block it took in, and resumes from it. The vault is authoritative: the orchestrator compares its ledger with the vault and corrects it.
  - The Pool needs the staking path to run after bootstrap: open tasks then require `S_min`, and an operator reaches it by depositing its net rewards and released bonds. A released bond becomes stake only through a deposit; a bond is never stake (above).
- **Caps.**
  - Each operator may take at most `cap_op` open tasks per epoch. `cap_op` starts at `cap_op0`. Each time the operator's completed open tasks since its last increase reach `cap_op`, `cap_op` doubles, up to `cap_op_max`.
  - Across the network, at most `max(1, ⌊cap_unbonded_bps × Σ_f count_e(f) / 10000⌋)` of an epoch's open tasks go to operators that are not bonded, and bonded operators are served first. The count is that of the epoch's planned tasks, `count_e`, not of those actually locked.
  - Together the caps bound take-and-abandon griefing however many operator names are created.
  - At genesis everyone is unbonded, so until the first completion at most `max(1, ⌊cap_unbonded_bps × Σ_f count_e(f) / 10000⌋)` open tasks flow per epoch. This cold-start throttle is intended; each completion makes its operator bonded.
- **End of bootstrap.** Bootstrap ends for the whole network, not per operator. The `MiningPool` holds the state, and the end is recorded at an epoch start, as the epoch from which open tasks require `S_min`:
  - at the first epoch start at which at least `n_boot` *ready* operators each hold free stake of at least `S_min`, and either `T_boot` epochs have passed since genesis or the total stake exceeds `X_boot`. The relayer posts the count and the total with the epoch's parameters, and the contract applies the rule.
  - at the epoch start `T_boot_max` epochs after genesis in any case (the `MiningPool` fixes this end time at deployment as `GENESIS + T_boot_max × epoch length` and tests `block.timestamp` against it, not a posted epoch number; if the epoch length later changes, the end time stays, and bootstrap ends at the first epoch start at or after it), by time alone, whatever the relayer posts, so that operators cannot prolong bootstrap by not staking.
  - A *ready* operator has no exit recorded by the epoch start and free stake of at least `S_min`. On mainnet it needs aged free stake (Staking path below) of at least `S_min` at the epoch start: aged stake less all its reservations, so stake that is not yet aged does not count even while older stake is reserved. The exemption (§6.6) counts aged stake with its reservations instead, since it records stake held, not stake free to bid. During bootstrap no one is penalized (§6.6), so a ready operator can take an open task when bootstrap ends. `n_boot` counts `operator_id`s, not independent parties: one party can split its stake across names, and the cost of reaching `n_boot` is `n_boot × S_min` of stake (with `X_boot` beside it). Free stake is as for bids (stake less reservations), the same test an open-task bid then meets. The total stake counts the stake of operators without an exit recorded by the epoch start, reserved stake included; on mainnet it counts aged stake only, so stake deposited just before the epoch start cannot pass `X_boot`. Bonds are not stake and are not counted.
  - Without the `n_boot` condition, bootstrap could end with no operator able to take an open task, and with no completions no bond would be released.
  - From the recorded epoch the orchestrator sets `required_stake = S_min` on open tasks. The relayer could post a false count or total: that ends bootstrap early (open tasks then need `S_min`) or not at all before `T_boot_max`. It is visible (§6.8), and `T_boot_max` bounds it.
- **After bootstrap.** An open task requires `S_min`, as a client task does. Every operator that can take an open task can therefore bid for client tasks, and is subject to the refusal and penalty rules. An operator builds its stake from its net rewards and released bonds, through the staking path. If no operator holds `S_min` at `T_boot_max`, open tasks stop until one stakes. An exempt operator (§6.6) is not penalized and resumes as soon as it has `S_min` of free stake. Any other operator, including one first registered or seen bidding with stake 0 during bootstrap, is new after bootstrap and starts penalized for `N` epochs.
- **During bootstrap.** Refusal and the penalty do not apply. Most operators hold no stake and cannot bid for client tasks, and those that do are not penalized for declining them. Client tasks are served only by staked operators, and only as far as they choose. Bootstrap is therefore kept short (`T_boot`, §6.9).

The founding team mines under the same rules, from stake 0 (whitepaper §4.1.2).

### 6.8 Trust

Phase 3 has a single orchestrator (§5.2). The contract checks the release limits, the price formula, the count bound, the family list, the task identity, `FEE_CAP`, the seed commits and reveals, the bond credits (bound by the settlement commitment), releases, forfeit bounds and exits (signed by the operator), the settlement deadlines, and the end of bootstrap at `T_boot_max`. It relies on the orchestrator, as relayer, for:
- `G_raw` behind `G_ref`, and the idle estimate `idle_e` behind `count_e`;
- which operators receive open tasks;
- the refusal record, with what it rests on: the presence samples, the window snapshots of stake and connections, the capability records and declared limits, idleness, and the speed samples behind `G_raw`;
- the claimed `BaseFee_dispatch`;
- the open-task circuit ids;
- the posted `BaseFee_start,e`, which sets `count_e`;
- the open-task assignments recorded by `lockOpenTask` and `assign`, behind each forfeit's assignee;
- the ready count and total stake behind the end of bootstrap, before `T_boot_max`, and the list of operators exempt from the starting penalty (those with no recorded exit and `S_min` of stake at the epoch start that records the end);
- applying the recorded end of bootstrap to open tasks' `required_stake` (the contract does not check bid stakes);
- until beacon verification is fixed, the beacon value behind `seed_e`;
- that an open task's deadline passed or its result was off the reference, behind each bond forfeit (the bond contract bounds the amount and refuses a repeat);
- stake reservations, which stay in the orchestrator's ledger;
- which assignments are slashed, and the reservations and fees behind each stake forfeit entry (§6.7). Settlement bounds each task's stake forfeits (`S_bid_max`, `n` × the escrow, `n_max`), and the vault takes each `(task, operator)` once. A forfeit left out of the commitment cannot be proved missing; it is visible only by recounting the published receipts.

A task that never settles forfeits no stake: forfeits reach the vault only at finalize, so when a task reverts by reclaim, the forfeits of its slashed assignments, for a missed deadline or a result off the reference, are dropped. An operator can therefore escape a task's forfeit by taking its assignment and leaving it, if the whole task then fails to settle. Recording assignments on chain would put reservations on chain, which the staking path avoids (§6.7). If needed, the reservations can later be committed after the lock, or a forfeit path for reverted tasks added.

Each is published: the epoch parameters and the refusal record's hash on chain, the BaseFee record and receipts off chain. Anyone can recompute them, and a wrong figure is visible, but it is not refused on chain. A relayer that claims too high a BaseFee spends the budget sooner and pays more per task. The BaseFee it claims counts at most `FEE_CAP` in `p_pay`, and it cannot exceed the lock limits of §6.2 (`releasable`, the day cap and `B_e`).

### 6.9 Parameters

| Parameter | Value | Status |
| --- | --- | --- |
| `POOL` | 178,500,000 WQC | fixed |
| Half-life | 4 years | fixed |
| Day cap | 2 × the day's release | fixed |
| `fri_bps` for open tasks | 5000 (`low`) | fixed |
| Epoch | 1 day | provisional |
| `G_min` | — | open |
| Capacity verification | open-task speed samples (§6.3) | defined; the samples of every family taken together |
| `K` / `K_min` / `T_rate` | 5 / 3 / 7 epochs | provisional |
| `T_poll` / `T_peers` / `T_read_min` | 60 s / 200 ms / 0.5 epoch | provisional |
| `π_min` / `k_win` | 80% / 20 | provisional; from the presence measured on testnet |
| `T_cap` | `W` epochs | provisional; also the wait before a declared limit can be lifted |
| `T_sync_alert` | 30 minutes | provisional; alert when the record waits for the vault's view to catch up |
| `FEE_CAP` | — | governance; raised with the market |
| Family list (generators, `gas_f`, `w_f`) | — | open; governance; families of different sizes (§6.4), the larger ones about 20–30% of the count to start |
| Beacon verification on chain | — | open |
| `T_p` | — (example: 1 minute) | provisional; from devnet timing |
| `W` / `θ_bps` / `k_min` | 7 epochs / 1500 / 3 | provisional; small windows; `θ` at least 3–5× the honest miss rate, first from testnet and set again from the bootstrap records; `k_min` set against the opportunities a node has in `W` |
| `θ_L_bps` / `k_min_L` | 5000 / 3 | provisional; large windows; set from testnet with `θ` and `k_min`, against how long honest nodes stay below their record |
| Large-window threshold | the needs of the smallest family of the epoch's list (§6.6); with no list in force, a configured value | defined; the configured value is open |
| `N` | 30 epochs | provisional |
| `T_boot` / `X_boot` / `n_boot` / `T_boot_max` | 30–90 epochs (range under study) / — / — / — | open; `n_boot ≥ 1`, `T_boot ≤ T_boot_max`; `T_boot` is separate from `N` |
| `bond_share_bps` / `bond_tasks` | 5000 / 20 | provisional; `0 < bond_share_bps ≤ 10000` (0 would empty the bond and the bonded test) |
| `bond_exit` | — | open; `bond_exit ≥ T_life = escrowTimeout + challengeWindow + resolveTimeout + finalizeGrace` |
| `cap_op0` / `cap_op_max` | — | open |
| `cap_unbonded_bps` | 1000 (10% of the epoch's open tasks) | provisional |
| `S_min` | — | open; testnet bids reserve the stake they name |
| `Δ_seed` / `Δ_reveal` / `Δ_close` / `Δ_post` | — | open; `Δ_reveal > 0`, `Δ_close` over the block timestamp tolerance, `Δ_seed ≥ Δ_close` + one beacon period + `Δ_post`, `Δ_seed + Δ_reveal` < epoch |
| Staking path | `StakeVault` (§6.7) | defined; deposits, withdrawals and forfeits on chain, reservations in the ledger |
| `unbond` | — | open; `unbond ≥ T_life + Δ_index` |
| `Δ_index` | — | open; bounds how late the orchestrator takes in a finalized vault event |
| `P_lot` / `Δ_age` | — / — | open; seconds, fixed at the vault's deployment; `P_lot ≤ Δ_age`, `Δ_age` at least one epoch |
| `S_bid_max` | — | open; `S_bid_max ≥ S_min` |
| `n_max` | — | open; at least slices × votes × dispatch attempts of the largest task |
| `reclaimDelay` | — | open |
| Where results and receipts are published | — | open; the epoch record is in the orchestrator's content store and API (§6.6) |
| `escrowTimeout` / `finalizeGrace` | — | open; now hard deadlines (§6.5): `escrowTimeout` covers the task window plus building the receipt and including `settle`; `finalizeGrace` covers generating the SNARK wrap and including `finalizeWithProof`. Too short, and a correct result is refunded |
| `resolveTimeout` | — | open; covers the resolver's re-verification and its transaction. After it, a challenge can no longer be resolved, and the task can only be reverted by reclaim, even if the challenge was wrong; so it assumes the resolver is available |

`N`, `W`, `T_boot` and `T_boot_max` all count epochs. If the epoch length changes, they are set again together with the miss-rate calculation behind `θ`, except that `T_boot_max`'s end time, fixed at deployment (§6.7), does not move. The day cap and `lockedOn` stay per calendar day. With epochs shorter than a day, several epochs share one day's cap, and each `B_e` is bounded by what is left of it (§6.3).

**Implementation status.** None of §6 is deployed. Testnet settles off chain with no Pool. `wqc-contracts` has the genesis token (`WQCGenesisToken`), `FoundationVesting`, the `MiningPool`, the supply view (`SupplyView`), the bond contract (`OpenBond`), the `StakeVault`, the Ed25519 verifier and the settlement items below (`SettlementV5`), marked *(in `wqc-contracts`)* and tested together, and a deploy script (`DeployMainnet`) that deploys them from a config and checks the bounds of §6.5 and §6.7 (`bond_exit ≥ T_life`, `unbond ≥ T_life + Δ_index`) before deploying. Most of the mainnet values are still open (table above). None of them is audited yet, nor is the verifier's gas measured on the target L2. Needed before §6 can run:
- **Token and supply:**
  - *(in `wqc-contracts`)* a token without owner `mint` or `burn()`, issued at genesis (`WQCGenesisToken`);
  - *(in `wqc-contracts`)* `FoundationVesting` funded at genesis instead of by `fund()`;
  - *(in `wqc-contracts`, except the beacon check, which is open)* the `MiningPool` contract: the release table, the family list on chain, governance updates of the list and of `FEE_CAP` with their delay, the seed commit and reveal registry, the epoch parameters (`G_raw`, `idle_e`, `BaseFee_start`, beacon) with the hash of the previous epoch's record (§6.6), stored and returned with them, 0 meaning that no record is published, `lockOpenTask` with `lockedIn`, `taskAmount`, `lockSeq`, the circuit id, the assignee and the exit check (`lockedAt` is settlement's), `assign`, a view of the lock counter, the reading of recorded exits (`OpenBond.exitOf`) by `lockOpenTask` and `assign`, `GENESIS` and the fixed end time of `T_boot_max`, the bootstrap state and its end, `onSettled` and `reclaim`;
  - *(in `wqc-contracts`)* the supply view;
  - *(in `wqc-contracts`)* the bond contract: `credit` from settlement, credits `(k, address, remaining)` per operator and the completed count, release at `k + bond_tasks`, `forfeit` bounded, only while the task is `EscrowLocked`, refused for credited or pending tasks (`credited`, `forfeited`, kept permanently), the acceptance of bond credits at `settle` (refused for forfeited operators and when `lockSeq > exitSeq`), `exitSeq` per operator, `credit` once per operator and task, `forfeit` refused for an operator that is not the task's assignee and from `lockedAt + escrowTimeout`, partial consumption, exit (Ed25519 request check over the 32-byte digest, with an audited verifier and its gas measured, and the key check of §4, `bond_exit`, withdrawal, refusal afterwards);
  - *(in `wqc-contracts`)* the `StakeVault`: deposits by anyone, lots per `P_lot` merged once aged (`Δ_age`), the withdrawal request (Ed25519 over the 32-byte digest, with the exit's verifier, audited and its gas measured; the key check of §4; the nonce check; amount 0 cancels), one pending withdrawal per operator replaced by a new request, `withdraw` after `unbond`, `forfeit` from settlement only, once per task and operator, lots newest first then the pending withdrawal, to the burn address; and its balance in the supply view;
  - *(in `wqc-contracts`, except the signing side)* the Ed25519 verifier shared by the exit and the vault: messages of 32 bytes only, so SHA-512 runs on one block with fixed padding, and the key check of §4; whatever signs for an operator (its node or tool) signs the same digests, and the orchestrator builds them the same way when it shows or checks a request.
- **Settlement** *(in `wqc-contracts`; §5.1's receipt fields in `wqc-orchestrator`)*: `lockedAt` and the hard deadlines of `settle`, `resolveChallenge` and `finalizeWithProof` (§6.5); bond credits in strictly increasing `operator_id` order, accepted by the bond contract at `settle` and dropped on every revert (upheld challenge and reclaim alike); the reclaim path, including the `Challenged` timeout that returns the challenger's ETH bond (also needed for client tasks); a view of a task's refund for `onSettled`; the bond credits in `settle` (the escrow equality with them, `bondCreditsHash`, no payout entry for a net of 0) and the `credit` calls at finalize, and §5.1's receipt with gross and withheld per payee; the stake forfeits in `settle` (`stakeForfeitsHash`, the bounds of §6.7) and the `StakeVault.forfeit` calls at finalize, which do not stop the finalize.
- **Orchestrator:**
  - *(in `wqc-orchestrator` with `SettlementV5`: client tasks require `S_min`; open tasks, with the `MiningPool`, 0 during bootstrap and `S_min` from the recorded epoch)* `required_stake` per task, used by both the bid and the dispatch stake checks (`StakeCanPassRule`, `VerifyBidStake`, `LockStake`), with the 0 case skipping them and reserving 0, while `VerifyOperatorBid` (the operator signature) still runs and a bid that passes it still binds the peer to its operator (`BindPeerOperator`); no automatic dev stake for open tasks; the bid stake rule of [`p2p-protocols.md`](p2p-protocols.md) §5 changed to match;
  - *(in `wqc-orchestrator` with the `MiningPool`, provisionally: `G_raw` is posted from the epoch record (Capacity verification, below); `idle_e` is a configured value; devnet families of configured sizes live in the orchestrator, each one's generator hash and `gas_f` checked against the pool's list at startup and each issued in the epochs whose list has it; the orchestrator does not commit or reveal, and the beacon is read from drand's HTTP API and checked against its signature's hash, not its signature)* the epoch parameters, the posted `G_raw`, `idle_e` and `BaseFee_start`, the seed and the family generators;
  - the relayer *(in `wqc-orchestrator` for client tasks on `SettlementV5`: the lock by permit, `settle` with the stake forfeits and no bond credits, `finalizeWithProof`, no `settle` or `finalizeWithProof` sent when it could land only after its deadline (the finalize deadline checked again right before sending, after the wrap), and the reclaim left to the client; for open tasks with the `MiningPool`, `lockOpenTask` at the first dispatch, `assign` at later ones, the bond's `forfeit` for a missed deadline or an off-reference result, every forfeit of a task decided (landed, or void once it can no longer land) before its `settle`, `settle` with the bond credits and the stake forfeits at fee 0, `finalizeWithProof`, `onSettled`, and `reclaim` once a task is past its last deadline)*;
  - *(in `wqc-orchestrator`)* leaving open tasks out of the BaseFee queue;
  - *(in `wqc-orchestrator` with the `MiningPool`, or without it under `WQC_REFUSAL_RECORD`, where it is written on its own epochs and posted nowhere: presence, the time samples and the window samples of client tasks, contraction proof jobs included; the epoch record in the content store and its API, format version 3 with presence, speed, `G_raw`, the refusal figures and the judgement (below), written after the vault sync past the epoch start, a presence sample after it (at most two `T_poll` later) and the epoch's client windows stored, read back, then its hash posted with the next epoch; `t_first` from the time and window samples and the bids that pass the checks)* the epoch record of §6.6;
  - *(in `wqc-orchestrator`, with or without the `MiningPool`: the snapshot is taken just before a client task's announcement, proof jobs included, for the operators bound to the connected peers, and kept with the bid session; an operator none of whose nodes was bound and connected then is read at its first bid in the window and kept from then on, so for that operator stake that rose before its first bid counts, which does not change any opportunity, since such an operator had none in the window; with the `MiningPool` or the refusal record, a node the window sample did not find connected is not selected; the weights and each operator's snapshot (free stake and open-task reservations) are published with the window)* selection weights from the window's snapshot (§6.6, Selection), and the client-task stake check on usable stake with the reservation move of §6.7;
  - *(in `wqc-orchestrator` with the `MiningPool`, or without it under `WQC_REFUSAL_RECORD`: with the `MiningPool`, the large-window threshold is what the smallest of the families the orchestrator issues in the epoch's list needs, read from the list in force when the window opens (a window whose list cannot be read is unread), and the configured qubit count (`WQC_POOL_LARGE_QUBITS`, 8) without the `MiningPool` or when none of the list is issued here; a window's needs are the features, the bid floor of qubits and a v2 leaf's rows, since the scalar width and `χ` are chosen per slice at dispatch; idleness is the client sub-tasks in flight in the orchestrator's schedulers; the queue gate holds an open task back from each node connected when a waiting client window opened whose record meets it, with the stake and an idle slot, and from every node while an unread client window waits, and counts a client task as waiting while its scheduler runs; without the `MiningPool` the required stake counts as met where the task sets none, and a node whose bid failed the window's stake check, on arrival or at the window's close, has no opportunity; a bid turned away on arrival is kept with the window, except for the orchestrator's own lookup failures; the record at judgement is read from each node's bid history, kept whole from the judgement of the oldest epoch not yet recorded, with the limit and the operator binding as they stood then; the nodes selected are those a sub-task went to by the epoch's end; a window left open by a restart closes unread (material not stored); the share of windows bid below the record is over the windows in which the node bid with a record; the limit API takes `chainId` and `nonce` below 2^64)* the queue gate, idleness from dispatch, capability records with declared limits and their API, opportunities and refusals in small and large windows, the share of windows bid below the record, and the window's material in its record;
  - *(in `wqc-orchestrator` with the `MiningPool`, or without it under `WQC_REFUSAL_RECORD`, where the records judge as if bootstrap had ended at genesis, with no starting penalty, and nothing applies them: the minimum observation is required of every value, and every node counts as observed in epoch 0; the record of `e_end` is judged for eligibility but not for the penalty, and the first judgement counts the records from `e_end` on; "the latest record with the node" is searched over the `W` records before; a window opens at its window sample; the range's read and present time in the epoch of `t_first` count from `t_first`, without the part of the sighting sample before it (a node first seen by a window sample or a bid is credited with the whole span of the next time sample, at most `T_poll` of read and present time before `t_first`); an operator's first sight is its first accepted bid or its first open-task check, and the record of e counts only those before `start(e + 1)`; in `e_end`, whose previous record was built during bootstrap, every operator not exempt has its starting penalty; while the exempt list is not kept yet, the record and open tasks wait; with the record of `e − 1` unread, no open task is dispatched)* open-task eligibility (`π_min`) and the penalty of §6.6, in the record and applied to open-task bids and dispatch;
  - *(in `wqc-orchestrator` with the `MiningPool`: a family's needs are those of a client window of the same task, fixed at startup, with `max_qubit_capability` at least the family's qubits (a client window of a v2 leaf asks only the bid floor of qubits, since its rows bound what it takes, and that reading of §6.6 is unchanged); the record is read at the bid screen and again at dispatch, as it stands then, after the declared limit; a bid whose bid or record does not meet the family is dropped, and the dispatch refuses a node whose record does not; with the record's kept bids unread, no bid of the task is kept)* families of different sizes, dispatched by need (§6.4);
  - *(in `wqc-orchestrator` with the `MiningPool`; the exempt list: the candidates kept before each epoch's post while bootstrap lasts, the end epoch's kept for good once the `MiningPool` records it, published at the orchestrator's `GET /api/v1/pool/exempt`; once the epoch record (§6.6) is in place, the record of `e_end` is authoritative and the endpoint keeps returning the list; bonds: the withholding at `bond_share_bps` and the forfeits; caps: `cap_op` from the bond contract's completed count, with `cap_op0` and `cap_op_max` configured until they are set, the unbonded share of the planned count over the families the orchestrator issues, bonded operators served first, and no open task for an operator with a recorded exit)* bonds and caps, the ready count and total stake for the end of bootstrap, the published list of exempt operators, and `required_stake = S_min` on open tasks from the recorded epoch;
  - *(in `wqc-orchestrator` with the `MiningPool`)* the open-task receipt fields.
  - *(in `wqc-orchestrator`; the ready count and the total stake are posted with each epoch when the `MiningPool` is configured)* the stake ledger mirrored from the `StakeVault` (finalized events, resume from the last block, comparison with the vault), no reservation from a pending withdrawal, free stake at least 0, operator keys refused unless canonical and not of small order (§4), bids above `S_bid_max` refused (with [`p2p-protocols.md`](p2p-protocols.md) §5's bid stake rule), aged free stake for the ready count, aged stake for the total stake and the exemption, and the stake forfeit entries with `fee` covered by free stake and the pending withdrawal (with `SettlementV5`: an entry per operator and task in the settlement commitment, its stake held until the vault's forfeit is taken in, the task is finalized or reverted, or no forfeit can land any more: the task is past its last deadline (`EscrowLocked` past `lockedAt + escrowTimeout`, or `SettledCommitted` past `deadline + finalizeGrace`), or never locked on chain within 7 days).
- **Capacity verification** (§6.3) *(in `wqc-orchestrator` with the `MiningPool`: the samples of every family together, each with its family in the rate-samples file)*: the speed samples and `G_raw`.

---

## 7. Worked examples

### Small circuit

2 qubits, 1 gate, 4 trace rows, BaseFee $= 0.001$ WQC/gas, `security_level = normal` (`fri_bps = 10000`):

```
Gas        = 6
TotalFee   = 0.006 WQC
R_compute  = 0.0012 WQC (per majority node, required_votes = 2)
R_pcs      = 0.0024 WQC
Burn       = 0.0012 WQC
```

The same circuit at `high` (`fri_bps = 20000`) has TotalFee $= 0.012$ WQC. At `low` it is $0.003$ WQC. At `ultra` it is $0.015$ WQC.

### v2 leaf

A `statevector_scalar` v2 leaf on 14 qubits (gas 1345, §2), BaseFee $= 0.001$ WQC/gas, `security_level = normal`:

```
Gas        = 1345
TotalFee   = 1.345 WQC
R_compute  = 0.538 WQC (per majority node, required_votes = 2: 80% shared)
R_pcs      = 0
Burn       = 0.269 WQC
```

### Contraction proof jobs

A 2D 8×8 grid of depth 12, sliced on 2 edges into 4 slices ([`contraction-tree.md`](contraction-tree.md) §3.3). One slice's proof tree has $T_{\mathrm{above}} = 3.53 \cdot 10^{8}$ and $F_{\mathrm{above}} = 4.71 \cdot 10^{10}$, and needs $m = 54$ primes. The cost model puts a prime at $t = 3\,(8.6\,T + 0.068\,F)$ ns $\approx 18.7$ s, so a job takes at most $\lfloor 600 / 18.7 \rfloor = 32$ primes, and the slice gets $\lceil 54 / 32 \rceil = 2$ jobs of 27. BaseFee $= 0.001$ WQC/gas:

```
Gas_cproof      = ⌈2 · 27 · (3.5309·10^8 + ⌈4.7086·10^10 / 128⌉) / 2^20⌉ = 37128 per job
TotalFee_cproof = 37.128 WQC per job, 297.024 WQC for the task's 8 jobs
R_cproof        = 29.7024 WQC per job
Burn_cproof     = 7.4256 WQC per job
```

The model puts a job at 8.4 minutes and a slice at 17. The gas, at 80 gas a second, counts 7.7 minutes a job. One slice measured 15 minutes on one x86 thread.

### ~26-qubit slice (`sample_counts` / `expectation`)

Dense workspace. `security_level = normal`, fewer than 1,024 shots and fewer than 64 Pauli terms, so `SampleCost` and `ObservableCost` are 0:

```
VRAM_MiB = 1024, GateCount = 50, TraceRows = 51
Gas      = 1125
TotalFee = 1.125 WQC
```

`high` on the same slice is $2.25$ WQC. The client's per-slice bound is the TotalFee itself, so `high` escrow is twice `normal`.

A 50-qubit scalar slice at χ = 128 has workspace $\lceil 50 \times 128^{2} \times 32 / 2^{20} \rceil = 25$ MiB. A scalar parent whose circuit is a chain, and which fits in 2048 qubits, is one slice. A 50-qubit scalar whose widest site-order cut has width above 128 is still one slice when a time split fits; it is rejected when that cutwidth exceeds χ and neither an exact tree nor a time split fits (§3.1). Dispatch still uses each bid's `max_mps_qubits` for the memory stop; the bond stop is that cutwidth / time-split plan ([`mps-scalar.md`](mps-scalar.md) §5).

---

## 8. See also

- [`architecture.md`](architecture.md) §6–8 — trust, settlement contract, migration
- [`architecture-current.md`](architecture-current.md) §4 — live Redis / env / HTTP / receipt wiring
- [`contraction-tree.md`](contraction-tree.md) — scalar whose `VRAM_MiB` is the tree peak and whose `estimated_slices` is 1, or `2^k` for a tree with `k` sliced edges
- [`zk-SNARK.md`](zk-SNARK.md) — SNARK wrap for on-chain validity finalize
- [`../whitepaper/WHITEPAPER_0.6_en.md`](../whitepaper/WHITEPAPER_0.6_en.md) §4 — supply, burn narrative, vesting; §4.1.3 — principles of the Mining Pool release (§6)
