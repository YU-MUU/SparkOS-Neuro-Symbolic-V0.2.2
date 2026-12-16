# Changelog

## 0.2.2 — 2026-12-16

- first real-hardware boot on Raspberry Pi 3B
- clear SCTLR_EL1.A/SA early: QEMU tolerates unaligned access, real Pi does not
- v311 counters are 8-byte aligned: ldr x0 was reading .word at 4-byte alignment
- SVC self-test stays QEMU-only; the Pi 3B run used the alignment-safe path
- output on real hardware: NS GRID, V2 JUDGE, S4-X, V2 VAR, V2 IDENT, V2 MERGE, V2 done
- `docs/HARDWARE-RPI3.md`: wiring, serial log, and the QEMU-invisible bugs

## 0.2.1 — 2026-12-10

- `prob_open`: only P4 (the question "can the two judgments both hold?")
  subtracts 1; P1/P2 open at 0
- `conflict_check` opens that P4 question and no longer closes it in the same
  step; closing pays +2 elsewhere
- the printed demo lines are unchanged

## 0.2.0 — 2026-12-08

- carry over the V4 mechanism suite from SparkOS V2 Revised: reversible
  negation/reaffirm/cycle, C/W, variables and P1/P2 ledger, same kind/individual,
  union-find merges, references, exploration, method availability
- boot now runs the NS seam and then the mechanism demos
- README lists the full output and the remaining differences from Python

## 0.1.0 — 2026-12-08

- first release: bare-metal V4-NS seam
- symbolic open-gap moves, integer linear proposer, hypothesis counting
- V4 judge per cell: match/gap/U index, +2 on a closed gap
- dual-board QEMU test (virt, raspi3b) and purity check
- rpi3 SD-card script included, not hardware-verified
