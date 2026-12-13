# 3.5" floppy. Generate both labels, injection-molded case and brushed
# metal shutter at 256x256, then project the two faces and five edges.
.section .bss
.balign 64
front: .skip 256*256*4
back:  .skip 256*256*4
disk_corners: .skip 10*8
disk_u: .skip 16
disk_v: .skip 16
disk_n: .skip 16
disk_x: .skip 4
disk_y: .skip 4
disk_z: .skip 4
disk_face: .skip 4
disk_light: .skip 4
disk_scale: .skip 4
.section .rodata
.balign 16
q14: .float 0.00006103515625,0.00006103515625,0.00006103515625,0
center_uv: .float 128,128,0,0
focal: .float 446
thickness: .float 5
shell:
 .short -128,-128, 111,-128, 128,-111, 128,128, -128,128
edge_colors: .long 0x677bb0,0x35467e,0x303f70,0x1b2451,0x182451
# Inclusive rectangle corners followed by the fill color
case_rects:
 .byte 0,0,255,255
 .long 0x060b25
 .byte 1,1,254,254
 .long 0x6695c9
 .byte 3,3,253,253
 .long 0x101539
 .byte 3,3,251,251
 .long 0x203777
 .byte 4,4,250,6
 .long 0x3c60a4
 .byte 27,1,216,83
 .long 0x5370b5
 .byte 27,0,214,81
 .long 0x0b163f
 .byte 29,3,210,79
 .long 0x142455
 .byte 83,2,188,77
 .long 0x141832
 .byte 148,15,177,73
 .long 0x08091a
 .byte 22,93,233,251
 .long 0x4165a0
 .byte 22,93,231,251
 .long 0x0e1731
 .byte 24,95,231,251
 .long 0x18275f
 .byte 8,225,19,243
 .long 0x0a1234
 .byte 9,226,18,232
 .long 0x5274af
 .byte 9,228,18,231
 .long 0x354273
 .byte 236,230,248,244
 .long 0x03051b
 .byte 237,244,249,245
 .long 0x4b6599
 .byte 66,1,204,81
 .long 0x050a18
 .byte 66,0,203,80
 .long 0x9ca7c5
 .byte 66,1,68,79
 .long 0xffffff
 .byte 69,78,201,79
 .long 0x626882
 .byte 67,1,202,2
 .long 0xffffff
 .byte 0xff
window_rects:
 .byte 144,7,179,73
 .long 0x727784
 .byte 146,9,180,73
 .long 0xffffff
 .byte 146,9,178,71
 .long 0x05071c
 .byte 148,11,176,69
 .long 0x262742
 .byte 149,31,175,69
 .long 0x14142a
 .byte 149,31,175,34
 .long 0x292845
 .byte 149,55,175,57
 .long 0x31304c
 .byte 149,40,175,42
 .long 0x212139
 .byte 0xff
label_rects:
 .byte 27,98,228,249
 .long 0xe9e5d8
 .byte 28,99,227,150
 .long 0x190f3b
 .byte 28,151,227,153
 .long 0xf32e76
 .byte 28,154,227,156
 .long 0xfb934f
 .byte 28,157,227,159
 .long 0xffdf53
 .byte 28,160,227,162
 .long 0x59d9dc
 .byte 28,163,227,165
 .long 0x327be3
 .byte 35,186,220,186
 .long 0x589ac1
 .byte 35,208,220,208
 .long 0x589ac1
 .byte 34,218,54,241
 .long 0x242751
 .byte 61,218,119,241
 .long 0xf74c7a
 .byte 0xff
back_rects:
 .byte 21,93,234,254
 .long 0x203777
 .byte 22,203,233,254
 .long 0x142450
 .byte 26,207,229,254
 .long 0x0f1642
 .byte 30,211,225,254
 .long 0x1d3362
 .byte 32,228,223,255
 .long 0xd8d7ce
 .byte 35,230,220,233
 .long 0x653a81
 .byte 0xff
hub_rects:
 .byte 118,121,137,140
 .long 0xf4feff
 .byte 118,121,135,138
 .long 0x060918
 .byte 135,148,150,157
 .long 0xffffff
 .byte 135,148,149,155
 .long 0x111028
 .byte 0xff
disk_text:  .asciz "AFTERGLOW   -   64K"
disk_desc:  .asciz "X86-64   *   128 BPM"
disk_side:  .asciz "A"
disk_count: .asciz " 1 / 1"
disk_hd:    .asciz "HD"
disk_back:  .asciz "   VORTEX   *   64K"
.section .text
# Draw a simple table of flat rectangles onto a 256-wide surface at ebp.
.rects:
 cmp byte ptr [rsi],255
 je .rects_out
 movzx ecx,byte ptr [rsi]
 movzx edx,byte ptr [rsi+1]
 imul edi,edx,256
 add edi,ecx
 lea edi,[rbp+rdi*4]
 movzx r8d,byte ptr [rsi+2]
 sub r8d,ecx
 inc r8d
 movzx r9d,byte ptr [rsi+3]
 sub r9d,edx
 mov eax,[rsi+4]
.rect_row:
 push rdi
 mov ecx,r8d
 rep stosd
 pop rdi
 add edi,1024
 dec r9d
 jns .rect_row
 add esi,8
 jmp .rects
.rects_out:
 ret

# esi string, edi pixel address, edx byte pitch, ecx ink.
tiny_text:
 lodsb
 test al,al
 jz .tiny_end
 movzx eax,al
 lea eax,[glyphs-32*8+rax*8]
 mov r9d,edi
 mov r10d,8
.tiny_r:
 mov r8b,[rax]
 inc eax
 mov r11d,8
.tiny_px:
 shl r8b,1
 jnc .tiny_skip
 mov [rdi],ecx
.tiny_skip:
 add edi,4
 dec r11d
 jnz .tiny_px
 lea edi,[rdi+rdx-32]
 dec r10d
 jnz .tiny_r
 lea edi,[r9+32]
 jmp tiny_text
.tiny_end:
 ret

.macro label_txt x,y,str,color
 lea edi,[rbp+(\x+\y*256)*4]
 mov esi,offset \str
 mov edx,1024
 mov ecx,\color
 call tiny_text
.endm
init_disk:
 save
 mov ebp,offset front
 mov esi,offset case_rects
 call .rects
 xor ebx,ebx
.brush:
 movzx eax,byte ptr [lattice+300+rbx]
 shr eax,4
 mov edx,ebx
 imul edx,edx,71
 sin14 edx
 sar edx,9
 add eax,edx
 add eax,176
 imul eax,eax,0x010101
 add eax,0x020819
 lea edi,[front+3*1024+69*4+rbx*4]
 mov ecx,75
.brushed:
 mov [rdi],eax
 add edi,1024
 dec ecx
 jnz .brushed
 inc ebx
 cmp ebx,132
 jb .brush
 mov esi,offset window_rects
 call .rects
 label_txt 6,14,disk_hd,0x6588ba
 # Five grip grooves, repeated at each edge of the casing.
 xor ebx,ebx
.groove:
 imul eax,ebx,8*1024
 lea edi,[front+6*4+159*1024+rax]
 mov ecx,13
 mov eax,0x0c204b
 rep stosd
 add edi,1024-13*4
 mov ecx,13
 mov eax,0x39609b
 rep stosd
 add edi,216*4
 mov ecx,13
 mov eax,0x0c204b
 rep stosd
 inc ebx
 cmp ebx,6
 jb .groove
 # The back is mirrored relative to the shutter.
 mov esi,offset front
 mov edi,offset back
 mov ecx,256*256
 rep movsd
 mov esi,offset label_rects
 call .rects
 label_txt 52,174,disk_text,0x181334
 label_txt 48,194,disk_desc,0x292450
 label_txt 41,226,disk_side,0xffffff
 label_txt 62,226,disk_count,0xffffff
 # Print a scaled copy of the actual chrome title, including the script.
 mov edi,offset front+99*1024+32*4
 xor ebx,ebx
.print_y:
 imul esi,ebx,W*3
 add esi,14*W
 lea esi,[brand_img+rsi*4]
 xor ecx,ecx
.print_x:
 mov eax,ecx
 imul eax,eax,10
 xor edx,edx
 mov r8d,3
 div r8d
 mov eax,[rsi+rax*4]
 test eax,eax
 jz .paper
 mov [rdi],eax
.paper:
 add edi,4
 inc ecx
 cmp ecx,192
 jb .print_x
 add edi,(256-192)*4
 inc ebx
 cmp ebx,52
 jb .print_y
 xor ebx,ebx
.barcode:
 test byte ptr [lattice+24000+rbx],1
 jz .barcode_next
 lea edi,[front+218*1024+135*4+rbx*4]
 mov ecx,23
.barcode_row:
 mov dword ptr [rdi],0x181637
 add edi,1024
 dec ecx
 jnz .barcode_row
.barcode_next:
 inc ebx
 cmp ebx,82
 jb .barcode

 mov ebp,offset back
 mov esi,offset back_rects
 call .rects
 label_txt 49,241,disk_back,0x121533
 mov r12d,-46
.spindle_y:
 mov ebx,-46
.spindle_x:
 mov eax,r12d
 imul eax,r12d
 mov edx,ebx
 imul edx,ebx
 add eax,edx
 cmp eax,45*45
 ja .outside
 mov ecx,0x05081f
 cmp eax,37*37
 ja .spindle_px
 mov ecx,0x556374
 cmp eax,35*35
 ja .spindle_px
 mov eax,ebx
 sub eax,r12d
 imul eax,eax,84
 sin14 eax
 sar eax,8
 add eax,175
 imul ecx,eax,0x010101
 add ecx,0x040811
.spindle_px:
 imul edi,r12d,256
 add edi,ebx
 mov [back+(128+130*256)*4+edi*4],ecx
.outside:
 inc ebx
 cmp ebx,46
 jl .spindle_x
 inc r12d
 cmp r12d,46
 jl .spindle_y
 mov esi,offset hub_rects
 call .rects
 restore
 ret


.macro basis offset_,a,b,c
 mov eax,\a
 mov ecx,\b
 mov edx,\c
 call rotate
 mov [disk_u+\offset_],eax
 mov [disk_v+\offset_],ecx
 mov [disk_n+\offset_],edx
.endm

fly_disk:
 mov eax,[age]
 sub eax,12288
 jl .no_disk
 save
 mov ebx,eax
 mov ecx,14336
 sub ecx,ebx
 jns .approach
 xor ecx,ecx
.approach:
 mov edx,ecx
 shr edx,3
 add edx,498
 mov [disk_z],edx
 imul ecx,ecx
 mov edi,ecx
 shr edi,15
 neg edi
 add edi,110
 imul ecx,ecx,3
 shr ecx,20
 neg ecx
 add ecx,455
 mov [disk_x],ecx
 mov eax,ebx
 shr eax,2
 cos14 eax
 imul eax,eax,26
 sar eax,14
 add eax,177
 mov [disk_y],eax
 mov esi,ebx
 shr esi,1
 cos14 esi
 sar esi,6
 mov edx,ebx
 shr edx,2
 sin14 edx
 sar edx,6
 sub edx,65
 mov ecx,ebx
 sub ecx,16896
 jle .stay
 mov eax,ecx
 sar eax,1
 add edi,eax
 imul ecx,ecx
 shr ecx,15
 add [disk_x],ecx
 shr ecx,1
 sub [disk_y],ecx
.stay:
 call set_rotation
 basis 0,16384,0,0
 basis 4,0,16384,0
 basis 8,0,0,16384
 mov eax,[disk_n+8]
 mov edx,eax
 neg edx
 cmovs edx,eax
 shr edx,7
 add edx,127
 mov [disk_light],edx
 mov ecx,offset front
 test eax,eax
 jns .face
 mov ecx,offset back
.face:
 mov [disk_face],ecx
 mov r12d,-5
 xor r13d,r13d
.disk_plane:
 mov ebx,offset shell
.edge_vert:
 movsx eax,word ptr [rbx]
 movsx ecx,word ptr [rbx+2]
 mov edx,r12d
 shl eax,6
 shl ecx,6
 shl edx,6
 call rotate
 mov esi,[disk_z]
 shl esi,6
 add esi,edx
 imul eax,eax,446
 cdq
 idiv esi
 add eax,[disk_x]
 mov [disk_corners+r13*8],eax
 imul eax,ecx,446
 cdq
 idiv esi
 add eax,[disk_y]
 mov [disk_corners+4+r13*8],eax
 add ebx,4
 inc r13d
 cmp ebx,offset shell+20
 jb .edge_vert
 neg r12d
 jg .disk_plane
 xor ebx,ebx
.edge3:
 lea r12d,[disk_corners+rbx*8]
 lea r13d,[r12+8]
 cmp ebx,4
 jne .edge_quad
 mov r13d,offset disk_corners
.edge_quad:
 mov rdi,r12
 mov rsi,r13
 lea rdx,[r12+40]
 mov ecx,[edge_colors+rbx*4]
 call triangle
 lea rdi,[r12+40]
 mov rsi,r13
 lea rdx,[r13+40]
 mov ecx,[edge_colors+rbx*4]
 call triangle
 inc ebx
 cmp ebx,5
 jb .edge3
 # Inverse perspective map. Transform a ray (x,y,f) into disk space,
 # intersect it with the visible z plane, and read the printed texel.
 cvtdq2ps xmm8,[disk_u]
 cvtdq2ps xmm9,[disk_v]
 cvtdq2ps xmm10,[disk_n]
 mulps xmm8,[q14]
 mulps xmm9,[q14]
 mulps xmm10,[q14]
 cvtsi2ss xmm1,dword ptr [disk_z]
 shufps xmm1,xmm1,0
 mulps xmm1,xmm10
 movaps xmm12,[center_uv]
 subps xmm12,xmm1
 shufps xmm1,xmm1,0xaa
 movss xmm11,[thickness]
 cmp dword ptr [disk_face],offset front
 jne .reverse
 subss xmm1,xmm11
 jmp .plane_set
.reverse:
 addss xmm1,xmm11
.plane_set:
 movaps xmm11,xmm1
 movss xmm0,[focal]
 shufps xmm0,xmm0,0
 mulps xmm10,xmm0
 cvtsi2ss xmm0,dword ptr [disk_x]
 shufps xmm0,xmm0,0
 mulps xmm0,xmm8
 subps xmm10,xmm0
 cvtsi2ss xmm0,dword ptr [disk_y]
 shufps xmm0,xmm0,0
 mulps xmm0,xmm9
 subps xmm10,xmm0
 mov edi,offset frame
 xor ebp,ebp
.disk_scan:
 movaps xmm13,xmm10
 xor ebx,ebx
.disk_pixel:
 pshufd xmm1,xmm13,0xaa
 movaps xmm0,xmm11
 divss xmm0,xmm1
 pxor xmm2,xmm2
 comiss xmm0,xmm2
 jbe .disk_px_done
 shufps xmm0,xmm0,0
 mulps xmm0,xmm13
 addps xmm0,xmm12
 movaps xmm4,xmm0
 cvttps2dq xmm0,xmm0
 movd eax,xmm0
 cmp eax,256
 jae .disk_px_done
 pshufd xmm1,xmm0,0x55
 movd edx,xmm1
 cmp edx,256
 jae .disk_px_done
 mov ecx,eax
 sub ecx,edx
 cmp ecx,239
 jg .disk_px_done
 # Punched write-protect hole.
 cmp edx,231
 jb .shell_px
 cmp edx,244
 jae .shell_px
 cmp eax,237
 jb .shell_px
 cmp eax,248
 jb .disk_px_done
.shell_px:
 mov esi,[disk_face]
 cmp eax,255
 jae .disk_px_done
 cmp edx,255
 jae .disk_px_done
 shl edx,8
 add eax,edx
 cvtdq2ps xmm0,xmm0
 subps xmm4,xmm0
 mulps xmm4,[dy1]
 cvttps2dq xmm4,xmm4
 packssdw xmm4,xmm4
 pshuflw xmm5,xmm4,0x55
 pshuflw xmm4,xmm4,0x00
 punpcklqdq xmm5,xmm5
 punpcklqdq xmm4,xmm4
 pxor xmm7,xmm7
 movq xmm0,[rsi+rax*4]
 movq xmm1,[rsi+rax*4+1024]
 punpcklbw xmm0,xmm7
 punpcklbw xmm1,xmm7
 psubw xmm1,xmm0
 pmullw xmm1,xmm5
 psllw xmm0,8
 paddw xmm0,xmm1
 psrlw xmm0,8
 movhlps xmm2,xmm0
 psubw xmm2,xmm0
 pmullw xmm2,xmm4
 psllw xmm0,8
 paddw xmm0,xmm2
 psrlw xmm0,8
 packuswb xmm0,xmm7
 movd eax,xmm0
 mov ecx,[disk_light]
 call scale_rgb
 mov [rdi],eax
.disk_px_done:
 addps xmm13,xmm8
 add edi,4
 inc ebx
 cmp ebx,W
 jb .disk_pixel
 addps xmm10,xmm9
 inc ebp
 cmp ebp,H
 jb .disk_scan
 restore
.no_disk:
 ret
