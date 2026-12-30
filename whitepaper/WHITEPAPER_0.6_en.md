# World Quantum Computer (WQC) v0.6

### ~ A Decentralized Quantum Simulation Protocol to Shatter Centralized Hegemony ~

*Version 0.6, December 2026*

**Abstract.** World Quantum Computer (WQC) is a peer-to-peer protocol for quantum-circuit simulation. Clients pay to have circuits simulated. Independent worker nodes compute the results on ordinary hardware and prove their work, and a result is accepted on proofs, on agreement between nodes, and on stake that a dishonest node loses. The useful computation itself takes the place of the hash puzzles of Proof of Work. This paper sets out why such a network is needed, how it computes and verifies, how the \$WQC token pays for it, and how it grows into a network without a central operator. It describes the design; §5 says how much of it runs today. The exact rules are in the protocol specifications: [economics](https://github.com/world-qc/wqc-docs/blob/main/spec/economics.md), [zk-STARK](https://github.com/world-qc/wqc-docs/blob/main/spec/zk-STARK.md), [zk-SNARK](https://github.com/world-qc/wqc-docs/blob/main/spec/zk-SNARK.md), and [architecture](https://github.com/world-qc/wqc-docs/blob/main/spec/architecture.md).

---

## 1. Preface: Rebellion Against Quantum Hegemony (Anti-Hegemony)

### 1.1 The Centralized Quantum Hegemony and Its Threat

Throughout the history of modern computing, the internet and cryptography have served as shields protecting individual sovereignty and privacy. Yet the "dawn of quantum computing" we face today carries an acute crisis of centralization—one that threatens to overturn the decentralized balance of power built over decades.

Developing and operating practical quantum computers (QPUs) requires capital investments on the order of billions of US dollars, dilution refrigerators that maintain millikelvin temperatures, and highly specialized academic teams. These physical and economic constraints have produced an **oligopoly of quantum computing resources** dominated by a handful of nation-states, national-scale technology giants (Big Tech), and military-industrial complexes.

The future this monopoly portends is censorship of scientific freedom and the entrenchment of inequality. Access to the computational power that will decide "the next century of wealth and security"—new drug discovery, breakthrough molecular simulation of novel materials, financial market optimization, and the breaking of public-key cryptography (RSA, elliptic-curve cryptography, and the like) that underpins modern secure society—is now fully controlled by the private clouds of gatekeeping monopolists. They hold the power to vet **who** computes and **for what purpose**, and to block or censor any computation that conflicts with their interests or national strategy at any time.

World Quantum Computer (WQC) is an explicit rebellion against this privileged-class **quantum hegemony**—an open-source protocol that achieves the **democratization of computational resources** through cryptoeconomics.

### 1.2 Breaking Physical Limits: From One Giant Machine to a Planetary Nervous System

Centralized players are obsessed with manufacturing "a single giant machine" loaded with ever more physical qubits. Yet scaling superconducting circuits, ion traps, and similar hardware hits exponential physical limits—the memory wall and the hardware wall—in noise (decoherence) control and manufacturing cost.

The WQC protocol abandons the dogma of building one physically perfect computer. Instead, it takes the approach of **cryptographically connecting all existing computing devices on Earth**—commercial GPUs, SoCs with unified memory, surplus data-center capacity—and transforming them into **a single distributed nervous system**.

Throughout human history, only a tiny privileged class could own supercomputers or physical quantum machines. WQC makes the very concept of "owning a computer" obsolete. People around the world contribute hardware to the protocol and share one another's compute power; the participants of the network **become the computer itself**. That is WQC's ultimate vision.

> **"We are the Computer."**
> (We do not own the computer. We **are** the computer.)

---

## 2. Physical and Structural Challenges to Solve

Contemporary computing science and the ecosystem of distributed ledger technology (DLT) face three seemingly insurmountable barriers. WQC defines these not merely as technical hurdles but as **structural defeats** that block the expansion of human intelligence—and seeks to dismantle them.

### 2.1 Censorship of Abundance: Oligopoly of Access and the Privatization of Science

Physical quantum processing units (QPUs) operated by centralized firms such as IBM, Google, and Rigetti—or petascale simulation clouds owned by Big Tech with thousands of nodes—have become fully **closed gardens (censored spaces)**.

Access requires not only exorbitant usage fees but also passing the **purpose-of-use reviews** imposed by providers. This is serious censorship against the essence of scientific inquiry: **freedom and anonymity**.

For example, researchers affiliated with certain nations or regions, or DAOs (decentralized autonomous organizations) pursuing open-source development of alternative energy or new drugs that conflict with corporate interests, live under the constant risk of having access cut without notice. When the source of wealth and intelligence—computational resources—is controlled by corporate will, the result is structural **censorship of abundance** that slows scientific progress.

### 2.2 The Memory Wall: Exponential Explosion of the State Vector

The most classical yet destructive approach to simulating quantum computation on general-purpose hardware is **state vector simulation**. To track the full quantum superposition (all probability amplitudes) of $n$ qubits, this method must materialize $2^n$ complex numbers in memory.

Memory demand grows **exponentially** with qubit count.

| Qubits ($n$) | Required Memory | Hardware Limit |
| --- | --- | --- |
| **30 Qubits** | ~16 GiB | Typical consumer PC ceiling |
| **40 Qubits** | ~16 TiB | High-end data-center server clusters |
| **50 Qubits** | ~16 PiB | More than the memory of today's largest supercomputers (beyond practical limits) |

Building a single colossal supercomputer that can fully hold a state vector beyond 50 qubits is **physically impossible** under modern semiconductor physics and cost-effectiveness (ROI). This is **the Memory Wall**. Approaches that confine resources to one chassis or a closed cluster linked by a single high-speed internal bus have already hit theoretical limits.

### 2.3 The Futility of PoW: A Paradigm Shift from Thermodynamic Waste to Useful Work (PoUW)

Since the Bitcoin paper of 2008, Proof of Work (PoW) has proven the most robust method for eliminating centralized intermediaries and achieving trustless consensus. From a thermodynamic perspective, however, conventional PoW carries a fatal flaw.

Mining farms worldwide consume gigawatts executing **mathematically meaningless brute-force computation**: repeatedly changing a nonce until a hash function output meets a difficulty target. The resulting hash is consumed only to finalize the next block—dumping enormous heat and carbon into the environment while contributing **not a single bit** to human knowledge or scientific progress.

What is needed now is a paradigm shift that converts this thermodynamic waste into **useful work**—binding the security cost of maintaining the network directly to the executable cost of computations that advance humanity's frontier: quantum chemistry, cryptography, machine learning, and beyond (**Proof of Useful Work: PoUW**).

---

## 3. Technical Breakthrough: Hyper-Distributed Tensor Contraction

WQC overcomes the physical limits of holding quantum state vectors beyond 50 qubits by transforming quantum circuits into **tensor network (TN) representations** and applying **deterministic dynamic slicing**. This chapter defines the mathematical foundation by which tens of thousands of distributed Worker Nodes cooperatively compute a single massive quantum circuit in a **trustless** environment.

### 3.1 Tensor Network Slicing and Dynamic Optimization of Bond Dimension

Universal quantum circuit simulation beyond 100 qubits—the target of this protocol—is impossible even with all storage on Earth under conventional state vector methods. WQC makes it feasible through dynamic tensor network slicing.

Large quantum circuits are modeled not as state vectors loaded wholesale into memory, but as **collections of tensors**—gates as matrices, quantum states as indexed legs (dimensions). Simulating the full circuit reduces to **contraction**: collapsing tensor indices one by one.

The WQC Orchestrator analyzes the topology of the submitted circuit graph and dynamically identifies cut lines (slice axes) where **bond dimension** is minimized.

By fixing a specific index $i$ (dimension $d$) and splitting the circuit, **slicing** decomposes one colossal task into $d$ mutually independent **slice tasks**.

$$T_{\text{global}} = \sum_{k=1}^{d} T_{\text{slice}}^{(k)}$$

The greatest advantage of this mathematical decomposition is that **Worker Nodes require no real-time communication (synchronization)**. Each slice computes in parallel independently, enabling planetary-scale asynchronous grid computing unaffected by network latency.

The sum is over amplitudes, so it holds as written for `statevector_scalar`. Counts and expectation values are quadratic in the amplitudes, so those modes restrict which axes may be fixed (§3.4.2).

### 3.2 Deterministic Proof of Useful Work (D-PoUW)

WQC eliminates the power waste of nondeterministic hash brute force entirely. **The process of executing quantum simulation (tensor contraction) and cryptographically proving its validity** becomes the network's security anchor (PoUW).

Worker Node $n$ receives tasks not governed by luck but **deterministic** incentive rewards proportional to computational complexity and the cost of generating the zk-STARK proof $\pi$ that guarantees it. Client payment and worker receipt are related but not identical:

$$\text{Total Fee (Planck)} = \text{Gas}_{\text{quantum}}(C, \pi) \times \text{BaseFee} \times 10^{9} \times M_{\text{level}}$$

Where:

* $\text{Gas}_{\text{quantum}}(C, \pi)$: Endogenous **quantum gas** (dimensionless gas units) integrating memory and compute cost of contracting circuit $C$, plus algebraic cost (NTT, etc.) of generating zk-STARK proof $\pi$.
* $\text{BaseFee}$: Gas unit price in **Shannon per gas** ($10^{-9}$ \$WQC / gas), set by network-wide supply–demand. The factor $10^{9}$ converts Shannon→Planck so settlement math stays in Planck integers (§4.2).
* $M_{\text{level}}$: Multiplier of the security level the client chooses ($1$ at `normal`; §4.2).
* $\text{Total Fee}$: What the client pays for the task. It is escrowed at submission, and whatever is not spent is refunded.

Of each settled $\text{Total Fee}$, **20% is burned** and the remaining **80%** is the worker reward budget $R_{\text{net}}$, shared by the nodes that computed the result and the one node that delivered the proof data for it (§4.3).

ASIC resistance in the WQC network—preventing governance oligopoly by giant specialized miners—is permanently enforced not by artificial memory-hard functions but by two **endogenous hardware barriers**:

1. **Tensor Contraction Bottleneck (Tensor Access Phase)**:
   Contracting indices of huge tensors exhibits **low arithmetic intensity**—the ratio of random memory buffer access to FLOPs is extremely high. No matter how densely compute units are integrated, the **memory wall** makes memory bandwidth the bottleneck.
2. **Proof Generation Bottleneck (STARK Proving Phase)**:
   Encoding contraction validity as AIR (Algebraic Intermediate Representation) constraints, then running NTT (Number Theoretic Transform) and FRI polynomial interpolation via Plonky3 and similar stacks. This demands ultra-wideband memory space for permuting millions of elements at speed.

Mining ASICs optimized only for generic ALU density are completely disadvantaged in ROI versus manufacturing cost for terabyte-scale random access and wideband memory (HBM, etc.). Commercial high-end GPUs (NVIDIA RTX series, etc.) and consumer SoCs with wideband unified memory (Apple M series, etc.) therefore achieve the highest execution efficiency by design—**forcing hardware democratization**.

### 3.3 Deterministic Verification via zk-STARKs and Recursive Proof (Recursive Aggregation Pipeline)

Having the Orchestrator or Layer-2 smart contracts re-execute and verify each result from tens of thousands of nodes would instantly collapse the system. WQC resolves exploding verification cost through **recursive proof composition**.

Each Worker Node performs contraction on its assigned slice and simultaneously generates cryptographic proof $\pi_{\text{slice}}$ of mathematical validity. Binding the following **public inputs** into the STARK circuit prevents task substitution, wrong slice branches, data tampering, and theft (front-running) of other nodes' results:

$$\text{Public Inputs} = \{ \text{circuit\_id},\ \text{sub\_task\_id},\ \text{node\_id},\ \text{slice\_id},\ \text{output\_result\_hash} \}$$

Rather than verifying every $\pi_{\text{slice}}$ directly, the Orchestrator (or aggregator) performs **recursive composition** in a tree (Proof Tree): generating **one new proof that verifies the fact that proofs $\pi_1$ and $\pi_2$ are both valid**.

```mermaid
graph LR
    A1["Slice 1 Proof: π1"]
    A2["Slice 2 Proof: π2"]
    A3["Slice 3 Proof: π3"]
    A4["Slice 4 Proof: π4"]

    B1["Combined Proof: π_A"]
    B2["Combined Proof: π_B"]

    C1["Root Proof: π_Root<br>(Verified in O(1))"]

    A1 ---> B1
    A2 ---> B1
    A3 ---> B2
    A4 ---> B2
    B1 ---> C1
    B2 ---> C1
```

Through this compression pipeline, the validity of thousands or tens of thousands of node computations converges to a single root proof ($\pi_{\text{Root}}$).

Aggregation is designed in stages: starting from native leaf-level STARK verification, progressing to binary tree combination via Aggregation STARK that binds child proof digests, and ultimately reaching full in-circuit recursion. Off-chain verifiers (Orchestrator FFI, aggregators, clients) check $\pi_{\text{Root}}$ directly. For **on-chain** settlement, raw $\pi_{\text{Root}}$ remains too large for L2 gas at current profiles; Layer-2 therefore verifies a succinct **SNARK wrap** $\pi_{\text{snark}}$ of that root (§3.5), not the STARK blob itself. Exploiting mathematical asymmetry—heavy generation, instant verification—WQC gains overwhelming scalability.

#### 3.3.1 Why a Stranger's Result Can Be Trusted

Anyone may run a Worker Node, so the protocol does not rest on any single check. It combines three:

* **Proof**: Where a leaf proof binds the result itself, a false result does not verify, however many nodes claim it.
* **Agreement**: Above the lowest security level, independent nodes compute the same task, and a result is accepted only when the required number of them match. The Orchestrator also recomputes selected tasks itself and compares. The lowest level, with a single node, is offered only where the result can be verified without agreement.
* **Stake**: A node locks \$WQC to take a task. A node that returns a wrong result, or none in time, loses that stake and part of its balance. Everything confiscated is burned, so nobody profits from another's penalty.

Proofs bind the results of circuits small enough for a full state vector today. Above the lowest security level, they also bind a network tree's amplitude, defined as the exact contraction of its rounded leaves, when the tree meets the proof's conditions ([zk-STARK specification](https://github.com/world-qc/wqc-docs/blob/main/spec/zk-STARK.md), §6.8). Other results rest on agreement and stake. Extending that coverage is ongoing work (§2.4).

### 3.4 Execution Model: Practical Quantum Algorithms and Deterministic Sampling

The domain of useful work (PoUW) that WQC targets is not limited to computing a specific amplitude of a single quantum state vector. Applying practical algorithms such as VQE for molecular energy calculation, QAOA for combinatorial optimization, and dynamic circuits for quantum error correction to real-world problems requires an execution model that treats the resulting **measurement histograms** and **expectation values** as deterministic quantities free of probabilistic fluctuation.

Distributed networks, however, cannot satisfy this requirement straightforwardly. Even when different nodes compute the same circuit, a unified verification framework is needed to handle the probabilistic nature of quantum sampling, the destruction of quantum correlations by measurement gates, and conditional branching within circuits. WQC resolves this challenge through the following four components.

#### 3.4.1 Polymorphic Output Modes

What constitutes the result of a quantum circuit computation differs entirely depending on the algorithm's purpose. VQE requires the **expectation value of a Hamiltonian**, QAOA is decided by the **frequency of measured bit strings**, while amplitude-focused workloads need a **single complex probability amplitude** at a specific register.

Rather than forcibly stuffing these into a single data format, WQC provides three output modes optimized for each use case. Each mode produces its own **leaf STARK** (and optional auxiliaries); `statevector_scalar` is the lightest path, not the only leaf type.

* **Statevector Scalar Mode (`statevector_scalar`)**: Pinpoint-contracts the complex probability amplitude corresponding to a specific register (e.g., $|0\rangle^{\otimes n}$). The lightest leaf prove/verify path—no Born / histogram auxiliary.
* **Measurement Sampling Mode (`sample_counts`)**: Performs deterministic pseudorandom sampling for a specified number of trials (`shots`) on measurement gates, generating bit-string occurrence frequencies (histograms). By chaining the seed value, different nodes agree on an identical histogram. Leaf proofs include Born-rule binding (`DistributionAir`).
* **Observable Expectation Mode (`expectation`)**: For a Hamiltonian expressed as a linear combination of Pauli operators, algebraically computes the expectation value directly from the post-contraction state vector. Because this is not shot-based statistical estimation, consistent results are obtained across nodes even in a distributed environment.

#### 3.4.2 Measurement-Preserving and Observable-Preserving Slicing

Tensor network slicing (§3.1) shrinks the register a node must hold. However, indiscriminately fixing the qubit axes targeted by measurement destroys the quantum-mechanical superposition (coherence) of the measurement results, preventing correct sampling or expectation values. To resolve this trade-off, WQC imposes constraints on slice axis selection per output mode.

* **Measurement-preserving slicing**: In sampling mode, qubit axes subject to terminal measurement (`MEASURE`) are never sliced. Neither is any axis a gate acts on: fixing such an axis mid-circuit would drop its gates and the other branch of its superposition. Only idle axes are fixed. Each stays $|0\rangle$, so its single branch is the whole answer, and contraction runs on the measured state in full. A task whose remaining axes exceed Worker node memory is rejected, not approximated.
* **Observable-preserving slicing**: In expectation mode, the same rule keeps every axis on which the requested Pauli operators ($X, Y, Z$) act non-trivially and every axis a gate acts on. A wide circuit that touches only a few qubits is dispatched on that neighborhood alone. This allows circuits declared above 28 qubits.

#### 3.4.3 Trajectory Separation for Dynamic Quantum Circuits (Mid-Circuit Measurement)

Quantum error correction and quantum walk simulation require **dynamic circuits** that perform mid-circuit measurement and conditionally branch subsequent gates based on the result. Such destructive measurements, however, cannot be handled by existing STARK proof frameworks that assume purely unitary operations without measurement.

WQC solves this by fully separating **unitary traces** from **trajectory segments**. First, only the unitary portion with all destructive measurements removed is subjected to STARK proving. Then, the measurement events and classical register evolution occurring in each shot are independently bound as separate trajectory segments. By cryptographically chaining the state digest immediately before the first measurement (`unitary_link_digest`), consistency between the unitary proof and trajectory segments is guaranteed. This successfully integrates the validity of complex dynamic circuits containing classical conditional branching into the proof tree.

#### 3.4.4 PRNG Binding and Born Rule Zero-Knowledge Proof

The foundation of consensus lies in **deterministic verification**. Yet quantum-mechanical sampling is inherently probabilistic: if each node independently used physical randomness for measurement, even from an identical circuit and state, different nodes would generate different histograms. Quorum cannot be established under such conditions.

WQC resolves this dilemma of **deterministic consensus** and **probabilistic sampling** through a **deterministic resampling pipeline**.

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 500}}}%%
graph TD
    A["Unitary TN Contraction + STARK Execution Trace"] --> B["Born Probability Derivation (Deterministic)"]
    B --> C["PRNG(Seed) + Inverse CDF Sampling (Deterministic)"]
    C --> D["Deterministic Histogram (Quorum Agreement)"]
```

The concrete flow is as follows. The Orchestrator distributes a unique seed value (`sample_seed`) to all Workers. Each Worker runs inverse cumulative distribution sampling using deterministic pseudorandom numbers seeded from this value over the exact probability distribution (Born probabilities) obtained from tensor contraction. All Workers thereby derive an identical histogram.

Furthermore, that the probability distribution was correctly derived from the quantum state vector is attested as a partial zero-knowledge proof using a dedicated STARK circuit (`DistributionAir`). The client can mathematically verify that the presented sampling results contain no probability fluctuation or tampering, but are a deterministic outcome derived purely from the laws of quantum mechanics and the designated seed.

### 3.5 SNARK Wrap of $\pi_{\text{Root}}$ for On-Chain Validity

Recursive aggregation solves *verification fan-out*: one root STARK attests the whole task. It does not by itself solve *on-chain gas*. A production $\pi_{\text{Root}}$ is still far larger than what an L2 block can verify as a native STARK. WQC therefore inserts a **succinct wrap layer**:

$$\pi_{\text{Root}} \;\longrightarrow\; \pi_{\text{snark}}$$

An off-chain wrap prover produces $\pi_{\text{snark}}$, a **Groth16 argument over BN254** from one circuit that serves every task. Its public input is a digest that binds the task's sub-tasks, the nodes that proved them, their circuits, and their results, so a valid $\pi_{\text{snark}}$ shows that the root itself verifies. The L2 settlement contract checks only $\pi_{\text{snark}}$ and then pays, burns, and refunds atomically.

The wrap proves the computation, not the bookkeeping. The payouts are claims committed at settlement, and nodes check them against published evidence during a challenge window before they become final. The statement, the circuit, and the settlement rules are in the [zk-SNARK specification](https://github.com/world-qc/wqc-docs/blob/main/spec/zk-SNARK.md), §11.

```mermaid
graph LR
    R["Root STARK: π_Root"]
    W["Wrap prover"]
    S["π_snark Groth16"]
    L2["L2 Settlement<br>pairing verify + pay/burn"]

    R --> W
    W --> S
    S --> L2
```

---

## 4. Tokenomics & Governance

WQC's economic design is grounded in cryptoeconomics where token value is determined purely by the cycle of **computational resource provision and consumption**, completely excluding governance oligopoly by capital. To prevent rounding error and precision loss on computers, all currency and fee calculations in the protocol use 18-decimal fixed-point arithmetic (arbitrary-precision integers) without floating point.

#### Currency Unit System

Currency and economic value in this protocol are strictly defined and managed by three units:

| Unit | Symbol | Fraction of 1 \$WQC | Origin and Use |
| --- | --- | --- | --- |
| **WQC** | \$WQC | $10^{0}$ (1) | Base currency unit. |
| **Shannon** | \$sWQC | $10^{-9}$ (one billionth) | **Base unit for quantum gas (Gas Price).** (Named for Claude Shannon, father of information theory) |
| **Planck** | \$pWQC | $10^{-18}$ (one quintillionth) | **Absolute smallest unit in the protocol.** All code operates on **integers** in Planck units. (Named for Max Planck, whose natural units mark the smallest scales of physics) |

### 4.1 Supply Curve and Fair Launch Incentive Design

Total \$WQC supply is fixed at **210,000,000 \$WQC** (integer form: $210,000,000 \times 10^{18}$ Planck) with **no additional issuance under any circumstances**. The protocol adopts a **Pure Fair Launch** with no pre-sale or VC allocation.

To secure initial contributors and sustained ecosystem development, total supply is strictly allocated and locked by smart contract at the following ratios:

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 500}}}%%
graph LR
    TS["<b>Total Supply</b><br><small>210,000,000 $WQC</small>"]
    MN["<b>D-PoUW Mining Pool</b><br><small>Useful Work Mining Rewards</small>"]
    FD("<b>Foundation Allocation</b><br><small>Founder, Ecosystem & Reserve<br>5-year staged linear lock-up</small>"):::creamBox

    TS -->|85%| MN
    TS -->|15%| FD

    classDef creamBox fill:#FFFDF0,stroke:#E6DFB8,stroke-width:1px;

```

#### 4.1.1 Foundation Allocation Liquidity Restrictions (Vesting Contract Specification)

15% of total supply (31,500,000 \$WQC) is allocated to the **WQC Foundation**, to be established before mainnet, for sustained development funding and founder team incentives. To prevent sudden inflationary pressure on markets and align founder and community interests long-term, the following **linear vesting** is enforced by L2 smart contract:

* **Cliff**: For 12 months from network launch (Genesis), not a single Planck of foundation allocation may be withdrawn (fully locked).
* **Linear Release**: After cliff, liquidity unlocks evenly in Planck units over the remaining 48 months (5 years total), second-by-second (timestamp-dependent).

#### 4.1.2 Founder Mining (The Early Adopter Advantage)

In the earliest period after Genesis, when participation is lowest, the founding team may deploy compute resources (GPU/VRAM) and run D-PoUW under the same rules as everyone else, with no privileged access. As with Bitcoin, nodes that take early risk and support the network while it is small earn a larger share of its rewards.

#### 4.1.3 Release of the Mining Pool

The whole supply is issued at Genesis: 85% to the Mining Pool contract and 15% to the foundation's vesting contract. Nothing is minted afterwards. Apart from the foundation's vesting, the Mining Pool is the only way \$WQC enters circulation. Its release follows these principles:

* **Only for work**: The pool pays only for open tasks: tasks the protocol itself issues, whose results are published. It is never sold or granted at anyone's discretion, and it does not stream tokens on a timer.
* **Declining schedule**: By time $t$ after Genesis, the contract may have released at most $\text{Pool} \times (1 - 2^{-t / 4\,\text{years}})$: half the pool in the first four years, three quarters in eight. No day releases more than twice that day's share, so a release that falls behind catches up only slowly.
* **A price set by the budget**: Each epoch, the contract divides what it may release by the network's verified capacity and posts a price per gas. An open task is paid at that price or at the market $\text{BaseFee}$, whichever is higher, with the $\text{BaseFee}$ term capped. While the market is below the cap, the pool never pays less than a client would for the same task; above it, the pool can pay less than the market, and its open tasks are not taken. Clients pay the market price as before.
* **Starting the economy**: At Genesis nobody holds \$WQC, so no client can pay and nobody can stake. The pool's open tasks pay the first workers, and as the \$WQC they earn reaches clients, fee-paying tasks take over. During a bootstrap period, open tasks require no stake. Throughout, during bootstrap and after it, a share of each open-task reward is held back as a bond. It is returned after further completed tasks, and a worker that abandons a task or returns a wrong result loses part or all of it. Bootstrap ends once its conditions are met (enough workers holding the minimum stake, among others), and at a fixed time at the latest. After it, open tasks require the same stake as client tasks.
* **Clients first**: A worker receives an open task only while no waiting client task is one it could take. After bootstrap, a worker that keeps declining client tasks to wait for the pool's tasks receives no open tasks for a period.
* **No self-dealing**: Participants cannot create the tasks the pool pays for, and the pool never adds payment to a task someone submitted, so nobody can earn from it by submitting work to themselves. Open tasks come from published families of circuits, drawn with a seed from a public randomness beacon.

The exact rules are in the [economics specification](https://github.com/world-qc/wqc-docs/blob/main/spec/economics.md) (§6). Values that it marks provisional or open, such as the minimum stake and the length of bootstrap, are set before mainnet, most of them from devnet measurements.

### 4.2 Quantum Gas Market Price Mechanism

When clients request quantum circuit simulation, fees consumed are computed as **quantum gas**. Required gas for one task is:

$$\begin{gathered}
\text{Gas}_{\text{quantum}}(C, \pi) = \alpha \cdot \text{VRAM}_{\text{peak}}(C) + \beta \cdot \text{GateCount}(C) + \gamma \cdot \text{TraceRows}(\pi) \\
{} + \text{SampleCost} + \text{ObservableCost}
\end{gathered}$$

* $\text{VRAM}_{\text{peak}}$: Peak workspace of the computation, in MiB.
* $\text{GateCount}$: Number of gates in the circuit.
* $\text{TraceRows}$: Rows of the STARK execution trace, $\max(4, \text{GateCount} + 1)$.
* A state-vector (v2) leaf proof costs what its trace rows and its $2^{n}$ basis states cost to prove, not what its gates cost. For such a leaf, $\text{TraceRows}$ counts that proving work, $\text{VRAM}_{\text{peak}}$ is its dense state, and $\text{GateCount}$ is not added (its gates are in its trace rows). The economics specification (§2) gives the formula, set from proving times measured on testnet.
* $\text{SampleCost} = \lfloor \text{shots} / 1024 \rfloor$, for measurement sampling.
* $\text{ObservableCost} = \lfloor \text{Pauli terms} / 64 \rfloor$, for expectation values.

The default coefficients are $\alpha = \beta = \gamma = 1$.

The transaction fee clients actually pay ($\text{Total Fee}$) multiplies this gas by dynamically varying gas unit price $\text{BaseFee}$ according to network congestion, and by the multiplier of the chosen security level:

$$\text{Total Fee (Planck)} = \text{Gas}_{\text{quantum}}(C, \pi) \times \text{BaseFee} \times 10^{9} \times M_{\text{level}}$$

| Security level | $M_{\text{level}}$ | Nodes that must agree ($V$) |
| --- | --- | --- |
| `low` | 0.5 | 1 |
| `normal` | 1 | 2 |
| `high` | 2 | 2 |
| `ultra` | 2.5 | 3 |

The fee does not depend on $V$ separately: the nodes that agree share one reward (§4.3). Normative rules: [economics specification](https://github.com/world-qc/wqc-docs/blob/main/spec/economics.md), §2.

**Units:** $\text{BaseFee}$ is quoted in **Shannon / gas** ($1\,\text{Shannon} = 10^{-9}\,\text{\$WQC} = 10^{9}\,\text{Planck}$). Multiplying by $10^{9}$ yields Planck integers—the only unit used in ledger and on-chain settlement. Example: $\text{Gas}=1$, $\text{BaseFee}=1$ Shannon/gas, `normal` ⇒ $\text{Total Fee}=10^{9}$ Planck $=1$ Shannon. This is the same $\text{Total Fee}$ introduced in §3.2; worker net receipt after burn is §4.3.

When the global pending task queue exceeds a threshold, $\text{BaseFee}$ rises automatically to encourage node entry (supply increase). When demand falls, $\text{BaseFee}$ converges to a floor, offering clients low-cost computation. All multiplication and addition in orchestrator internals and on-chain use arbitrary-precision integers (Go `big.Int`, Rust `U256`, etc.)—**every Planck is accounted for**.

### 4.3 20% Automatic Burn (Deflationary Burn) and Economic Sustainability

To provide permanent deflationary pressure (upward price pressure) on the WQC ecosystem, **20% of total fees ($\text{Total Fee}$) paid by clients is immediately sent to a burn address by smart contract at settlement and permanently destroyed (burned)**.

The fee is split by integer arithmetic. The $V$ nodes whose results agree share 40% equally. Another 40% is paid once, to the one node that delivers the full proof data from which the task's final proof is built. The rest is burned:

$$R_{\text{compute}} = \left\lfloor \frac{\lfloor \text{Total Fee} \times 40 \div 100 \rfloor}{V} \right\rfloor \quad \text{(per node)}$$

$$R_{\text{proof}} = \lfloor \text{Total Fee} \times 40 \div 100 \rfloor$$

$$R_{\text{net}} = V \times R_{\text{compute}} + R_{\text{proof}}, \qquad \text{Burn Amount} = \text{Total Fee} - R_{\text{net}}$$

(Here $\lfloor \dots \rfloor$ denotes integer division. The remainders it truncates are burned.) For example, a `normal` task with a $\text{Total Fee}$ of 100 pays 20 to each of two computing nodes and 40 to the node that delivers the proof data, and burns 20. A correct result that arrives after the agreement earns a small bonus taken from the burn, so slightly less than 20% is burned in that case.

A state-vector (v2) leaf has no proof data to deliver after the agreement: each of the $V$ nodes proves the leaf and sends its proof with its result. Its $V$ nodes therefore share the whole 80% ($R_{\text{compute}} = \lfloor \lfloor \text{Total Fee} \times 80 \div 100 \rfloor / V \rfloor$, $R_{\text{proof}} = 0$), and 20% is burned as before.

```mermaid
%%{init: {"flowchart": {"wrappingWidth": 500}}}%%
graph LR
    CP["<b>Client Payment</b><br><small>Total Fee</small>"]
    WN["<b>Worker Nodes</b><br><small>Reward for labor</small>"]
    PB("<b>Permanent Burn</b><br><small>Deflationary pressure</small>"):::grayDashedBox

    CP -->|80%| WN
    CP -->|20%| PB

    classDef grayDashedBox fill:#CCC,stroke:#AAA,stroke-width:1px,stroke-dasharray: 5 5;

```

#### 4.3.1 Consequences of Deflationary Economics

The higher WQC usage (compute demand), the more \$WQC is burned. Circulating supply changes by what is released (§4.1) less what is burned:

$$\frac{d(\text{Circulating Supply})}{dt} = \text{Release}(t) - \text{Burn}(t)$$

Here $\text{Burn}(t)$ is everything burned per unit of time: the $\text{Burn Amount}$ of each settled task, less the bonuses for late results, plus what slashing confiscates and the bonds that workers lose (§4.1.3).

While the release is large, circulating supply can grow. Once burning exceeds the declining release, it shrinks. What is burned is never reissued.

A shrinking supply does not make payments impractical. Amounts are subdivided to 18 decimal places (Planck units), and $\text{BaseFee}$ can fall to as little as 1 Shannon per gas, so if the value of \$WQC rises, the price of computation can stay in line with real-world costs.

The intended result is a **flywheel**: useful computation creates demand for \$WQC, usage burns it, and growing scarcity rewards those who supply compute and hold the token for the long term. This is the aim of the design, not a promise about price.

---

## 5. Development Roadmap: Path to the Sovereign Network

WQC evolves from single-machine verification through public testnet validation to a mainnet release with on-chain settlement, and ultimately to a **fully autonomous quantum compute network (Sovereign Network)** censored by no nation or corporation.

### 5.1 Phase 1: Foundation — **Complete**

Establishing single-node simulation engine and minimal end-to-end protocol pipeline proof.

* **Universal Gate Set**: `wqc-core` (Rust) supports major quantum gates (H, X, Y, Z, T, CNOT, CCNOT, etc.), enabling up to ~30-qubit state vector simulation on consumer hardware.
* **End-to-End Vertical Slice**: Connected Orchestrator, Worker Node, and Core; demonstrated pipeline from client submission through node compute to result aggregation.
* **Deterministic PoUW Prototype**: Abolished meaningless hash mining; confirmed "quantum circuit simulation + zk-STARK proof generation" operates as designed in a closed environment.

### 5.2 Phase 2: Scaling & Swarm Distribution — **devnet Complete, Public Testnet Pending**

Building the skeleton of a planetary Swarm on **libp2p**, connecting bidding, slice partitioning, verification, and off-chain economics. **devnet e2e for the items below is complete**; Phase 2 closes when the **Public Testnet** (§5.2.2) is live.

#### 5.2.1 devnet PoC Status

The following core modules have passed end-to-end (e2e) verification in the current development environment (devnet):

* **libp2p Swarm Communication**: P2P implementation of task announcement via Gossip protocol, bid stream, dispatch, and result return.
* **Permissionless Bidding and Quorum**: Signed bidding, weighted lottery selection, node capability matching, slice-level majority vote (1e-6 amplitude grid agreement and counts exact match).
* **Compact-register and network edge slicing**: Fixes only wires that no gate touches, each on its $|0\rangle$ branch, so every task runs as one compact-register leaf (width $N-C$ after fixing $C$ idle wires) within the bid pool's max-qubit capability. A scalar runs as one exact contraction tree or one MPS leaf. When no tree of the whole network fits, the Orchestrator fixes up to 8 edges of the network tree and dispatches the $2^k$ slices, which nodes compute independently and whose amplitudes it sums (§3.1). Only the all-zero slice carries a leaf STARK, since the proof covers the whole circuit whatever the slice; quorum stands behind the others, which pay no PCS reward. This has run end to end on the public testnet. Tasks that do not fit even sliced fail, and `sample_counts` and `expectation` tasks are not split into branches yet.
* **Leaf-to-root proof aggregation**: From leaf STARK verification to a single root-verification STARK via Aggregation STARK constructing a binary tree. Today the tree has one leaf per task.
* **Polymorphic output modes and Born rule proof**: Sampling (`sample_counts`) and expectation (`expectation`) modes, dynamic circuits (mid-circuit measurement), deterministic resampling via seed binding, and `DistributionAir` implementation for probability distribution validity.
* **SNARK wrap and on-chain settlement**: The full path from submission to L2 settlement (§3.5) has run on devnet with test-only keys, for tasks whose proofs bind their results (§3.3.1).

#### 5.2.2 Public Testnet

As the culmination of Phase 2, a **Public Testnet**—an open verification environment—will be released prior to mainnet launch. This testnet maintains Swarm logic equivalent to mainnet while prioritizing operational stability and efficient early debugging under the following specifications:

* **Open-Source Worker Software and Permissionless Participation**: Everything a participant runs (node, compute engine, proof engine, and miner) is open source. The coordination and settlement components (Orchestrator, proof aggregation, SNARK wrap, and contracts) will be published after the mainnet launch. Anyone worldwide can download a Worker node client, contribute their local compute resources (GPU/VRAM), and participate in verification on a trial basis.
* **Centralized Orchestrator Operation**: To guarantee task coordination and infrastructure stability, a single Orchestrator operated by the WQC project will run during this phase.
* **Redis-Based Test Economy and Faucet**: The economic zone and settlement log adopt the Redis-based high-speed off-chain architecture carried over from devnet. A **Faucet** web interface will provide anyone with free test \$WQC tokens, enabling stress-testing of fee rules, operator ledger, client escrow, and economics receipts under real traffic.
* **No Physical QPU Proxy**: At this stage, no physical QPU connection will be made; verification focuses purely on classical distributed simulation.

### 5.3 Phase 3: Mainnet Launch & On-chain Settlement — **Next Target**

Following sufficient operational track record and security audits on the Public Testnet, the protocol transitions to the production environment (Mainnet), achieving full societal implementation of the tokenomics.

* **Atomic on-chain settlement**: End the provisional Redis-based operation of the testnet; deploy complete on-chain settlement on L2 smart contracts. After an economics receipt, one settlement action pays Workers, burns 20%, and refunds unused escrow. The production \$WQC token and the Foundation's 5-year linear lock-up (vesting) contract are activated on-chain, and the Mining Pool contract begins its release (§4.1.3).
* **SNARK-wrap validity path (mainnet gate)**: Mainnet settlement pays only against a valid $\pi_{\text{snark}}$ of the task's root (§3.5). An external audit and a key ceremony for the wrap circuit come first.
* **Optimistic path (rehearsal / fallback only)**: Settlement by commitment, with a challenge window and off-chain STARK verification, serves for rehearsal and as an operational fallback. It is **not** a substitute for the SNARK-wrap path.
* **Stable Operation Beyond 50 Qubits**: Optimize the Swarm power of globally distributed wideband nodes to stably accept and process universal quantum circuit simulations exceeding 50 qubits—beyond the limits of a single superclass supercomputer—as commercial and scientific tasks.

### 5.4 Post-Mainnet Evolution: Full Sovereignty and Hardware Integration

After mainnet launch, once 50-qubit-class simulation is established as distributed infrastructure and the network achieves economic and technical stability, the following long-term expansion roadmap will be initiated.

* **DHT-Based Orchestrator Full Decentralization**: Eliminate dependence on a single Orchestrator (a centralized single point of failure and censorship risk). Transition to an architecture where multiple aggregators coordinate autonomously via DHT over P2P for task partitioning, assignment, and aggregation, completing a true **Sovereign Network**.
* **Physical QPU Proxy Integration**: Go beyond a network of classical simulator nodes; enable external independent physical quantum computers (QPUs) to be plugged in as Workers via a standard interface. This elevates WQC from a "planetary-scale distributed classical simulator" to an **ultimate distributed quantum computing fabric fusing real machines with simulators**.

---

## 6. Conclusion: We are the Computer.

WQC is a **cryptoeconomic** answer to quantum-compute oligopoly: open the work, not the fridge.

1. **Physical limits** — tensor-network slicing turns Earth's idle GPUs/SoCs into one asynchronous grid.
2. **Useful proofs** — zk-STARK D-PoUW for leaves and RecAgg roots; **SNARK wrap** for L2 gas (§3.5).
3. **Practical outputs** — scalar, sampling, and expectation as first-class modes with deterministic PRNG / Born binding.
4. **Fair launch** — fixed supply, no pre-sale or VC allocation; 20% fee burn; rewards only for attested work.

WQC is not a corporate product or a state utility. It is open-source intelligence at planetary scale with no centralized master. People connect hardware, share compute, and **become** the computer.

> **"We are the Computer."**
> (We do not own the computer. We **are** the computer.)
