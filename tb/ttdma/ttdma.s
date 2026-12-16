; TTDMA.PRG: does a SCSI DMA read into TT-RAM reach the CPU (TT060: past the
; 68060's caches and the Fast RAM front end's)?
;  1. fill a 4 KB buffer (BSS, TT-RAM with the header's flags) with $AAAAAAAA
;     and read it all back, so every cache holds those lines
;  2. Fread C:\TEST.BIN (4096 bytes, long k = $5A000000 + k) into it: whole
;     sectors, which GEMDOS reads straight into the buffer (the disk's DMA)
;  3. compare: the number of long words that do not match goes to $3E8, the
;     buffer's address to $3EC, then $D0E0600D to $3E0 (the simulator's --done)
; vasmm68k_mot -Ftos -o TTDMA.PRG ttdma.s, then header flags (offset 22) = 7
	clr.l	-(sp)			; Super(0): low memory for the results
	move.w	#$20,-(sp)
	trap	#1
	addq.l	#6,sp

	lea	buf,a0
	move.w	#1023,d0
.fill:	move.l	#$AAAAAAAA,(a0)+
	dbra	d0,.fill
	lea	buf,a0
	move.w	#1023,d0
	moveq	#0,d1
.read:	add.l	(a0)+,d1
	dbra	d0,.read

	clr.w	-(sp)			; Fopen('C:\TEST.BIN', 0)
	pea	fname
	move.w	#$3d,-(sp)
	trap	#1
	addq.l	#8,sp
	move.l	#$EEEEEEEE,d3		; no file: this count
	move.w	d0,d6
	bmi.s	.done
	pea	buf			; Fread(h, 4096, buf)
	move.l	#4096,-(sp)
	move.w	d6,-(sp)
	move.w	#$3f,-(sp)
	trap	#1
	lea	12(sp),sp
	move.l	d0,d7
	move.w	d6,-(sp)		; Fclose
	move.w	#$3e,-(sp)
	trap	#1
	addq.l	#4,sp
	move.l	#$DDDDDDDD,d3		; a short read: this count
	cmp.l	#4096,d7
	bne.s	.done

	lea	buf,a0
	moveq	#0,d2
	moveq	#0,d3
.cmp:	move.l	d2,d4
	or.l	#$5A000000,d4
	cmp.l	(a0)+,d4
	beq.s	.ok
	addq.l	#1,d3
.ok:	addq.l	#1,d2
	cmp.l	#1024,d2
	bne.s	.cmp

.done:	move.l	d3,$3E8.w
	move.l	#buf,$3EC.w
	move.l	#$D0E0600D,$3E0.w
	lea	msg,a0			; "TTDMA bad=........ at=........"
	move.l	d3,d0
	lea	10(a0),a1
	bsr.s	hex
	move.l	#buf,d0
	lea	22(a0),a1
	bsr.s	hex
	pea	msg
	move.w	#9,-(sp)
	trap	#1
	addq.l	#6,sp
	clr.w	-(sp)
	trap	#1

hex:	moveq	#7,d1			; d0 as 8 hex digits at (a1)
.h:	rol.l	#4,d0
	move.b	d0,d2
	and.w	#15,d2
	move.b	digits(pc,d2.w),(a1)+
	dbra	d1,.h
	rts
digits:	dc.b	"0123456789ABCDEF"

	data
fname:	dc.b	"C:\TEST.BIN",0
msg:	dc.b	"TTDMA bad=........ at=........",13,10,0
	even
	bss
	ds.b	512			; (so buf is not at the very start of the BSS)
buf:	ds.l	1024
