// SparkOS-Neuro-Symbolic: the seam, in bare-metal AArch64.
// Symbolic first (open adjacent gap), then a learned linear proposer, then V4.
// Probabilities never enter: the proposer is an integer argmax over scores.

.include "board.inc"

.equ GRID_N, 3
.equ GOAL_POS, 8
.equ STEP_MAX, 30

.section .rodata
.align 3
// 19x4 int32 weights: 9 pos one-hot, 9 visited, 1 bias (row-major f*4+a)
ns_weights:
    .word -605,3205,-1995,-605,-598,3196,-2001,-598,-735,-5184,6654,-735,-581,3187,-2025,-581,-576,3180,-2027,-576,-718,-5203,6639,-718,-563,3173,-2047,-563,-561,3168,-2046,-561,1502468,1495639,1499424,1502468,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1497531,1504362,1500576,1497531

msg_ns:      .asciz "\nSparkOS-Neuro-Symbolic\n"
msg_grid:    .asciz "NS GRID reached="
msg_steps:   .asciz " steps="
msg_cells:   .asciz " cells="
msg_open:    .asciz " open="
msg_closed:  .asciz " closed="
msg_hyp:     .asciz " hyp="
msg_methods: .asciz " methods="
msg_retired: .asciz " retired="
msg_nl:      .asciz "\n"
msg_dbg_i:     .asciz " i="
msg_judge:   .asciz "NS JUDGE A="
msg_u:       .asciz " U="
msg_gap:     .asciz " GAP="
msg_gclosed: .asciz " CLOSED="
msg_rew:     .asciz " REW="

.section .bss
.align 3
ns_pos:     .skip 8
ns_open:    .skip 8
ns_visited: .skip 8
ns_step:    .skip 8
ns_cells:   .skip 8
ns_hyp:     .skip 8
ns_closed:  .skip 8
ns_methods_n: .skip 8
ns_retired: .skip 8
ns_reached: .skip 8
ns_methods: .skip 64
ns_buf:     .skip 16
ns_scores:  .skip 16

.section .text
.global ns_run

// w0=pos, w1=action -> w0=neighbour pos, w1=1 legal / 0 wall
ns_neighbor:
    mov w9, #3
    udiv w10, w0, w9
    msub w11, w10, w9, w0      // c = pos - r*3
    mov w12, w0
    mov w13, #1
    mov w14, w10
    mov w15, w11
    cmp w1, #0
    b.eq nb_n
    cmp w1, #1
    b.eq nb_e
    cmp w1, #2
    b.eq nb_s
    // W
    cbz w11, nb_bad
    sub w15, w11, #1
    b nb_done
nb_n:
    cbz w10, nb_bad
    sub w14, w10, #1
    b nb_done
nb_e:
    cmp w11, #2
    b.hs nb_bad
    add w15, w11, #1
    b nb_done
nb_s:
    cmp w10, #2
    b.hs nb_bad
    add w14, w10, #1
    b nb_done
nb_bad:
    mov w13, #0
    mov w0, w12
    mov w1, #0
    ret
nb_done:
    mov w9, #3
    madd w0, w14, w9, w15
    mov w1, w13
    ret

// w0=pos, w1=t -> w0=ard_judge result (0 match / 1 gap)
ns_observe:
    stp x19, x30, [sp, #-16]!
    mov w19, w1
    ldr x9, =ns_buf
    add w10, w0, #1
    strb w10, [x9]
    mov x0, x9
    mov x1, #16
    mov w2, #1
    mov w3, w19
    bl ard_judge
    ldp x19, x30, [sp], #16
    ret

// w0=pos -> w0=action, w1=mode (0 open gap, 1 learned method, 2 neural)
ns_choose:
    stp x29, x30, [sp, #-16]!
    mov x18, x0
    mov x16, #0
ch_open_loop:
    mov w0, w18
    mov w1, w16
    bl ns_neighbor
    cbz w1, ch_open_next
    ldr x9, =ns_open
    ldr w10, [x9]
    mov w11, #1
    lsl w11, w11, w0
    tst w10, w11
    b.ne ch_found_open
ch_open_next:
    add x16, x16, #1
    cmp x16, #4
    b.lo ch_open_loop
    mov x16, #0
ch_method_loop:
    ldr x9, =ns_methods
    add x9, x9, x18, lsl #2
    ldrb w10, [x9, x16]
    cbnz w10, ch_found_method
    add x16, x16, #1
    cmp x16, #4
    b.lo ch_method_loop
    mov w0, w18
    bl ns_argmax
    mov w1, #2
    ldp x29, x30, [sp], #16
    ret
ch_found_open:
    mov w0, w16
    mov w1, #0
    ldp x29, x30, [sp], #16
    ret
ch_found_method:
    mov w0, w16
    mov w1, #1
    ldp x29, x30, [sp], #16
    ret

// w0=pos -> w0=argmax action (integer scores; wall actions penalised)
// Leaf: uses x16/x17/x18 and caller-saved regs only.
ns_argmax:
    stp x29, x30, [sp, #-16]!
    mov x18, x0
    ldr x12, =ns_weights
    ldr x9, =ns_scores
    add x13, x12, #288
    mov w2, #0
am_bias:
    ldr w3, [x13, x2, lsl #2]
    str w3, [x9, x2, lsl #2]
    add w2, w2, #1
    cmp w2, #4
    b.lo am_bias
    lsl w4, w18, #4
    add x13, x12, x4
    mov w2, #0
am_pos:
    ldr w3, [x9, x2, lsl #2]
    ldr w5, [x13, x2, lsl #2]
    add w3, w3, w5
    str w3, [x9, x2, lsl #2]
    add w2, w2, #1
    cmp w2, #4
    b.lo am_pos
    add x13, x12, #144
    mov x16, #0
am_visit:
    ldr x9, =ns_visited
    ldr w10, [x9]
    mov w11, #1
    lsl w11, w11, w16
    tst w10, w11
    b.eq am_visit_next
    lsl w6, w16, #4
    add x14, x13, x6
    ldr x9, =ns_scores
    mov w2, #0
am_visit_add:
    ldr w3, [x9, x2, lsl #2]
    ldr w5, [x14, x2, lsl #2]
    add w3, w3, w5
    str w3, [x9, x2, lsl #2]
    add w2, w2, #1
    cmp w2, #4
    b.lo am_visit_add
am_visit_next:
    add x16, x16, #1
    cmp x16, #9
    b.lo am_visit
    // wall penalty, unrolled
    mov w0, w18
    mov w1, #0
    bl ns_neighbor
    ldr x9, =ns_scores
    cbz w1, am_w0
    b am_w1
am_w0:
    ldr w3, [x9]
    ldr w5, =10000000
    sub w3, w3, w5
    str w3, [x9]
am_w1:
    mov w0, w18
    mov w1, #1
    bl ns_neighbor
    ldr x9, =ns_scores
    cbz w1, am_w1b
    b am_w2
am_w1b:
    ldr w3, [x9, #4]
    ldr w5, =10000000
    sub w3, w3, w5
    str w3, [x9, #4]
am_w2:
    mov w0, w18
    mov w1, #2
    bl ns_neighbor
    ldr x9, =ns_scores
    cbz w1, am_w2b
    b am_w3
am_w2b:
    ldr w3, [x9, #8]
    ldr w5, =10000000
    sub w3, w3, w5
    str w3, [x9, #8]
am_w3:
    mov w0, w18
    mov w1, #3
    bl ns_neighbor
    ldr x9, =ns_scores
    cbz w1, am_w3b
    b am_max
am_w3b:
    ldr w3, [x9, #12]
    ldr w5, =10000000
    sub w3, w3, w5
    str w3, [x9, #12]
am_max:
    ldr x9, =ns_scores
    ldr w0, [x9]
    mov w10, #0
    ldr w3, [x9, #4]
    cmp w3, w0
    b.le am_m2
    mov w0, w3
    mov w10, #1
am_m2:
    ldr w3, [x9, #8]
    cmp w3, w0
    b.le am_m3
    mov w0, w3
    mov w10, #2
am_m3:
    ldr w3, [x9, #12]
    cmp w3, w0
    b.le am_done
    mov w0, w3
    mov w10, #3
am_done:
    mov w0, w10
    ldp x29, x30, [sp], #16
    ret

ns_run:
    stp x29, x30, [sp, #-16]!
    stp x19, x20, [sp, #-16]!
    stp x21, x22, [sp, #-16]!
    stp x23, x24, [sp, #-16]!
    stp x25, x26, [sp, #-16]!
    ldr x9, =ns_pos
    str wzr, [x9]
    ldr x9, =ns_open
    str wzr, [x9]
    ldr x9, =ns_visited
    str wzr, [x9]
    ldr x9, =ns_step
    str wzr, [x9]
    ldr x9, =ns_cells
    str wzr, [x9]
    ldr x9, =ns_hyp
    str wzr, [x9]
    ldr x9, =ns_closed
    str wzr, [x9]
    ldr x9, =ns_methods_n
    str wzr, [x9]
    ldr x9, =ns_retired
    str wzr, [x9]
    ldr x9, =ns_reached
    str wzr, [x9]
    // zero method table
    ldr x9, =ns_methods
    mov w10, #0
1:
    strb wzr, [x9, x10]
    add w10, w10, #1
    cmp w10, #36
    b.lo 1b
    // observe start cell
    mov w0, #0
    mov w1, #0
    bl ns_observe
    cmp w0, #1
    b.ne 2f
    ldr x9, =ns_open
    mov w10, #1
    str w10, [x9]
    ldr x9, =ns_visited
    str w10, [x9]
    ldr x9, =ns_cells
    mov w10, #1
    str w10, [x9]
2:
loop:
    ldr x9, =ns_pos
    ldr w19, [x9]              // pos
    ldr x9, =ns_step
    ldr w20, [x9]              // step
    cmp w19, #GOAL_POS
    b.eq reached
    cmp w20, #STEP_MAX
    b.hs done
    mov w0, w19
    bl ns_choose
    mov w21, w0                // action
    mov w22, w1                // mode
    cmp w22, #2
    b.ne 3f
    ldr x9, =ns_hyp
    ldr w10, [x9]
    add w10, w10, #1
    str w10, [x9]
3:
    mov w0, w19
    mov w1, w21
    bl ns_neighbor
    mov w23, w0                // next pos
    ldr x9, =ns_open
    ldr w24, [x9]
    mov w10, #1
    lsl w10, w10, w23
    tst w24, w10
    cset w25, ne               // was_open
    mov w0, w23
    ldr x9, =ns_step
    ldr w1, [x9]
    add w1, w1, #1
    bl ns_observe
    mov w26, w0                // result
    mov w27, #0                // closed this step
    cbnz w26, new_gap
    cbz w25, after
    // close
    ldr x9, =ns_open
    ldr w10, [x9]
    mov w11, #1
    lsl w11, w11, w23
    bic w10, w10, w11
    str w10, [x9]
    ldr x9, =ns_closed
    ldr w10, [x9]
    add w10, w10, #1
    str w10, [x9]
    mov w27, #1
    cmp w22, #2
    b.ne after
    // write back method at (prev pos, action)
    lsl w10, w19, #2
    add w10, w10, w21
    ldr x9, =ns_methods
    mov w11, #1
    strb w11, [x9, x10]
    ldr x9, =ns_methods_n
    ldr w11, [x9]
    add w11, w11, #1
    str w11, [x9]
    b after
new_gap:
    ldr x9, =ns_open
    ldr w10, [x9]
    mov w11, #1
    lsl w11, w11, w23
    orr w10, w10, w11
    str w10, [x9]
    ldr x9, =ns_visited
    ldr w10, [x9]
    orr w10, w10, w11
    str w10, [x9]
    ldr x9, =ns_cells
    ldr w10, [x9]
    add w10, w10, #1
    str w10, [x9]
after:
    cbz w27, maybe_retire
    b store
maybe_retire:
    cmp w22, #1
    b.ne store
    lsl w10, w19, #2
    add w10, w10, w21
    ldr x9, =ns_methods
    strb wzr, [x9, x10]
    ldr x9, =ns_retired
    ldr w11, [x9]
    add w11, w11, #1
    str w11, [x9]
store:
    ldr x9, =ns_pos
    str w23, [x9]
    ldr x9, =ns_step
    ldr w10, [x9]
    add w10, w10, #1
    str w10, [x9]
    b loop
reached:
    ldr x9, =ns_reached
    mov w10, #1
    str w10, [x9]
done:
    # print header + metrics
    ldr x0, =msg_ns
    bl puts
    ldr x0, =msg_grid
    bl puts
    ldr x9, =ns_reached
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_steps
    bl puts
    ldr x9, =ns_step
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_cells
    bl puts
    ldr x9, =ns_cells
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_open
    bl puts
    // open gaps = cells discovered - gaps closed
    ldr x9, =ns_cells
    ldr w0, [x9]
    ldr x9, =ns_closed
    ldr w10, [x9]
    sub w0, w0, w10
    bl putu
    ldr x0, =msg_closed
    bl puts
    ldr x9, =ns_closed
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_hyp
    bl puts
    ldr x9, =ns_hyp
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_methods
    bl puts
    ldr x9, =ns_methods_n
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_retired
    bl puts
    ldr x9, =ns_retired
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_nl
    bl puts
    # judge counters
    ldr x0, =msg_judge
    bl puts
    ldr x9, =a_idx_n
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_u
    bl puts
    ldr x9, =u_idx_n
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_gap
    bl puts
    ldr x9, =gap_n
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_gclosed
    bl puts
    ldr x9, =gap_closed
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_rew
    bl puts
    ldr x9, =rew_total
    ldr w0, [x9]
    bl putu
    ldr x0, =msg_nl
    bl puts
    ldp x25, x26, [sp], #16
    ldp x23, x24, [sp], #16
    ldp x21, x22, [sp], #16
    ldp x19, x20, [sp], #16
    ldp x29, x30, [sp], #16
    ret
