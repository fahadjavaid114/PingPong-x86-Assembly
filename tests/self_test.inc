; Self-contained guest test: inspect the real game variables and actual routines.
; No keyboard input is required. A DOS file reports result to the mounted test directory.
testFile db 'RESULT.TXT', 0
passText db 'PASS: initialization, walls, paddle hits, misses and movement limits', 13, 10
passLen equ $ - passText
failText db 'FAIL: game routine regression', 13, 10
failLen equ $ - failText

%macro VERIFY_WORD 2
    cmp word [%1], %2
    je %%verified
    jmp self_test_fail
%%verified:
%endmacro

self_test:
    push cs
    pop ds
    cld
    call initGame
    VERIFY_WORD FieldWidth, 76
    VERIFY_WORD BallPos, 2000
    VERIFY_WORD P1pos, 2076
    VERIFY_WORD P2pos, 1922
    VERIFY_WORD score1, 0
    VERIFY_WORD score2, 0

    ; Center to next diagonal position.
    call advanceBall
    VERIFY_WORD BallPos, 1838
    VERIFY_WORD NextPos, 1838
    VERIFY_WORD BallMotion, -162

    ; Top and bottom boundary reflections keep the ball inside.
    mov word [BallPos], 2*160+40*2
    mov word [BallDX], -1
    mov word [BallDY], -1
    call advanceBall
    VERIFY_WORD BallDY, 1
    VERIFY_WORD BallPos, 3*160+39*2
    mov word [BallPos], 22*160+40*2
    mov word [BallDY], 1
    call advanceBall
    VERIFY_WORD BallDY, -1
    VERIFY_WORD BallPos, 21*160+39*2

    ; Left paddle hit: row 13 is bottom tip of P2 centered at row 12.
    mov word [BallPos], 12*160+2*2
    mov word [BallDX], -1
    mov word [BallDY], 1
    call advanceBall
    VERIFY_WORD BallDX, 1
    VERIFY_WORD BallPos, 13*160+3*2
    VERIFY_WORD score1, 0

    ; Left miss awards a point to right player (P1).
    mov word [BallPos], 5*160+2*2
    mov word [BallDX], -1
    mov word [BallDY], 1
    call advanceBall
    VERIFY_WORD BallPos, 2000
    VERIFY_WORD score1, 1
    VERIFY_WORD BallDX, 1

    ; Right paddle hit and miss.
    mov word [BallPos], 12*160+77*2
    mov word [BallDX], 1
    mov word [BallDY], -1
    call advanceBall
    VERIFY_WORD BallDX, -1
    VERIFY_WORD BallPos, 11*160+76*2
    VERIFY_WORD score2, 0
    mov word [BallPos], 5*160+77*2
    mov word [BallDX], 1
    mov word [BallDY], 1
    call advanceBall
    VERIFY_WORD BallPos, 2000
    VERIFY_WORD score2, 1
    VERIFY_WORD BallDX, -1

    ; Neither paddle tip may cross the top or bottom wall.
    mov word [P1pos], 3*160+78*2
    call upP1
    VERIFY_WORD P1pos, 3*160+78*2
    call downP1
    VERIFY_WORD P1pos, 4*160+78*2
    mov word [P1pos], 21*160+78*2
    call downP1
    VERIFY_WORD P1pos, 21*160+78*2
    mov word [P2pos], 3*160+1*2
    call upP2
    VERIFY_WORD P2pos, 3*160+1*2
    mov word [P2pos], 21*160+1*2
    call downP2
    VERIFY_WORD P2pos, 21*160+1*2

    ; Toggle pause and resume.
    VERIFY_WORD GameState, 0xffff
    call changeGameState
    VERIFY_WORD GameState, 0
    call changeGameState
    VERIFY_WORD GameState, 0xffff

    mov si, passText
    mov di, passLen
    xor bp, bp
    jmp self_test_write
self_test_fail:
    mov si, failText
    mov di, failLen
    mov bp, 1
self_test_write:
    mov ah, 0x3c
    xor cx, cx
    mov dx, testFile
    int 0x21
    jc .exit
    mov bx, ax
    mov ah, 0x40
    mov cx, di
    mov dx, si
    int 0x21
    mov ah, 0x3e
    int 0x21
.exit:
    mov ax, bp
    mov ah, 0x4c
    int 0x21
