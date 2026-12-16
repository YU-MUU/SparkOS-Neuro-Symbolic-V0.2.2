# SparkOS-Neuro-Symbolic

**Version 0.2.2** — a bare-metal AArch64 demonstration of the V4-Neuro-Symbolic
seam. Symmetric to the Python branch: symbolic first, neural proposal only when
no record-backed move exists.

```text
symbolic     move to an adjacent cell whose gap is still open
neural       otherwise an integer linear proposer picks an action (no floats)
hypothesis   each proposal is counted, not asserted
V4 judge     every move ends in ard_judge: match / gap / close (+2)
```

The neural layer is a 19×4 int32 weight table (position one-hot, visited mask,
bias) evaluated by argmax. Probabilities never appear; the table is a frozen
proposal policy, not a belief.

After the seam demo the kernel runs the V4 mechanism suite carried over from
SparkOS V2 Revised:

```text
S4-X     reversible negation with reasons, reaffirm, cycle, C groups, W wholes,
         direction domain, candidate prediction
V2 VAR   single-linkage clustering, variables, P1/P2 problem ledger, selection
V2 IDENT same kind / same individual and their conflict
V2 MERGE union-find components, merge hypotheses, references, exploration
V2 METHODS method availability
```

## Build and run

```bash
make                 # QEMU virt
make run
make BOARD=rpi3      # Raspberry Pi 3B image
make test            # both boards, both must print the expected lines
```

Requires `aarch64-linux-gnu-as/ld/objcopy` and `qemu-system-aarch64`.

## Boot output

```text
SparkOS V2 [virt]
...
SparkOS-Neuro-Symbolic
NS GRID reached=1 steps=7 cells=6 open=4 closed=2 hyp=2 methods=0 retired=0
NS JUDGE A=2 U=6 GAP=6 CLOSED=2 REW=4
V2 JUDGE A=3 N=0 U=8 GAP=8 CLOSED=3
S4-X REAFF=1 REFUSED=1 CYCLE=1 C=1 W=1 D=45,30 PRED=1/1 P1=1 P2=0
V2 LOOP ticks=8 reads=8 units=8 gaps=0 ACT=2
V2 VAR cluster=6 box=96,120 P2=4 P=1011 SPOR=1 EXP=1
V2 VALUE score=5 pick=1 first=1
V2 IDENT KEQ=1 KNE=0 IEQ=1 INE=0 CONFLICT=1
V2 DECIDE 1,3,2,2
V2 MERGE comps=3 after_neg=4 REF latest=2 stale=1 EXPLORE next=0,1,2
V2 CONFLICT hit=1 comps=4
V2 METHODS avail=2/3
V2 done
```

```text
reached=1   the goal cell was reached
steps=7     moves taken
cells=6     distinct cells recorded
open=4      cells whose gap is still open
closed=2    gaps closed by a revisit (+2 each)
hyp=2       neural proposals (R events, never A/N claims)
methods=0   methods written back from a neural proposal
retired=0   methods retired after a use without +2
```

The `NS JUDGE` line is the V4 counter: two affirmative indexes, six U
comparisons, six gaps, two closures, reward 4.

## Layout

```text
kernel/arch/arm64/boot.S   entry, EL drop, UART, vectors, timer, allocator
kernel/spark/judge.S       V4 byte-exact judgment (gap, U index, +2 close)
kernel/spark/ns.S          the seam: grid, integer proposer, hypothesis, write-back
kernel/spark/v311.S        negation/reaffirm/cycle, C/W, direction, prediction
kernel/spark/vars.S        clustering, variables, P1/P2 ledger
kernel/spark/value.S       +2 / −1 selection demonstration
kernel/spark/identity.S    same kind / same individual
kernel/spark/graph.S       union-find, merges, references, exploration
kernel/spark/sensors.S     sensor/actuator tables
kernel/spark/probe.S       test-by-acting
kernel/spark/main.S        boot script, seam then mechanism demos
kernel/board/{virt,rpi3}   board.inc and linker.ld
tests/run_qemu.sh          dual-board boot test
tests/check_pure.sh        assembly-only purity check
tools/prepare_sdcard.sh    rpi3 SD image (verified on one Pi 3B)
```

## Hardware verification

The 0.2.2 image was first run on a real Raspberry Pi 3B on 2026-12-16.
See `docs/HARDWARE-RPI3.md` for wiring, the serial log, and the three
QEMU-invisible bugs it exposed.

## Limits

```text
1  fixed 3x3 grid, one scripted episode; not a general navigation system
2  weights are frozen from an offline linear fit; no on-board learning
3  no MMU, no scheduler, no filesystem
4  hypothesis is a counter, not an R-zone record; the method table stores only
   predicted=0/1, with counters rather than method_used/method_retired records
5  no frame/audio judgment, no persistence
6  verified on one Raspberry Pi 3B; not yet tested on other boards
```

## License

AGPL-3.0-or-later. See `LICENSE`.

## AI disclosure

Architecture and rules: the human author. Implementation, tests and docs:
written with DeepSeek Harness as a programmer under the author's direction. The
AI is not an author and makes no scientific claim.
