org 100h 
jmp start

GameState: dw 0
BallPos: dw 0
NextPos: dw 0
BallMotion: dw 0
P1pos: dw 06
P2pos: dw 0
score1: dw 0
score2: dw 0
WinText: db 'won the game', 0
Tie: db 'A tied match', 0
P1: db 'Player 1', 0
P2: db 'Player 2', 0
PT1: db 'Name of Player-1:', 0
PT2: db 'Name of Player-2:', 0
msg: db 'PING PONG',0

BallDelay: dw 2
FieldWidth: dw 38
WidthProtection: dw 1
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
l7:
	lodsb
	stosw
	cmp al, 0
	jnz l7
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
	cmp word[P1pos], 640
	jle p1u
	sub word[P1pos], 160
	p1u:
	ret

upP2:
	cmp word[P2pos], 640
	jle p2u
	sub word[P2pos], 160
	p2u:
	ret

downP1:
	cmp word[P1pos], 3360
	jge p1d
	add word[P1pos], 160
	p1d:
	ret

downP2:
	cmp word[P2pos], 3360
	jge p2d
	add word[P2pos], 160
	p2d:
	ret

upWall:
	add word[BallMotion], 320
	jmp nextIteration

downWall:
	add word[BallMotion], -320
	jmp nextIteration

rightWall:
	add word[BallMotion], -4
	ret

leftWall:
	add word[BallMotion], 4
	ret

changeGameState:
	not word[GameState]
	ret

delay:
	push ax
	push cx
	mov ax, 0x8600
	mov cx, [BallDelay]
	int 0x15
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

	mov di, 3880
	mov ax, 0x0700
	mov si, msg
	l1:
		lodsb
		stosw
		cmp al, 0
		jnz l1
	mov di, 24
	mov si, P1
	l2:
		lodsb
		stosw
		cmp al, 0
		jnz l2
	mov di, 84
	mov si, P2
	l3:
		lodsb
		cmp al, 0
		jnz l3
	sub si, P2
	shl si, 1
	mov di, 138
	sub di, si
	mov si, P2
	l4:
		lodsb
		stosw
		cmp al, 0
		jnz l4
	mov ax, [score1]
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
	mov ax, [score2]
	mov di, 94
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
	call displayMSG

	cmp word[WidthProtection], 1
	jne skipChecks
		cmp word[FieldWidth], 15
		jge sc1
		mov ax, 0x4C00
		int 0x21
		sc1:
		cmp word[FieldWidth], 38
		jle skipChecks
		mov ax, 0x4C00
		int 0x21
	skipChecks:
	call clear
	mov ax, 0xB800
	mov es, ax
	mov di, 160
	mov ax, 0x0720
	mov si, PT1
	pn1:
		lodsb
		stosw
		cmp al, 0
		jnz pn1
	push di
	mov ax, P1
	mov ax, 0x0720
	mov di, 320
	mov si, PT2
	pn2:
		lodsb
		stosw
		cmp al, 0
		jnz pn2
	push di
	mov ax, P2
	mov ax, [FieldWidth]
	shl ax, 1
	mov [FieldWidth], ax
	mov word[BallPos], 2000
	mov word[NextPos], 2000
	mov word[BallMotion], -158
	mov word[GameState], 0xFFFF
	mov word[P2pos], 558
	mov ax, [FieldWidth]
	sub word[P2pos], ax
	mov word[P1pos], 560
	add word[P1pos], ax
	mov word[score1], 0
	mov word[score2], 0
	lewp:
		mov ax, 0x0100
		int 0x16
		jz updateBall
		jmp checkInputs
		updateBall:
		cmp word[GameState], 0
		jnz cont
		mov ax, 0
		int 0x16
		cmp ah, 0x39
		jnz lewp
		call changeGameState
		cont:
		call delay
		call display
		push ax
		push bx
		push dx
		startIteration:
			mov ax, [BallMotion]
			add [NextPos], ax
			mov ax, [BallMotion]
			checkSides:
				mov ax, 0xB800
				mov es, ax
				mov di, [NextPos]
				cmp word[es:di], 0x0020
				jnz checkWalls
				cmp word[BallMotion], -158
				jnz sk1
				call incScore1
				sk1:
				cmp word[BallMotion], 162
				jnz sk2
				call incScore1
				sk2:
				cmp word[BallMotion], 158
				jnz sk3
				call incScore2
				sk3:
				cmp word[BallMotion], -162
				jnz sk4
				call incScore2
				sk4:
				mov word[BallPos], 2000
				mov word[NextPos], 2000
				mov ax, [BallMotion]
				not ax
				add ax, 1
				mov word[BallMotion], ax
			checkWalls:
				cmp word[NextPos], 318 
					jge checkLowWall
					jmp upWall
			checkLowWall:
				cmp word[NextPos], 3680
					jle checkPlayers
					jmp downWall
			checkPlayers:
				mov ax, 0xB800
				mov es, ax
				mov di, [NextPos]
				cmp word[es:di], 0x0CDB
				jnz R1
				call rightWall
				jmp nextIteration
				R1:
				cmp word[es:di+2], 0x0CDB
				jnz checkLeftPlr
				call rightWall
				jmp nextIteration
			checkLeftPlr:
				mov ax, 0xB800
				mov es, ax
				mov di, [NextPos]
				cmp word[es:di], 0x02DB
				jnz L1
				call leftWall
				jmp nextIteration
				L1:
				cmp word[es:di-2], 0x02DB
				jnz nextIteration
				call leftWall
			nextIteration:
				mov ax, [BallMotion]
				add word[BallPos], ax
				mov ax, [BallPos]
				mov [NextPos], ax
				pop dx
				pop bx
				pop ax
				mov ax, [winScore]
				cmp ax, [score1]
				je end
				cmp ax, [score2]
				je end
				jmp lewp
		checkInputs:
			mov ax, 0
			int 0x16
			cmp ah, 0
			jz endIteration
			cmp ah, 0x48
			jne i0
			call upP1
			i0:
			cmp ah, 0x50
			jne i1
			call downP1
			i1:
			cmp ah, 0x11
			jne i2
			call upP2
			i2:
			cmp ah, 0x1F
			jne i3
			call downP2
			i3:
			cmp ah, 0x39
			jne i4
			call changeGameState
			i4:
			cmp ah, 0x01
			je end
			endIteration:
			call display
			jmp lewp
	end:
	mov ax, 0xB800
	mov es, ax
	mov di, 2140
	mov ax, 0x0700
	mov bx, [score1]
	mov dx, [score2]
	cmp dx, bx
	je w1
		cmp bx, dx
		jl w2
		mov si, P1
		jmp w3
			w2:
			mov si, P2
			w3:
				lodsb
				stosw
				cmp al, 0
				jnz w3
			mov si, WinText
			w4:
				lodsb
				stosw
				cmp al, 0
				jnz w4
		jmp END
	w1:
		mov di, 2140
		mov si, Tie
		w5:
			lodsb
			stosw
			cmp al, 0
			jnz w5
	END:
	mov ax, 0x4C00
	int 0x21
