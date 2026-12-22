; skbn.s 倉庫番(ファミコン/NES,6502,ca65)
; ca65 skbn.s && ld65 -t none -S $DFF0 -D __STACKSTART__=69632 skbn.o -o skbn.nes
; 十字キー:移動 START:やり直し クリアで次面(全4面)
; 面は dat_skbn.txt を埋め込み。セル値 0床1ゴール2荷物3荷物上4自分5自分上6壁
ptr=$10 ;面位置(2byte)
pos=$12 ;自分位置(横16区切り)
d=$13   ;移動量
btn=$14
prev=$15
new=$16 ;押した瞬間
lv=$17  ;面番号
idx=$18
t1=$19  ;一歩先
t2=$1a  ;二歩先
a0=$1b  ;描画先(2byte)
a1=$1c
tmp=$1d
.byte "NES",$1a,$34,0,0,8,0,$0f,0,7 ;NES2.0 PRG8KB,CHR RAM8KB
.res 4
reset:
sei
cld
ldx #$ff
txs
lda #0
sta $2000
sta $2001
sta lv
sta prev
:bit $2002 ;PPU安定待ちx2
bpl :-
:bit $2002
bpl :-
lda #0 ;CHR RAMへタイル(単色)
sta $2006
sta $2006
ldx #0
tl:ldy #8
:lda tiles,x
sta $2007
inx
dey
bne :-
ldy #8
lda #0
:sta $2007
dey
bne :-
cpx #56
bne tl
lda #$20 ;画面を床で埋める
sta $2006
lda #0
sta $2006
ldx #4
ldy #0
:sta $2007
dey
bne :-
dex
bne :-
lda #$3f ;黒地に白
sta $2006
lda #0
sta $2006
lda #$0f
sta $2007
lda #$30
sta $2007
jsr load
main:
bit $2002 ;VBlank待ち
bpl main
lda #1 ;パッド読取
sta $4016
lda #0
sta $4016
ldx #8
:lda $4016
lsr a
rol btn
dex
bne :-
lda prev
eor #$ff
and btn
sta new
lda btn
sta prev
lda new
and #$10 ;START=やり直し
beq :+
jsr load
jmp main
:ldx #3 ;方向(右左下上)
:lda new
and bits,x
bne :+
dex
bpl :-
jmp main
:lda dirs,x
sta d
lda pos
clc
adc d
sta t1
sta t2
tax
lda $300,x
cmp #2
bcc move ;床/ゴール
cmp #4
bcs main ;壁
lda t1
clc
adc d
sta t2
tax
lda $300,x
cmp #2
bcs main ;押せない
clc
adc #2 ;荷物前進(上なら3)
sta $300,x
move:
ldx t1 ;自分前進(上なら5)
lda $300,x
and #1
ora #4
sta $300,x
ldx pos ;元を床/ゴールへ
lda $300,x
sec
sbc #4
sta $300,x
ldx pos ;3マス再描画
jsr draw
ldx t1
jsr draw
ldx t2
jsr draw
lda #0 ;スクロール復帰
sta $2005
sta $2005
lda t1
sta pos
ldx #0 ;未達の荷物はあるか
scan:lda $300,x
cmp #2
bne :+
jmp main
:inx
bne scan
inc lv ;次面(4面で最初へ)
lda lv
and #3
sta lv
jsr load
jmp main
load: ;lv面読込+全面描画
lda #0
sta $2001
lda #<dat
sta ptr
lda #>dat
sta ptr+1
ldx lv
beq clr
skip:ldy #0 ;Eをlv個飛ばす
:lda (ptr),y
jsr incp
cmp #'E'
bne :-
jsr incp ;E後の改行も
dex
bne skip
clr:ldx #0 ;マップ初期化
lda #0
sta idx
:sta $300,x
inx
bne :-
parse:
ldy #0
lda (ptr),y
jsr incp
cmp #'E'
beq dall
cmp #$0a ;改行
bne cell
lda idx
and #$f0
clc
adc #$10
sta idx
jmp parse
cell:
ldx #6 ;文字→値(表順=値)
:cmp chars,x
beq :+
dex
bpl :-
:txa
ldx idx
sta $300,x
cmp #4
bcc :+
cmp #6
bcs :+
stx pos
:inc idx
jmp parse
dall:
ldx #0
:jsr draw
inx
cpx #240
bne :-
lda #$0a ;BG表示
sta $2001
lda #0
sta $2005
sta $2005
rts
incp:
inc ptr
bne :+
inc ptr+1
:rts
draw: ;X番マスを2x2描画
lda #0
sta a1
txa ;先=$20E7+行*64+列*2
and #$f0
asl a
rol a1
asl a
rol a1
sta tmp
txa
and #$0f
asl a
clc
adc #$e7
adc tmp
sta a0
lda a1
adc #$20
sta a1
jsr seta
lda $300,x
sta $2007
sta $2007
lda a0
clc
adc #32
sta a0
bcc :+
inc a1
:jsr seta
lda $300,x
sta $2007
sta $2007
rts
seta:
lda a1
sta $2006
lda a0
sta $2006
rts
bits:.byte 1,2,4,8
dirs:.byte 1,255,16,240
chars:.byte " .oOtT#"
tiles: ;床,ゴール,荷物,荷物上,自分,自分上,壁
.byte 0,0,0,0,0,0,0,0
.byte 0,0,$18,$3c,$3c,$18,0,0
.byte $ff,$c3,$a5,$99,$99,$a5,$c3,$ff
.byte $ff,$bd,$db,$e7,$e7,$db,$bd,$ff
.byte $3c,$7e,$ff,$db,$ff,$ff,$7e,$3c
.byte $bd,$7e,$ff,$db,$ff,$ff,$7e,$bd
.byte $ff,$88,$88,$88,$ff,$22,$22,$22
dat:.incbin "dat_skbn.txt"
.byte 'E' ;最終面の終端
.res 7406 ;ベクタまで埋める
.assert *=$fffa,error,"adjust .res"
.word reset,reset,reset
