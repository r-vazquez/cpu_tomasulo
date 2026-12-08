# BUBBLE SORT & SELECTION SORT  --  RV32I
#
# Ported from the listing in the course final project handout. The algorithm,
# the register assignments and the instruction order are kept exactly as in
# the original; only the encoding is RISC-V. Where the listing wrote a branch
# offset as a number of instructions, this version writes a label and lets the
# assembler work the offset out.
#
# Preconditions on the register file:
#   every register holds its own number, x0 = 0, x1 = 1 ... x31 = 31
# Preconditions on data memory:
#   words 0 to 9 hold unsorted values. Words 0 to 4 are sorted by the bubble
#   sort, words 5 to 9 by the selection sort.
#
# Each sort is followed by a checker that walks the sorted range and parks the
# program in a one instruction self loop if a pair is out of order. Reaching
# the end without entering a trap is the pass condition.

# --- initialization for the bubble sort --------------------------------------
    nop
    add  x31, x4,  x0           # x31 = 4, the size of a word
    mul  x2,  x5,  x31          # ak = 4 * num_of_items
    nop

# --- bubble sort -------------------------------------------------------------
BEGIN:
    add  x3,  x0,  x0           # ai = 0
    add  x4,  x3,  x31          # aj = ai + 4
    slt  x6,  x4,  x2           # (aj < ak) ?
    beq  x6,  x0,  CHECK1       # if no, the pass is over

LOAD:
    lw   x13, 0(x3)             # mi = M(ai)
    lw   x14, 0(x4)             # mj = M(aj)
    slt  x6,  x14, x13          # (mj < mi) ?
    beq  x6,  x0,  SKIP_SWAP    # if no, leave the pair alone
    sw   x14, 0(x3)             # M(ai) = mj
    sw   x13, 0(x4)             # M(aj) = mi

SKIP_SWAP:
    add  x3,  x3,  x31          # ai = ai + 4
    add  x4,  x4,  x31          # aj = aj + 4
    slt  x6,  x4,  x2           # (aj < ak) ?
    bne  x6,  x0,  LOAD         # if yes, keep going through the array
    sub  x2,  x2,  x31          # ak = ak - 4, the last item is in place
    jal  x0,  BEGIN             # start another pass

# --- checker for the first five items ----------------------------------------
CHECK1:
    nop
    add  x26, x0,  x0           # addr1 = 0
    add  x27, x26, x31          # addr2 = addr1 + 4
    mul  x28, x5,  x31          # addr3 = num_of_items * 4
    add  x28, x28, x26          # addr3 = addr3 + addr1, one past the range

C1_PAIR:
    lw   x29, 0(x26)            # maddr1 = M(addr1)
    lw   x30, 0(x27)            # maddr2 = M(addr2)
    slt  x25, x30, x29          # (maddr2 < maddr1) ?
    beq  x25, x0,  C1_OK        # if no, this pair is in order
C1_FAIL:
    beq  x0,  x0,  C1_FAIL      # out of order, park here

C1_OK:
    add  x26, x26, x31          # addr1 = addr1 + 4
    add  x27, x27, x31          # addr2 = addr2 + 4
    beq  x27, x28, C1_DONE      # the whole range has been tested
    beq  x0,  x0,  C1_PAIR      # else test the next pair

C1_DONE:
    nop
    nop

# --- initialization for the selection sort -----------------------------------
    nop
    add  x2,  x5,  x0           # min = 5
    add  x9,  x5,  x31          # x9 = 9, the last index
    add  x10, x9,  x1           # x10 = 10, one past the last index
    add  x6,  x0,  x0           # slt_result = 0
    add  x3,  x5,  x0           # i = 5
    add  x4,  x3,  x1           # j = i + 1

# --- selection sort ----------------------------------------------------------
OUTER:
    mul  x13, x3,  x31          # ai = i * 4
    lw   x23, 0(x13)            # mi = M(ai)
    add  x12, x13, x0           # amin = ai
    add  x22, x23, x0           # mmin = mi

INNER:
    mul  x14, x4,  x31          # aj = j * 4
    lw   x24, 0(x14)            # mj = M(aj)
    slt  x6,  x24, x22          # (mj < mmin) ?
    beq  x6,  x0,  NO_MIN       # if no, keep the minimum we have
    add  x12, x14, x0           # amin = aj
    add  x22, x24, x0           # mmin = mj

NO_MIN:
    add  x4,  x4,  x1           # j++
    beq  x4,  x10, INNER_END    # (j == 10) ?
    beq  x0,  x0,  INNER        # if no, look at the next item

INNER_END:
    nop
    sw   x22, 0(x13)            # M(ai) = mmin
    sw   x23, 0(x12)            # M(amin) = mi, the swap
    add  x3,  x3,  x1           # i++
    add  x4,  x3,  x1           # j = i + 1
    beq  x3,  x9,  CHECK2       # (i == 9) ?
    beq  x0,  x0,  OUTER        # if no, select the next minimum
    nop

# --- checker for the next five items -----------------------------------------
CHECK2:
    nop
    mul  x26, x5,  x31          # addr1 = num_of_items * 4
    add  x27, x26, x31          # addr2 = addr1 + 4
    mul  x28, x5,  x31          # addr3 = num_of_items * 4
    add  x28, x28, x26          # addr3 = addr3 + addr1, one past the range

C2_PAIR:
    lw   x29, 0(x26)            # maddr1 = M(addr1)
    lw   x30, 0(x27)            # maddr2 = M(addr2)
    slt  x25, x29, x30          # (maddr1 < maddr2) ?
    bne  x25, x0,  C2_OK        # if yes, this pair is in order
C2_FAIL:
    beq  x0,  x0,  C2_FAIL      # out of order, park here

C2_OK:
    add  x26, x26, x31          # addr1 = addr1 + 4
    add  x27, x27, x31          # addr2 = addr2 + 4
    beq  x27, x28, C2_DONE      # the whole range has been tested
    beq  x0,  x0,  C2_PAIR      # else test the next pair

C2_DONE:
    nop
    nop
