# pong.asm
# game runs in the frame interrupt handler (0x180), main just loops
#
# $s0 p1 y     $s1 p2 y
# $s2 ball x   $s3 ball y
# $s4 ball dx  $s5 ball dy
# $s6 score 1  $s7 score 2
# $t8 idle counter in main, handler only uses $t0-$t2
#
# io: 0x100 p1y, 0x104 p2y, 0x108 bx, 0x10c by
#     0x110 score1, 0x114 score2, 0x118 buttons {p1up,p1dn,p2up,p2dn}

main:   addi $s0, $0, 208       # paddles centered
        addi $s1, $0, 208
        addi $s2, $0, 316       # ball in the middle
        addi $s3, $0, 236
        addi $s4, $0, 3         # serve right
        addi $s5, $0, 2
        add  $s6, $0, $0        # scores 0
        add  $s7, $0, $0
        sw   $s6, 0x110($0)
        sw   $s7, 0x114($0)
        add  $t8, $0, $0
        addi $t0, $0, 1
        mtc0 $t0, $12           # turn on interrupts
idle:   addi $t8, $t8, 1        # count while waiting so we know main still runs
        sw   $t8, 0($0)
        j    idle

        .org 0x180
# frame handler, ie is already off here
isr:    lw   $t0, 0x118($0)     # read buttons

        andi $t1, $t0, 8        # p1 up
        beq  $t1, $0, p1dn
        slti $t2, $s0, 4
        bne  $t2, $0, p1dn
        addi $s0, $s0, -4
p1dn:   andi $t1, $t0, 4        # p1 down
        beq  $t1, $0, p2up
        slti $t2, $s0, 413      # bottom is 480-64=416
        beq  $t2, $0, p2up
        addi $s0, $s0, 4
p2up:   andi $t1, $t0, 2        # p2 up
        beq  $t1, $0, p2dn
        slti $t2, $s1, 4
        bne  $t2, $0, p2dn
        addi $s1, $s1, -4
p2dn:   andi $t1, $t0, 1        # p2 down
        beq  $t1, $0, move
        slti $t2, $s1, 413
        beq  $t2, $0, move
        addi $s1, $s1, 4

move:   add  $s2, $s2, $s4      # ball moves
        add  $s3, $s3, $s5

        slti $t1, $s3, 1        # hit top wall
        beq  $t1, $0, bot
        add  $s3, $0, $0
        addi $s5, $0, 2
bot:    slti $t1, $s3, 472      # hit bottom wall
        bne  $t1, $0, lpad
        addi $s3, $0, 472
        addi $s5, $0, -2

lpad:   slt  $t1, $s4, $0       # only check left paddle going left
        beq  $t1, $0, rpad
        slti $t1, $s2, 24       # ball at paddle face
        beq  $t1, $0, rpad
        slti $t1, $s2, 12       # already past it
        bne  $t1, $0, rpad
        addi $t2, $s3, 8
        slt  $t1, $s0, $t2      # p1y < by+8
        beq  $t1, $0, rpad
        addi $t2, $s0, 64
        slt  $t1, $s3, $t2      # by < p1y+64
        beq  $t1, $0, rpad
        addi $s4, $0, 3         # bounce right

rpad:   slt  $t1, $0, $s4       # only check right paddle going right
        beq  $t1, $0, miss
        slti $t1, $s2, 609      # bx+8 > 616
        bne  $t1, $0, miss
        slti $t1, $s2, 620
        beq  $t1, $0, miss
        addi $t2, $s3, 8
        slt  $t1, $s1, $t2
        beq  $t1, $0, miss
        addi $t2, $s1, 64
        slt  $t1, $s3, $t2
        beq  $t1, $0, miss
        addi $s4, $0, -3        # bounce left

miss:   slti $t1, $s2, 1        # off the left side, p2 scores
        beq  $t1, $0, miss2
        addi $s7, $s7, 1
        addi $s4, $0, -3        # serve to whoever got scored on
        j    serve
miss2:  slti $t1, $s2, 632      # off the right side, p1 scores
        bne  $t1, $0, draw
        addi $s6, $s6, 1
        addi $s4, $0, 3

serve:  addi $s2, $0, 316       # reset ball
        addi $s3, $0, 236
        slti $t1, $s6, 10       # someone past 9, new game
        beq  $t1, $0, newgm
        slti $t1, $s7, 10
        bne  $t1, $0, draw
newgm:  add  $s6, $0, $0
        add  $s7, $0, $0

draw:   sw   $s0, 0x100($0)     # push everything to the screen
        sw   $s1, 0x104($0)
        sw   $s2, 0x108($0)
        sw   $s3, 0x10c($0)
        sw   $s6, 0x110($0)
        sw   $s7, 0x114($0)
        eret
