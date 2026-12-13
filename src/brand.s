# The big logotype is drawn into a mask at power-on. Values are in
# un-slanted pixels. Contours use even/odd filling, including the counters.
.section .rodata
brand_paths:
 .short 45
 .byte 0,0, 29,0, 43,53, 59,0, 87,0, 58,86, 28,86, 0,0, 255
 .short 130
 .byte 17,0, 65,0, 80,15, 80,69, 63,86, 15,86, 0,71, 0,17, 17,0, 255
 .short 130
 .byte 31,20, 49,20, 54,25, 54,60, 48,66, 31,66, 26,61, 26,25, 31,20, 255
 .short 216
 .byte 0,0, 64,0, 79,15, 79,41, 65,55, 85,86, 54,86, 37,58, 26,58, 26,86, 0,86, 0,0, 255
 .short 216
 .byte 26,19, 49,19, 54,24, 54,33, 49,38, 26,38, 26,19, 255
 .short 299
 .byte 0,0, 83,0, 83,22, 55,22, 55,86, 28,86, 28,22, 0,22, 0,0, 255
 .short 387
 .byte 0,0, 75,0, 65,21, 26,21, 26,33, 65,33, 57,52, 26,52, 26,65, 75,65, 65,86, 0,86, 0,0, 255
 .short 462
 .byte 5,0, 36,0, 51,24, 66,0, 96,0, 68,42, 97,86, 65,86, 49,61, 32,86, 0,86, 31,42, 5,0, 255
 # Three swept pinions on either side.
 .short -14
 .byte 0,0, 54,0, 58,12, 21,12, 0,0, 255
 .short -14
 .byte 15,19, 60,19, 64,30, 34,30, 15,19, 255
 .short -14
 .byte 31,37, 66,37, 69,46, 47,46, 31,37, 255
 .short 535
 .byte 29,0, 63,0, 50,12, 21,12, 29,0, 255
 .short 535
 .byte 16,19, 44,19, 31,30, 9,30, 16,19, 255
 .short 535
 .byte 4,37, 26,37, 15,46, 7,46, 1,42, 4,37, 255
 .short -1

brand_stops:
 .long 0,0xffffff, 3,0xe5ffff, 5,0x68d9ff, 10,0x2062de
 .long 16,0x12267c, 20,0x173b9e, 29,0x398ce6, 37,0x83f6ff
 .long 42,0xffffff, 43,0x481052, 45,0x13082c, 50,0x610962
 .long 57,0xba187d, 63,0xf13975, 71,0xff9858, 79,0xffed90, 86,0xfffffb, -1

# Pressure strokes. Each polyline starts with a nib radius and ends at 255.
# The signature is sheared upward along the baseline as the nib travels.
signature:
 .byte 2, 0,55, 12,39, 31,17, 44,5, 50,2, 50,6, 41,29, 34,50, 34,54, 255
 .byte 3, 48,10, 38,39, 35,51, 255
 .byte 2, 3,43, 26,36, 44,32, 63,30, 255
 # f
 .byte 2, 49,64, 54,47, 62,27, 73,9, 80,2, 84,2, 84,8, 78,16, 62,29, 56,35, 65,43, 66,49, 60,57, 52,61, 255
 .byte 3, 70,14, 58,39, 52,56, 255
 .byte 2, 54,34, 73,29, 104,26, 255
 # t e
 .byte 3, 95,11, 86,27, 75,48, 76,52, 255
 .byte 2, 76,52, 81,51, 99,39, 108,35, 113,29, 113,26, 108,25, 101,30, 94,40, 92,47, 94,52, 102,51, 115,43, 123,35, 255
 .byte 3, 102,29, 95,39, 93,46, 255
 # r
 .byte 2, 121,34, 126,24, 128,23, 126,32, 117,51, 122,42, 135,29, 141,26, 140,32, 136,37, 255
 .byte 3, 125,32, 117,50, 255
 # g
 .byte 2, 165,31, 160,26, 154,27, 145,35, 138,46, 138,51, 144,50, 154,42, 166,28, 155,52, 145,68, 137,74, 132,73, 132,68, 139,61, 165,46, 178,35, 255
 .byte 3, 146,35, 139,46, 139,50, 255
 .byte 3, 166,28, 151,59, 255
 # l
 .byte 2, 173,39, 191,21, 200,7, 199,3, 194,5, 184,17, 173,36, 169,48, 170,52, 176,51, 188,41, 255
 .byte 3, 184,18, 175,36, 170,48, 255
 # o w
 .byte 2, 209,29, 204,26, 198,28, 190,35, 185,45, 185,51, 190,52, 198,48, 205,41, 210,30, 207,32, 205,36, 209,38, 216,35, 224,27, 255
 .byte 3, 193,32, 186,43, 186,49, 255
 .byte 2, 226,26, 217,47, 217,52, 224,48, 237,32, 232,48, 233,52, 239,48, 251,31, 252,22, 255
 .byte 3, 226,27, 217,48, 255
 # speed underline
 .byte 2, 10,72, 39,66, 96,62, 132,61, 255
 .byte 1, 25,73, 54,68, 113,63, 255
 .byte 2, 164,61, 189,60, 239,62, 255
 .byte 1, 207,63, 246,64, 255
 .byte 0

.section .bss
.equ BRAND_H, 176
.balign 64
brand_pal:   .skip 90*4
brand_img:   .skip W*BRAND_H*4
brand_bits:  .skip W*BRAND_H
brand_dist:  .skip W*BRAND_H
brand_sheen: .skip W*4

.section .text
init_brand:
 save
 mov edi,offset brand_pal
 mov esi,offset brand_stops
 call ramp
 mov r12d,offset brand_paths
.path:
 movsx r13d,word ptr [r12]
 add r12,2
 cmp r13d,-1
 je .fill_brand
.segment:
 movzx edi,byte ptr [r12]
 movzx esi,byte ptr [r12+1]
 add r12,2
 movzx edx,byte ptr [r12]
 cmp edx,255
 jne .edge
 inc r12
 jmp .path
.edge:
 movzx ecx,byte ptr [r12+1]
 cmp esi,ecx
 je .segment
 jb .edgedown
 xchg esi,ecx
 xchg edx,edi
.edgedown:
 sub ecx,esi
 sub edx,edi
 mov eax,edx
 shl eax,16
 cdq
 idiv ecx
 add edi,r13d
 add edi,28
 shl edi,16
 mov edx,eax
 sar edx,1
 add edi,edx
 add edi,32768
 imul edx,esi,21337
 sub edi,edx
 sub eax,21337
 imul esi,esi,W
.edgey:
 mov edx,edi
 sar edx,16
 xor byte ptr [brand_bits+16*W+rsi+rdx],1
 add edi,eax
 add esi,W
 dec ecx
 jnz .edgey
 jmp .segment
.fill_brand:
 xor eax,eax
 xor ecx,ecx
.parity:
 xor al,[brand_bits+rcx]
 mov [brand_bits+rcx],al
 inc ecx
 cmp ecx,BRAND_H*W
 jb .parity
 call .distance

 # Inlaid enamel, white bevels and a purple extrusion underneath.
 mov r12d,9
.metal_y:
 mov r13d,8
 imul esi,r12d,W
 add esi,8
.metal_x:
 cmp byte ptr [brand_bits+rsi],0
 je .outer
 mov eax,r13d
 imul eax,eax,23
 sin14 eax
 sar eax,13
 lea edx,[r12-16]
 cmp edx,5
 jb .metalpal
 cmp edx,80
 ja .metalpal
 add edx,eax
.metalpal:
 mov eax,[brand_pal+rdx*4]
 cmp byte ptr [brand_dist+rsi],4
 ja .reflection
 cmp byte ptr [brand_bits+rsi-W],0
 je .white
 cmp byte ptr [brand_bits+rsi-1],0
 je .white
 cmp byte ptr [brand_bits+rsi+W],0
 je .lip
 cmp byte ptr [brand_bits+rsi+1],0
 je .lip
 cmp byte ptr [brand_bits+rsi-3*W-2],0
 je .brighter
 mov ecx,108
 call scale_rgb
 add eax,0x180638
 jmp .ink
.lip:
 mov eax,0xffbdec
 jmp .ink
.white:
 mov eax,0xffffff
 jmp .ink
.brighter:
 movd xmm0,eax
 mov ecx,0x74707a
 movd xmm1,ecx
 paddusb xmm0,xmm1
 movd eax,xmm0
 jmp .ink
.reflection:
 # Narrow etched reflection bands shared by all letters.
 lea ecx,[r13+r12*2]
 and ecx,127
 cmp ecx,20
 ja .ink
 mov edx,0x14202c
 cmp ecx,4
 jbe .facet
 mov edx,0x0b1219
.facet:
 movd xmm0,eax
 movd xmm1,edx
 paddusb xmm0,xmm1
 movd eax,xmm0
 jmp .ink
.outer:
 movzx ecx,byte ptr [brand_dist+rsi]
 mov eax,0x0b0328
 cmp ecx,1
 jbe .ink
 mov eax,0x79cfff
 cmp ecx,2
 je .ink
 mov eax,0x200637
 cmp ecx,4
 jbe .ink
 cmp byte ptr [brand_bits+rsi-5*W+2],0
 jne .extrude
 cmp byte ptr [brand_bits+rsi-9*W+4],0
 jne .extrude
 cmp byte ptr [brand_dist+rsi-9*W+4],2
 ja .transparent
 mov eax,0x100020
 jmp .ink
.extrude:
 mov eax,0x351363
 cmp byte ptr [brand_bits+rsi-10*W+5],0
 jne .ink
 mov eax,0xc932a3
 jmp .ink
.transparent:
 xor eax,eax
.ink:
 mov [brand_img+rsi*4],eax
 inc esi
 inc r13d
 cmp r13d,W-8
 jb .metal_x
 inc r12d
 cmp r12d,119
 jb .metal_y

 mov edi,offset brand_bits
 mov ecx,BRAND_H*W/4
 xor eax,eax
 rep stosd
 mov r12d,offset signature
.pen:
 movzx ebx,byte ptr [r12]
 inc r12
 test ebx,ebx
 jz .pen_done
.stroke:
 movzx r13d,byte ptr [r12]
 movzx r14d,byte ptr [r12+1]
 add r12,2
 movzx edx,byte ptr [r12]
 cmp edx,255
 jne .nib
 inc r12
 jmp .pen
.nib:
 movzx ecx,byte ptr [r12+1]
 sub edx,r13d
 sub ecx,r14d
 shl r13d,7
 shl r14d,7
 mov r15d,129
.dab:
 mov eax,r13d
 shr eax,7
 lea eax,[rax+rax*4]
 shr eax,2
 mov esi,eax
 shr eax,4
 mov edi,r14d
 shr edi,7
 sub edi,eax
 imul edi,edi,W
 lea edi,[brand_bits+94*W+249+rdi+rsi]
 sub edi,ebx
 mov ebp,ebx
 neg ebp
 imul eax,ebp,W
 add edi,eax
.dab_y:
 mov eax,ebx
 neg eax
.dab_x:
 mov r8d,eax
 imul r8d,eax
 mov r9d,ebp
 imul r9d,ebp
 add r8d,r9d
 mov r9d,ebx
 imul r9d,ebx
 inc r9d
 cmp r8d,r9d
 ja .nib_next
 mov byte ptr [rdi],1
.nib_next:
 inc edi
 inc eax
 cmp eax,ebx
 jle .dab_x
 lea edi,[rdi+W-1]
 sub edi,ebx
 sub edi,ebx
 inc ebp
 cmp ebp,ebx
 jle .dab_y
 add r13d,edx
 add r14d,ecx
 dec r15d
 jnz .dab
 jmp .stroke
.pen_done:
 call .distance
 mov esi,70*W
.script:
 cmp byte ptr [brand_bits+rsi],0
 je .scriptout
 mov eax,0xff3189
 cmp byte ptr [brand_bits+rsi-W-1],0
 jne .neon
 mov eax,0xfff9ff
 jmp .ink2
.neon:
 cmp byte ptr [brand_bits+rsi-W*3],0
 jne .ink2
 mov eax,0xffa3ca
 jmp .ink2
.scriptout:
 mov eax,0xa40861
 cmp byte ptr [brand_dist+rsi],1
 je .ink2
 mov eax,0x1b032b
 cmp byte ptr [brand_dist+rsi],3
 jbe .ink2
 cmp byte ptr [brand_dist+rsi-4*W+2],3
 ja .scriptstep
 mov eax,0x20052d
.ink2:
 mov [brand_img+rsi*4],eax
.scriptstep:
 inc esi
 cmp esi,(BRAND_H-1)*W
 jb .script
 restore
 ret

# Distance to the nearest opposite bit (4-connected, saturated).
.distance:
 mov edi,offset brand_dist
 mov eax,0x3f3f3f3f
 mov ecx,BRAND_H*W/4
 rep stosd
 mov esi,W
 mov edx,1
 mov ecx,W
 call .sweep
 mov esi,(BRAND_H-1)*W-1
 mov edx,-1
 mov ecx,-W
.sweep:
 movsxd rdx,edx
 movsxd rcx,ecx
.sweeping:
 mov al,[brand_bits+rsi]
 mov edi,esi
 sub edi,edx
 mov r8d,esi
 sub r8d,ecx
 cmp al,[brand_bits+rdi]
 jne .boundary
 cmp al,[brand_bits+r8]
 jne .boundary
 movzx eax,byte ptr [brand_dist+rdi]
 movzx r9d,byte ptr [brand_dist+r8]
 cmp eax,r9d
 cmova eax,r9d
 inc eax
 cmp al,[brand_dist+rsi]
 jae .advance
 jmp .store
.boundary:
 mov al,1
.store:
 mov [brand_dist+rsi],al
.advance:
 add esi,edx
 cmp esi,W
 jb .swept
 cmp esi,(BRAND_H-1)*W
 jb .sweeping
.swept:
 ret

# Draw at y=edi, clipped vertically, with a moving diagonal highlight.
brand:
 save
 mov r12d,edi
 mov eax,[tick]
 shr eax,2
 and eax,2047
 sub eax,500
 mov r13d,eax
 xor ecx,ecx
.shine:
 mov eax,ecx
 sub eax,r13d
 mov edx,eax
 neg edx
 cmovs edx,eax
 mov eax,44
 sub eax,edx
 ja .shineon
 xor eax,eax
.shineon:
 imul eax,eax
 shr eax,4
 imul eax,eax,0x10101
 mov [brand_sheen+rcx*4],eax
 inc ecx
 cmp ecx,W
 jb .shine
 xor ebp,ebp
 mov esi,offset brand_img
.blit_y:
 lea eax,[r12+rbp]
 cmp eax,H
 jae .blit_skip
 imul eax,eax,PITCH
 lea edi,[frame+rax]
 xor ecx,ecx
.blit_x:
 mov eax,[rsi+rcx*4]
 test eax,eax
 jz .blit_step
 lea edx,[rcx+rbp]
 cmp edx,W
 jae .blit_ink
 movd xmm0,eax
 movd xmm1,[brand_sheen+rdx*4]
 paddusb xmm0,xmm1
 movd eax,xmm0
.blit_ink:
 mov [rdi+rcx*4],eax
.blit_step:
 inc ecx
 cmp ecx,W
 jb .blit_x
.blit_skip:
 add esi,PITCH
 inc ebp
 cmp ebp,BRAND_H
 jb .blit_y
 mov ebx,offset glints
.glint:
 mov eax,[tick]
 add eax,[rbx+4]
 and eax,4095
 sub eax,2048
 mov edx,eax
 neg edx
 cmovs edx,eax
 neg edx
 add edx,480
 jle .nospark
 shr edx,4
 movzx edi,word ptr [rbx]
 movzx esi,word ptr [rbx+2]
 add esi,r12d
 mov ecx,0xb7ecff
 call spark
.nospark:
 add ebx,8
 cmp ebx,offset glints_end
 jb .glint
 restore
 ret
.section .rodata
glints:
 .short 107,16
 .long 2048
 .short 169,102
 .long 3100
 .short 311,30
 .long 420
 .short 503,102
 .long 1280
 .short 565,17
 .long 3400
 .short 346,92
 .long 2350
glints_end:
