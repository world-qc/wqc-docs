# Circuit payload semantics

- **Status:** Working spec — payload contract
- **Tier:** B (implementation snapshot)
- **Verified:** 2026-12-14
- **Verified against:** `wqc-orchestrator@9cf4e57` `wqc-core@2d36217` on `main` (§1, a gate naming one qubit twice is refused at submit, quote and in wqc-core; §7, an `expectation` task's Pauli terms are timed and bounded at 60 s). Prior snapshot: `wqc-orchestrator@3d0bfcd` on `main` (§5, a mid-circuit task without noise or a v2 leaf whose result floor exceeds 32 MiB is refused at submit and quote). Prior snapshot: `wqc-orchestrator@4509359` on `main` (§5, a terminal task without a v2 leaf takes at most 5 × 10^8 shots; §6, the time to prove a trajectory is in work-budget.md). Prior snapshot: `wqc-orchestrator@a8d1832` on `main` (§1.1, the orchestrator builds no trap circuits). Prior snapshot: `wqc-orchestrator@94932cd` on `main` (§3 `expectation` votes also match the amplitude). Prior snapshot: `wqc-core@d414fe2` on `main` (§6 a readout error flips the recorded bit only; the depolarizing Pauli). Prior snapshot: `wqc-orchestrator@2a0783c` `wqc-core@40dc519` on `main` (§5 and §6, a noisy `sample_counts` circuit is sampled per shot, at most 20 qubits, its shot time by width, bit 12); `wqc-orchestrator@e016b2a` `wqc-core@06dc4ca` on `main` (§5 the bond of a v1 sub-task); `wqc-orchestrator@cedc47b` `wqc-core@88729c6` `wqc-node@fe43147` on `main` (§3 a `sample_counts` slice has no `complex_result`; §3.2 numbers in hashed JSON). Prior snapshots: `wqc-orchestrator@ff2db28` `wqc-core@9ee4825` `wqc-stark-engine@2dafce2` on `main` (§5 limits of a task without a v2 leaf); `wqc-orchestrator@6fb82cc` `wqc-core@9ee4825` on `main` (§3 and §7: `statevector_scalar` and `expectation` take unitary circuits only); `wqc-core@4e650eb` on `main` (§1 `RESET` discards the qubit's value); `wqc-orchestrator@c075f0c` `wqc-core@447c795` on `feature/request-size` (§5 body limits); `wqc-orchestrator@9f539f6` `wqc-core@f162911` `wqc-node@2718da4`
- **Audience:** Client developers, and implementers of the submit / dispatch / compute path
- **Related:** `wqc-orchestrator/openapi/openapi.yaml`, `wqc-core/openapi/openapi.yaml`, `wqc-core/doc/trace-spec.md`, [`spec/zk-STARK.md`](zk-STARK.md), [`spec/OpenQASM.md`](OpenQASM.md)

## Scope

This document is the source of truth for the **meaning** of a circuit payload: the gate
grammar, measurement rules, output modes, determinism guarantees, and scale limits that
hold across the whole pipeline.

The **structural** contract of each HTTP surface — required fields, types, status codes —
lives in the OpenAPI file of the repository that implements it. Those specs cite this
document rather than restating it:

| Surface | Structural spec |
|---------|-----------------|
| Client → orchestrator (`POST /api/v1/submit`) | `wqc-orchestrator/openapi/openapi.yaml` |
| Client → orchestrator (`POST /api/v1/qasm/translate`) | `wqc-orchestrator/openapi/openapi.yaml` |
| Node → core (`POST /compute`) | `wqc-core/openapi/openapi.yaml` |

Orchestrator → node dispatch is not HTTP; it is a signed binary `SubTask` frame over
libp2p, documented in `wqc-orchestrator/internal/domain/task/wire.go`.

## 1. Gate grammar

A circuit is a JSON array of gates. Each gate is an adjacently tagged object: `type`
selects the operation and `params` carries its operands.

| `type` | `params` shape | Meaning |
|--------|----------------|---------|
| `H` `X` `Y` `Z` `S` `T` | qubit index | Single-qubit unitary |
| `RESET` | qubit index | Reset the qubit to \|0⟩: its value is discarded, as if it were measured without recording the outcome and flipped to \|0⟩ on 1 |
| `CNOT` `CZ` | `[control, target]` | Two-qubit unitary |
| `CCNOT` | `[control_1, control_2, target]` | Toffoli |
| `RX` `RY` `RZ` | `[qubit, theta_radians]` | Rotation; `theta` is a float |
| `MEASURE` | `{ "qubit": q, "cbit": c }` | Z-basis measurement into a classical bit |
| `IF` | `{ "cbit": c, "value": 0\|1, "gate": <gate> }` | Apply the nested gate when `classical[c] == value` |

Qubit indices are **global** (relative to the submitted `qubit_count`) in a client
payload. Submit and quote refuse with `400` a gate that names a qubit at or above
`qubit_count`, or names its qubits in none of the shapes above (too few operands
included), the gate nested in an `IF` and `MEASURE`'s qubit included. They refuse a gate that names
one qubit twice (`CNOT [1, 1]`, `CCNOT [0, 0, 1]`) as well, and so does `wqc-core`: the qubits of
one gate are distinct. After slicing they are **local** to the compact register, so the same gate list
carries different indices at different pipeline stages.

### 1.1 Two `params` dialects

Single-parameter gates (`H`, `X`, `Y`, `Z`, `S`, `T`, `RESET`) have two wire forms, and
only the client accepts both. Everything after the orchestrator's intake uses the bare
form, the **canonical** one.

| Stage | `{"type": "H", "params": 0}` | `{"type": "H", "params": [0]}` |
|-------|------------------------------|--------------------------------|
| Client → orchestrator | accepted | accepted |
| Orchestrator → node (dispatch) | always | never |
| Node → core `/compute` | accepted | **rejected** (node: validation error; core: `400`) |

The orchestrator canonicalizes the submitted circuit once, at intake: every one-element
`params` array becomes its value, recursing into `IF.params.gate`. The gates it builds
itself (slicing, basis rotations, OpenQASM lowering) are canonical from the start,
so every dispatched circuit, the dispatch signature and the state-vector leaf's circuit
(`wqc-sv-stark`'s `wire::parse_circuit`) see one form. Core deserializes into a Rust enum
whose single-parameter variants take a scalar, so an array is a type error there; the
node refuses a one-element array before calling core.

**Client guidance:** either form is fine for `POST /api/v1/submit`; the curated examples
under [`examples/circuits/`](../examples/circuits/) use the array form.

**Implementer guidance:** anything that calls core `/compute` directly — test harnesses,
debugging scripts, alternative node implementations — must emit the bare form. Do not
copy a client payload straight through.

## 2. Measurement

`MEASURE` is **Z-basis only**. There is no basis parameter.

To measure in another basis, rotate first:

| Target basis | Insert immediately before `MEASURE` |
|--------------|--------------------------------------|
| X | `H` on the same qubit |
| Y | `RX` with `theta = -π/2` on the same qubit |

For `expectation` mode, do not rotate — put `X` or `Y` directly in the observable label.

Reference payloads live in [`examples/circuits/sample/`](../examples/circuits/sample/)
(X/Y basis histograms) and [`examples/circuits/expectation/`](../examples/circuits/expectation/).

### 2.1 Terminal vs mid-circuit

A circuit uses **mid-circuit semantics** when it contains `RESET`, `IF`, or any unitary
gate after the first `MEASURE`. Otherwise its measurements are **terminal**.

**Measured qubits are frozen.** After a `MEASURE` of qubit `q`, no gate may act on `q`, as
target or control and including the gate inside an `IF`, until a `RESET` of `q`. A circuit
that does is invalid: the orchestrator rejects such a gate at submission, whether plain or
inside an `IF`, and wqc-core (and the state-vector leaf's reader) reject the circuit when it is
executed. `MEASURE` of an already measured qubit is allowed and reads the same value.

The distinction is not cosmetic — it selects the execution and proving strategy:

| | Terminal | Mid-circuit |
|--|----------|-------------|
| Sampling, v1 | Born probabilities from the contracted statevector | Per-shot trajectory simulation |
| Proof tail, v1 | Born distribution segment | Trajectory segment |
| v2 (when the circuit has a state-vector leaf) | State-vector leaf over the circuit | State-vector leaf over the circuit rewritten with measurements deferred (capability bit 6) |
| Qubit limit | bounded in practice by statevector width (v2: 16) | **hard limit of 20** (v2: 16 with ancillas) |

Either kind of `sample_counts` circuit is proved by a state-vector (v2) leaf when it has one
([`p2p-protocols.md`](p2p-protocols.md) §6.1): a mid-circuit circuit is then rewritten into
unitary gates and terminal measurements ([`zk-STARK.md`](zk-STARK.md) §6.5), and its counts come
from the leaf's sampler, not the per-shot simulation, from the same distribution. The v1 rows
apply otherwise.

## 3. Output modes

`output_mode` selects what the task returns and what the STARK binds.

| Mode | Returns | `output_result_hash` binds |
|------|---------|----------------------------|
| `statevector_scalar` (default) | Amplitude at \|0…0⟩ on free wires | Canonical `ComplexResult` JSON |
| `sample_counts` | Shot histogram and `shots` | Canonical counts JSON |
| `expectation` | Expectation value per observable `id` | Canonical expectation JSON |

In every mode the unitary execution trace is what the leaf STARK proves. The output mode
only changes which result digest is bound into the public inputs.

`statevector_scalar` and `expectation` take unitary circuits only: they reject `MEASURE`,
`RESET` and `IF`. `expectation` also requires `observables`. `sample_counts` requires at
least one `MEASURE`,
plus `classical_bit_count` and `shots`.

A node's response carries `complex_result`, the |0…0⟩ amplitude, in every mode
([`p2p-protocols.md`](p2p-protocols.md)). The result manifest the client reads
carries it for `statevector_scalar` and `expectation` only. For `expectation` the
quorum compares it as well as the values, so the manifest carries the amplitude the
majority reported. A `sample_counts` slice
has the counts and no `complex_result`: the quorum compares counts only, and under
mid-circuit semantics the node's amplitude is that of the circuit without `MEASURE`,
`RESET` and `IF`.

### 3.1 `counts` key order

Histogram keys are bitstrings in **Qiskit order**: the **rightmost** character is
`cbit 0`. A two-bit register where `cbit 0 = 1` and `cbit 1 = 0` is the key `"01"`.

Classical bits never written by a `MEASURE` are `0`.

### 3.2 Numbers in hashed JSON

The Rust side (`wqc-core`, `wqc-node`) and the orchestrator write a float the same way
wherever the bytes are hashed or signed: the canonical `ComplexResult` and expectation
JSON, the probabilities of the distribution binding, and the observable coefficients
in the dispatch and in `observable_spec_hash`.

| Value | Written as | Examples |
|-------|------------|----------|
| An integer of magnitude at most 2^63 | One decimal place | `1.0`, `-0.0`, `1000000.0` |
| Any other finite value | The shortest decimal that reads back as the same `f64`, with no exponent | `0.00005`, `1234567.5`, `10000000000000000000` |

When two shortest decimals are equally close to the value, the one larger in magnitude
is written (`71897909077.64063`, not `…062`). This is Rust's `{}` for `f64`, with
`{:.1}` for integers (`format_go_float`). An exponent form such as Go's `%g`
(`5e-05`) gives a different hash.

## 4. Determinism and quorum

`sample_counts` is reproducible by construction. The client does **not** supply a seed:
the orchestrator generates `sample_seed` from a CSPRNG at submit time and copies it into
every sub-task. All workers on a slice therefore sample the same histogram.

This is what makes shot-based results consensus-checkable:

| Mode | Quorum comparison |
|------|-------------------|
| `statevector_scalar` | Real and imag snapped to a 1e-6 grid, then exact match |
| `expectation` | Each value snapped to that same grid, then exact match |
| `sample_counts` | **Exact** histogram match. Terminal shots are drawn from Born probabilities of the statevector after the same 1e-6 snap, under the shared seed |

A worker returning a differently-seeded or noisy histogram fails quorum. This is also
why `noise_model` weakens the proof — see §6.

The snap alone would not make honest nodes agree: a value next to a grid boundary rounds
to either side when two platforms differ in its last bit. A v1 leaf's `f64` result on the
CPU backend (the default) is therefore the same bits on every platform: rotation
`sin`/`cos` and complex magnitudes come from the pure-Rust `libm` crate, and a matrix
product sums each entry in order of the shared index, without FMA. The optional WebGPU
backend merges MPS sites in `f32` and does not have this property.

## 5. Scale limits

| Limit | Value | Where enforced |
|-------|-------|----------------|
| `classical_bit_count` | `1..=16` | Submit validation |
| Mid-circuit or noisy `sample_counts` qubits | `<= 20` | Submit validation (the task's qubits) and core (the sub-task's, idle wires dropped) |
| `sample_counts` and `expectation` without a v2 leaf: qubits, idle wires not counted | `<= 20` (`400` above) | Submit and quote; core projects the full state vector |
| `sample_counts` without a v2 leaf, noise or mid-circuit semantics: qubits the counts read | `<= 4` (`400` above) | Submit and quote; the distribution proof's leaf PCS |
| Submit request body | `<= 8 MiB` (`413` above) | Orchestrator, before any task or escrow |
| Request body to wqc-core | `<= 16 MiB` (`413` above) | wqc-core; a dispatch adds the contraction tree and site order to the circuit |

The bit and qubit limits come from probability-table enumeration and dense trajectory
state, not from the STARK. Large sliced workloads should use `statevector_scalar`, which
has no such cap.

A v2 leaf (zk-STARK §6.4) takes `sample_counts` without noise of at most 65,536 shots and 16
classical bits, and `statevector_scalar` and `expectation` without noise, on at most 20
qubits with its ancillas (16 where wide leaves, bit 9, are off). Any other task runs as a v1 sub-task, with two more limits:

- **Qubits.** The node computes `sample_counts` and `expectation` on the full state
  vector, so their qubits, idle wires not counted, are at most 20.
- **Bond.** The node runs a v1 sub-task as one MPS sweep at the χ its cut width asks, at
  most 512 ([`mps-scalar.md`](mps-scalar.md) §2), and never truncates it (§5.3 there). A
  circuit whose bond exceeds 512 is not refused at submit, since the cut width only bounds
  the bond from above; every node fails it, and the task is refunded.
- **Qubits the counts read.** A `sample_counts` task without noise or mid-circuit
  semantics carries a distribution proof with one bucket per possible outcome. Each
  classical bit holds the qubit its last `MEASURE` reads, so for d distinct such qubits
  there are at most K = 2^d outcomes. Its leaf PCS takes a trace of width 3K + 3 of at
  most 68, so d is at most 4.

Above 65,536 shots a task runs as v1. Measured only at the end, it takes at most
5 × 10^8 shots, since the orchestrator draws each vote's shots again to verify it; run
once per shot, as many as its sub-task's time allows ([`work-budget.md`](work-budget.md)
§2). A mid-circuit task without noise that runs as v1 has its trajectory proved, and
the proof carries the state of 2^n amplitudes (16 bytes each, base64 in the result) of
each distinct state a `MEASURE` draws from, at least one per qubit measured; a result
may not exceed 32 MiB, so such a task on 20 qubits measures at most one distinct qubit. How many
states branching outcomes add depends on the outcomes, so a task under that floor can
still fail on every node for its size, and is refunded. Submit and quote
refuse a task over these limits with `400`, before any escrow, at every security level.
These are limits of the current v1 computation, not of the payload: a v1 expectation
computed on the MPS and a leaf PCS for wider Born traces would lift them.

The body limits keep a circuit the orchestrator accepts within what every node's core
reads. 8 MiB holds about 160,000 rotations (one with a 17-digit angle is about 50 bytes of
JSON).

## 6. Optional noise model

`noise_model` applies simulator noise to `sample_counts`, drawn per shot. A noisy circuit is
sampled one shot at a time on the dense state, whether it measures mid-circuit or only at
the end, so it has at most 20 qubits and its shots cost time as a mid-circuit circuit's do:
a shot applies each gate to all 2^qubits amplitudes. The orchestrator gives a shot the
larger of 2 ms and 6 ns per gate and amplitude, and refuses a task whose sub-task would
need more than one may take ([`work-budget.md`](work-budget.md) §2, which also gives the
time to prove a mid-circuit circuit without noise). At 20 qubits that leaves
a few hundred shots at most.
A noisy circuit that measures only at the end goes only to nodes with bit 12
([`p2p-protocols.md`](p2p-protocols.md) §4). A model with neither field set is no noise.
A field set to `0` still makes the circuit noisy: it is sampled shot by shot as above,
so its counts can differ from those of the same circuit and seed without a model, though
both sample the same distribution.
Other output modes ignore it.

| Field | Meaning |
|-------|---------|
| `depolarizing_p` | Probability of a random Pauli after each single-qubit gate |
| `readout_error` | Probability of a classical bit flip after each `MEASURE` |

Both are probabilities in `[0, 1]`.

- **Depolarizing.** After each single-qubit gate (`H`, `X`, `Y`, `Z`, `S`, `T`, `RX`, `RY`,
  `RZ`, including one inside an `IF` that fires), with probability `depolarizing_p` the shot
  applies `X`, `Y` or `Z` to that qubit, each with probability 1/3. Multi-qubit gates add no
  noise.
- **Readout error.** The qubit collapses onto the outcome it measured. With probability
  `readout_error` the classical bit records the other value. `IF` and the counts read the
  recorded bit. The qubit's state, and any qubit entangled with it, follow the measured
  outcome. On a Bell pair, each bit flips on its own, so the two bits disagree with
  probability `2p(1-p)`.

Noise is **not bound into the STARK**. A noisy run downgrades the distribution binding to
unbound, so the transcript no longer certifies the histogram. Treat `noise_model` as a
research and simulation feature, not a verifiable production mode.

## 7. Observables

For `expectation`, each observable is a named Pauli sum `O = Σ coeff_k · P_k`.

Each term has a `label` and a complex `coeff`. The label is a Pauli string over the
alphabet `I`, `X`, `Y`, `Z`, and its **length must equal `qubit_count`**.

Labels use the **same Qiskit order as `counts` keys**: the **rightmost** character
applies to **qubit 0**. So on a two-qubit register, `"IX"` means `X` on qubit 0 and
identity on qubit 1.

The value of a term is `⟨ψ|P|ψ⟩` on the final state `ψ`. Writing `P|i⟩ = phase_i |P(i)⟩` for
basis state `i` (`X` and `Y` flip a bit; `Z` gives −1 on a set bit; `Y` gives `i` on a clear
bit and `−i` on a set one), it is `Σ_i conj(ψ_{P(i)}) · phase_i · ψ_i`. The sum is real; an
observable's value is `Σ coeff_k · ⟨ψ|P_k|ψ⟩`, so its imaginary part comes from the
coefficients only. Results are on the `1e-6` grid of [§4](#4-determinism-and-quorum).

Observable `id` must be unique within a request, and results are keyed by it. It is 1 to
64 characters of `A`–`Z`, `a`–`z`, `0`–`9`, `_`, `.` and `-`: the canonical observable and
expectation JSON write ids as keys without escaping, so an id has nothing to escape. An
observable with no terms, an unknown Pauli character, or a length mismatch is rejected.
`expectation` also forbids `MEASURE`, `RESET` and `IF` gates entirely.

Each term reads the whole state: on every node of a v1 sub-task, and for a state-vector
leaf both on the node, after its proof, and in the orchestrator, from the state the leaf
returns. The orchestrator gives the terms 5 ns per term, amplitude and qubit, over the
qubits the circuit uses, adds that to the sub-task's timeout, v1 or v2 leaf, and refuses
at submit and quote a task whose terms need more than 60 s (about 11,000 terms on 16 qubits,
570 on 20; [`work-budget.md`](work-budget.md) §2).

## 8. OpenQASM linear subset

`POST /api/v1/qasm/translate` and the `openqasm` field on `POST /api/v1/submit`
lower OpenQASM 2.0 / 3.0 **straight-line** programs into the gate list in §1.
The orchestrator does this before `ValidateSubmitRequest`. `wqc-core` still
receives the lowered JSON only. Which programs are accepted, and which are
refused with no circuit, is [`OpenQASM.md`](OpenQASM.md).

Registers flatten in declaration order. `q[0]` is qubit 0 and `c[0]` is cbit 0,
which matches the Qiskit bit order in §3.1. `include` is accepted only as the
markers `stdgates.inc` and `qelib1.inc`; the file is not opened.

| Source | Emitted JSON |
|--------|----------------|
| `h` `x` `y` `z` `s` `t` `rx` `ry` `rz` `cx` `cz` `ccx` `measure` `reset` | The native gate. `cx` / `ccx` become `CNOT` / `CCNOT`. |
| `sdg` | `Z`, then `S` (phase-exact for `statevector_scalar`) |
| `tdg` | `Z`, then `S`, then `T` |
| `swap` | three `CNOT`s |
| `id` / `i` | dropped |
| `barrier` | dropped, with a warning |

Angles are radians. `pi`, `+ - * /`, and OpenQASM 3 `const` names fold at
translate time. Function calls do not. `S` is not rewritten as `RZ(π/2)`:
core `RZ` carries a global phase that `statevector_scalar` returns.

A `gate` or `def` whose body is straight-line (the same statements as a
program) is inlined, including calls to other inlineable definitions.
A `def` call may place every argument in one parenthesis list when that
`def` appears earlier in the source; gate-style calls (`name(angles) q0, q1`)
work in either order. `opaque`, a body that contains control flow, and a
recursive definition are rejected as `QASM_CUSTOM_GATE`.

`while`, `for`, `if`, `extern`, `defcal`, pulse, and gates outside the table
(`sx`, `u3`, controlled rotations, `rxx`, …) are rejected with no circuit. A
program that lowers to an empty list is rejected.
Escrow uses the lowered gate count, not the source statement count.

Examples: [`examples/circuits/qasm/`](../examples/circuits/qasm/).
