bits 16
cpu 8086
org 100h
%ifdef SELF_TEST
    jmp self_test
%else
    jmp start
%endif

GameState: dw 0
BallPos: dw 0
NextPos: dw 0
BallMotion: dw 0
BallDX: dw -1
BallDY: dw -1
P1pos: dw 06
P2pos: dw 0
score1: dw 0
score2: dw 0
; Center rows 3..21 leave one paddle tip in each neighboring interior row.
PADDLE_TOP_LIMIT equ 4 * 160
PADDLE_BOTTOM_LIMIT equ 21 * 160
WinText: db ' wins the game', 0
endPrompt: db 'Press any key to return to DOS', 0
PauseText: db 'PAUSED - SPACE to resume, ESC to quit', 0
Tie: db 'A tied match', 0
P1: db 'Player 1 (Right)', 0
P2: db 'Player 2 (Left)', 0
msg: db 'PING PONG',0
controls: db 'W/S: left | UP/DOWN: right | SPACE: pause | ESC: quit', 0

BallDelay: dw 2
FieldWidth: dw 38
Ball: dw 0x0203
winScore: dw 3



clear:
	push ax
	push cx
	push es
	push di
	mov ax, 0xB800
	mov es, ax
	mov di, 0
	mov cx, 2000
	mov ax, 0x0720
	rep stosw
	pop di
	pop es
	pop cx
	pop ax
	ret



; ES:DI = video destination, DS:SI = zero-terminated text, AH = attribute.
printString:
    lodsb
    test al, al
    jz .done
    stosw
    jmp printString
.done:
    ret

displayMSG:
call clear
push ax
push es
push di
push si
push cx
push dx

mov ax,0xb800
mov es,ax
mov ah, 0x0e
mov di, 1800
mov si, msg
call printString
mov ah, 86h   
mov cx, 0x002D
mov dx, 0xC6C0 
int 15h        

pop dx
pop cx
pop si
pop di
pop es
pop ax
ret



incScore1:
	inc word[score1]
	ret

incScore2:
	inc word[score2]
	ret

upP1:
	cmp word[P1pos], PADDLE_TOP_LIMIT
	jle p1u
	sub word[P1pos], 160
	p1u:
	ret

upP2:
	cmp word[P2pos], PADDLE_TOP_LIMIT
	jle p2u
	sub word[P2pos], 160
	p2u:
	ret

downP1:
	cmp word[P1pos], PADDLE_BOTTOM_LIMIT
	jge p1d
	add word[P1pos], 160
	p1d:
	ret

downP2:
	cmp word[P2pos], PADDLE_BOTTOM_LIMIT
	jge p2d
	add word[P2pos], 160
	p2d:
	ret

; Synchronize the original byte-offset velocity with signed row/column motion.
syncMotion:
    push ax
    push bx
    mov ax, [BallDY]
    mov bx, 160
    imul bx
    mov bx, [BallDX]
    shl bx, 1
    add ax, bx
    mov [BallMotion], ax
    pop bx
    pop ax
    ret

resetBall:
    mov word [BallPos], 2000
    mov word [NextPos], 2000
    neg word [BallDX]
    call syncMotion
    ret

; Move one cell diagonally, checking walls and geometric paddle locations.
; P1 is on the right, P2 on the left. ES:video is never used for collision.
advanceBall:
    push ax
    push bx
    push cx
    push dx
    push si
    mov ax, [BallPos]
    xor dx, dx
    mov si, 160
    div si
    mov bx, ax              ; row
    mov cx, dx
    shr cx, 1              ; column
    add bx, [BallDY]
    cmp bx, 1
    jg .checkBottom
    neg word [BallDY]
    add bx, 2
.checkBottom:
    cmp bx, 23
    jl .moveHoriz
    neg word [BallDY]
    sub bx, 2
.moveHoriz:
    add cx, [BallDX]
    mov ax, 78
    sub ax, [FieldWidth]
    shr ax, 1
    cmp cx, ax
    jg .checkRight
    mov ax, [P2pos]
    xor dx, dx
    div si
    sub ax, bx
    cmp ax, -1
    jl .leftMiss
    cmp ax, 1
    jg .leftMiss
    mov word [BallDX], 1
    add cx, 2
    jmp .store
.leftMiss:
    call incScore1
    call resetBall
    jmp .done
.checkRight:
    mov ax, 80
    add ax, [FieldWidth]
    shr ax, 1
    cmp cx, ax
    jl .store
    mov ax, [P1pos]
    xor dx, dx
    div si
    sub ax, bx
    cmp ax, -1
    jl .rightMiss
    cmp ax, 1
    jg .rightMiss
    mov word [BallDX], -1
    sub cx, 2
    jmp .store
.rightMiss:
    call incScore2
    call resetBall
    jmp .done
.store:
    mov ax, bx
    mul si
    shl cx, 1
    add ax, cx
    mov [BallPos], ax
    mov [NextPos], ax
    call syncMotion
.done:
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

changeGameState:
	not word[GameState]
	ret

delay:
    push ax
    push cx
    push dx
    mov ax, 0x8600
    mov cx, [BallDelay]
    xor dx, dx
    int 0x15
    pop dx
    pop cx
    pop ax
    ret


display:
	call clear
	push ax
	push bx
	push cx
	push dx
	push es
	push di
	push si
	mov ax, 0xB800
	mov es, ax
	mov di, 238
	sub di, [FieldWidth]
	mov ax, 242
	add ax, [FieldWidth]

	TopBottomWalls:
		mov word[es:di], 0x01CD
		add di, 3520
	    mov word[es:di], 0x01CD
		sub di, 3520
		add di, 2
		cmp di, ax
		jnz TopBottomWalls

	mov di, 398
	sub di, [FieldWidth]
	mov ax, [FieldWidth]
	shl ax, 1
	add ax, 2
	LeftRightWalls:
		mov word[es:di], 0x0020
		add di, ax
		mov word[es:di], 0x0020
		sub di, ax
		add di, 160
		cmp di, 3600
		jl LeftRightWalls
	mov di, [BallPos]
	mov ax, [Ball]
	mov word[es:di], ax
	mov di, 646
	mov ax, 0x0720
	mov di, [P1pos]
	mov word[es:di], 0x01DB
	mov word[es:di+160], 0x0CDB
	mov word[es:di-160], 0x0CDB
	mov di, [P2pos]
	mov word[es:di], 0x02DB
	mov word[es:di+160], 0x0CDB
	mov word[es:di-160], 0x0CDB

	    mov di, 3844
    mov ax, 0x0700
    mov si, controls
    call printString
    mov di, 4
    mov si, P2
    call printString
    mov di, 114
    mov si, P1
    call printString
    cmp word [GameState], 0
    jne .scores
    mov di, 1780
    mov si, PauseText
    call printString
.scores:
    mov ax, [score2]
	mov bx, 10
	mov di, 64
	l5:
		mov dx, 0
		div bx
		add dx, 0x0030
		mov dh, 0x07
		mov word[es:di], dx
		sub di, 2
		cmp ax, 0
		jnz l5
	mov ax, [score1]
	mov di, 150
	l6:
		mov dx, 0
		div bx
		add dx, 0x0030
		mov dh, 0x07
		mov word[es:di], dx
		sub di, 2
		cmp ax, 0
		jnz l6
	pop si
	pop di
	pop es
	pop dx
	pop cx
	pop bx
	pop ax
	ret

start:
    push cs
    pop ds
    cld
    mov ax, 0x0003
    int 0x10
    call displayMSG

    cmp word [FieldWidth], 15
    jl invalidWidth
    cmp word [FieldWidth], 38
    jle skipChecks
invalidWidth:
    mov ax, 0x4c01
    int 0x21
	skipChecks:
    call clear
    call initGame
    jmp gameLoop

initGame:
	mov ax, [FieldWidth]
	shl ax, 1
	mov [FieldWidth], ax
	mov word[BallPos], 2000
	mov word[NextPos], 2000
	mov word [BallDX], -1
    mov word [BallDY], -1
    call syncMotion
	mov word[GameState], 0xFFFF
	mov word[P2pos], 1998
	mov ax, [FieldWidth]
	sub word[P2pos], ax
	mov word[P1pos], 2000
	add word[P1pos], ax
	mov word[score1], 0
	mov word[score2], 0
    ret

gameLoop:
    cmp word [GameState], 0
    jne running
    xor ax, ax
    int 0x16
    call handleKey
    call display
    jmp gameLoop
running:
    mov ah, 1
    int 0x16
    jz nextFrame
    xor ax, ax
    int 0x16
    call handleKey
    cmp word [GameState], 0
    je pausedFrame
nextFrame:
    call delay
    call advanceBall
    call display
    mov ax, [winScore]
    cmp [score1], ax
    jb .checkScore2
    jmp end
.checkScore2:
    cmp [score2], ax
    jb .keepPlaying
    jmp end
.keepPlaying:
    jmp gameLoop
pausedFrame:
    call display
    jmp gameLoop
handleKey:
    cmp ah, 0x01
    je quit
    cmp ah, 0x48
    jne .downRight
    call upP1
    ret
.downRight:
    cmp ah, 0x50
    jne .upLeft
    call downP1
    ret
.upLeft:
    cmp ah, 0x11
    jne .downLeft
    call upP2
    ret
.downLeft:
    cmp ah, 0x1f
    jne .pause
    call downP2
    ret
.pause:
    cmp ah, 0x39
    jne .done
    call changeGameState
.done:
    ret
quit:
    mov ax, 0x4c00
    int 0x21
end:
    mov ax, 0xB800
    mov es, ax
    mov di, 2120
    mov ax, 0x0700
    mov bx, [score1]
    mov dx, [score2]
    cmp dx, bx
    je .tie
    cmp bx, dx
    jl .leftWon
    mov si, P1
    jmp .winner
.leftWon:
    mov si, P2
.winner:
    call printString
    mov si, WinText
    call printString
    jmp .prompt
.tie:
    mov si, Tie
    call printString
.prompt:
    mov di, 2440
    mov si, endPrompt
    call printString
    xor ax, ax
    int 0x16
	END:
	mov ax, 0x4C00
	int 0x21

%ifdef SELF_TEST
%include "tests/self_test.inc"
%endif
