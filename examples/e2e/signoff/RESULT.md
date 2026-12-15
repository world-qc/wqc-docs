# §6 Signoff RESULT

Filled after `./run_signoff.sh` (fast + all + drills) on the **composer-required**
devnet stack (`wqc-composer-01` healthy), in one pass with no re-runs. This run re-signs
off the stack after the changes merged since the previous signoff (2026-11-22), among them:

- v1 leaves that compute the same bits on every platform (capability bit 16), and the
  sampling generator and exact measurement marginal (bits 14 and 15),
- a core that lists bit 16 by the backend it computes on, not the one it was asked for,
- the 30-minute dispatch window, and no slash for a timeout while the P2P proxy was down,
- verifier fixes in `wqc-stark-engine` (decoding, recursion, trajectories).

| Field | Value |
| --- | --- |
| Date | 2026-12-15 (UTC 14:23–14:28) |
| Host / operator | local colima (Apple silicon, aarch64 VM, 4 CPU, 24 GiB) |
| Reference stack | private devnet configuration (composer + orch + 5 nodes, Redis economy); curated circuits from [`examples/`](../../) / [`E2E.md`](../../E2E.md) §2 |
| Code | wqc-core `6c44c29`, wqc-node `528447e`, wqc-orchestrator `2c72613`, wqc-composer `4d30a65`, wqc-stark-engine `4367dbb`, wqc-p2p-proxy `9e67e77` (each `main`) |
| Orchestrator URL | `http://127.0.0.1:9001` |
| Composer health | Docker healthcheck `healthy` |
| Core image digest | `sha256:cdbd147a42cfe7619ee6d64bc22a794cc4efc9b612aefb9c8898f90b1de97025` |
| Signoff log dir | `…/signoff-20261215-main` (local, not committed) |
| E2E log dir(s) | `…/e2e-fast`, `…/e2e-all` under the signoff log dir |

## Checklist

| Item | Pass? | Evidence |
| --- | --- | --- |
| `TIER=fast` E2E (12/12 + asserts) | PASS | `e2e-fast`: summary `pass=12 fail=0 skip=1`. The skip is the slow case, which `TIER=all` runs. |
| `TIER=all` E2E (13/13 incl. slow) | PASS | `e2e-all`: summary `pass=13 fail=0 skip=0`, including `multislice_28q_zz`. |
| Node restart (pending/outbox) | PASS | `03_node_restart`: task `01a27a19-8505-72a6-af93-2765612af754` completed; `pending_after=0`, `outbox_after=0`. |
| Orchestrator restart | PASS | `04_orch_restart`: task `01a27a19-bf29-7acc-83dc-9e10c2c73894` was in flight at the restart and ended `failed` through the startup stale cleanup, without slash (defined behaviour). Health and bootstrap peer `12D3KooWDmYmHPsTGDi9QNvEDURikkhWoj2wWEnSjwvQeDXmhak3` came back. |
| Quorum fault / recovery | PASS | `05_fault_injection`: four nodes stopped (`wqc-node-02`–`05`); ultra task `01a27a1a-0ec3-7919-94bd-62d89820cfa2` (required_votes = 3) ended `failed`; nodes restored. |
| Invalid proof / tamper (tests or drill) | PASS | `05_fault_injection/unit_tamper.txt`: `go test` ran with `ORCH_SRC` set and passed in all four packages (operator, result, bid, service). |
| Multi-node memory budget | PASS | All five nodes report `max_qubits=27`, `max_memory_gib=2`, `pending_tasks=0`; sample task `01a27a1a-b792-7e22-98e5-796b0a11aca0` completed. |

## Notes

- Leaf schemes during the run (orchestrator log): 17 compose jobs with `scheme=sv_stark_v2`, 10 with the v1 scheme, and 8 tasks dispatched as v1 ("task has no v2 leaf"). Both paths are exercised.
- Three of the five cores are configured for WebGPU. The devnet has no GPU, so they fall back to the CPU. Before wqc-core #62 they did not list bit 16, their nodes bid on no v1 task, and steps 01 and 02 failed on this same configuration.
- The core image was rebuilt from `main` before the run, and the orchestrator's verifier library (`libwqc_stark_verifier.so`, linux arm64) from wqc-stark-engine `main`. The library in place until then was the one of the previous signoff.
- Set `ORCH_SRC` for step 05. Without it the unit tests are skipped, and `DRILLS.md` still says `unit_tests=ok`.
- The orchestrator log of the run has no slash. Its 18 finished spot checks all passed.
- The whole run took about 5 minutes.
