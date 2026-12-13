# A bank of 4096-point solids, indexed identically so we can interpolate
# between any two poses. Model positions are in units of 1/64 of a pixel.
.equ DOTS,4096
.equ MODEL_BYTES,DOTS*16
.section .bss
.balign 64
models: .skip 4*MODEL_BYTES
poses:  .skip 2*MODEL_BYTES
dpal:   .skip 4*256*4
cells:  .skip 3*8*8*8
phase2: .skip 4
blend:  .skip 4
spread: .skip 4
.section .rodata
code64: .ascii "64K"
ribbon_stops:
 .long 0,0x33ff9b, 64,0x11e5ff, 127,0x5494ff, 128,0xe361ff
 .long 191,0xff248d, 255,0xffb864,-1
orb_stops:
 .long 0,0xafffff, 64,0x1497ff, 128,0x21ffce, 191,0x45baff
 .long 192,0xf17836, 216,0xffb55a, 255,0xf46dcd,-1
love_stops:
 .long 0,0xff58cb, 63,0xff2e91, 128,0xff3d35
 .long 191,0xff9f86, 255,0xff58cb,-1
word_stops:
 .long 0,0x58fff2, 60,0x489bff, 152,0xe58bff, 240,0xf84685, 255,0xf971a9,-1

.section .text
init_particles:
 save
 mov edi,offset dpal
 mov esi,offset ribbon_stops
 call ramp
 mov edi,offset dpal+1024
 mov esi,offset orb_stops
 call ramp
 mov edi,offset dpal+2048
 mov esi,offset love_stops
 call ramp
 mov edi,offset dpal+3072
 mov esi,offset word_stops
 call ramp
 # List all the lit cells of the three letters.
 xor ebp,ebp
 xor r14d,r14d
.cell_y:
 xor ebx,ebx
.cell_x:
 mov eax,ebx
 shr eax,3
 movzx eax,byte ptr [code64+rax]
 lea eax,[glyphs-32*8+rax*8]
 movzx eax,byte ptr [rax+rbp]
 mov ecx,ebx
 and ecx,7
 xor ecx,7
 bt eax,ecx
 jnc .dark_cell
 lea eax,[rbx-11]
 imul eax,eax,20*64
 mov [cells+r14*8],eax
 lea eax,[rbp-3]
 imul eax,eax,22*64
 mov [cells+r14*8+4],eax
 inc r14d
.dark_cell:
 inc ebx
 cmp ebx,24
 jb .cell_x
 inc ebp
 cmp ebp,7
 jb .cell_y

 mov edi,offset models
 xor ebx,ebx
.build_pos:
 mov r12d,ebx
 and r12d,255
 # Two helicoidal ribbons.
 lea eax,[r12-128]
 shl eax,7
 mov [rdi],eax
 imul eax,r12d,21
 mov edx,ebx
 shr edx,8
 mov ecx,edx
 and ecx,7
 imul ecx,ecx,93
 add eax,ecx
 and edx,8
 shl edx,8
 add eax,edx
 and eax,4095
 mov ecx,[sines+rax*4]
 mov edx,[cosines+rax*4]
 imul ecx,ecx,75
 imul edx,edx,75
 sar ecx,8
 sar edx,8
 mov [rdi+4],ecx
 mov [rdi+8],edx
 mov eax,ebx
 shr eax,4
 mov eax,[dpal+rax*4]
 mov [rdi+12],eax

 # A sphere with latitudes of constant area, and a flat orbital ring.
 cmp ebx,3072
 jae .orb_ring
 mov ecx,ebx
 shr ecx,6
 imul ecx,ecx,246
 sub ecx,5781
 mov edx,ecx
 imul edx,edx
 mov eax,(92*64)*(92*64)
 sub eax,edx
 cvtsi2ss xmm0,eax
 sqrtss xmm0,xmm0
 cvtss2si edx,xmm0
 imul eax,ebx,64
 jmp .orb
.orb_ring:
 mov ecx,ebx
 shr ecx,7
 and ecx,7
 imul edx,ecx,320
 add edx,117*64
 xor ecx,ecx
 imul eax,ebx,32
.orb:
 and eax,4095
 mov r8d,[sines+rax*4]
 imul r8d,edx
 imul edx,[cosines+rax*4]
 sar r8d,14
 sar edx,14
 mov [rdi+MODEL_BYTES],r8d
 mov [rdi+MODEL_BYTES+4],ecx
 mov [rdi+MODEL_BYTES+8],edx
 mov eax,ebx
 shr eax,4
 mov eax,[dpal+1024+rax*4]
 mov [rdi+MODEL_BYTES+12],eax

 # Heart, extruded with a rounded profile.
 mov esi,ebx
 and esi,127
 shl esi,5
 mov ecx,[sines+rsi*4]
 mov eax,ecx
 imul eax,ecx
 sar eax,14
 imul eax,ecx
 sar eax,15
 mov edx,[cosines+rsi*4]
 imul edx,edx,-13
 mov ecx,esi
 add ecx,esi
 cos14 ecx
 imul ecx,ecx,5
 add edx,ecx
 lea ecx,[rsi+rsi*2]
 cos14 ecx
 lea edx,[rdx+rcx*2]
 lea ecx,[rsi*4]
 cos14 ecx
 add edx,ecx
 imul edx,edx,25
 sar edx,10
 sub edx,800
 mov ecx,ebx
 shr ecx,7
 shl ecx,6
 sub ecx,992
 and ecx,4095
 mov r8d,[cosines+rcx*4]
 mov ecx,[sines+rcx*4]
 sar ecx,3
 imul eax,r8d
 imul edx,r8d
 sar eax,14
 sar edx,14
 mov [rdi+MODEL_BYTES*2],eax
 mov [rdi+MODEL_BYTES*2+4],edx
 mov [rdi+MODEL_BYTES*2+8],ecx
 mov eax,ebx
 and eax,127
 mov eax,[dpal+2048+rax*8]
 mov [rdi+MODEL_BYTES*2+12],eax

 # Each lit cell becomes a little cloud of points.
 mov eax,ebx
 xor edx,edx
 div r14d
 movzx eax,word ptr [lattice+rbx*4]
 and eax,1023
 sub eax,512
 add eax,[cells+rdx*8]
 mov [rdi+MODEL_BYTES*3],eax
 movzx ecx,word ptr [lattice+rbx*4+2]
 and ecx,1023
 sub ecx,512
 add ecx,[cells+rdx*8+4]
 mov [rdi+MODEL_BYTES*3+4],ecx
 movzx edx,byte ptr [lattice+61000+rbx]
 sub edx,128
 shl edx,3
 mov [rdi+MODEL_BYTES*3+8],edx
 sar ecx,6
 add ecx,127
 mov eax,[dpal+3072+rcx*4]
 mov [rdi+MODEL_BYTES*3+12],eax

 add edi,16
 inc ebx
 cmp ebx,DOTS
 jb .build_pos
 restore
 ret


# edi model number, esi destination. Each pose has a different motion
# so the solids continue spinning as they dissolve into one another.
pose:
 save
 mov r12d,edi
 mov r13d,esi
 mov r14d,460
 mov ebp,[age]
 mov edi,ebp
 mov esi,ebp
 shr esi,1
 mov edx,esi
 sin14 edx
 test r12d,r12d
 jnz .not_ribbon
 xor edi,edi
 sar edx,9
 jmp .angles_set
.not_ribbon:
 cmp r12d,1
 jne .not_orb
 sin14 esi
 sar esi,7
 add esi,194
 sar edx,8
 sub edx,218
 jmp .angles_set
.not_orb:
 sin14 edi
 sar edi,6
 sar edx,9
 cos14 esi
 sar esi,8
 cmp r12d,2
 jne .word_motion
 mov eax,[pulse]
 shr eax,3
 add r14d,eax
 jmp .angles_set
.word_motion:
 sar edi,2
 sar edx,2
.angles_set:
 call set_rotation
 imul esi,r12d,MODEL_BYTES
 add esi,offset models
 mov ebx,DOTS
.pose_pt:
 mov eax,[rsi]
 mov ecx,[rsi+4]
 mov edx,[rsi+8]
 call rotate
 lea edi,[rdx+460*64]
 mov r15d,edx
 sar r15d,6
 imul eax,r14d
 cdq
 idiv edi
 mov [r13],eax
 mov eax,ecx
 imul eax,r14d
 cdq
 idiv edi
 cmp r12d,3
 jne .not_word
 imul ecx,[r13],10
 add ecx,ebp
 sin14 ecx
 sar ecx,11
 add eax,ecx
.not_word:
 mov [r13+4],eax
 mov ecx,158
 cmp r12d,3
 jne .light_dot
 add ecx,54
.light_dot:
 sub ecx,r15d
 mov edx,252
 cmp ecx,edx
 cmovg ecx,edx
 mov edx,42
 cmp ecx,edx
 cmovl ecx,edx
 mov eax,[rsi+12]
 call scale_rgb
 mov [r13+8],eax
 add esi,16
 add r13d,16
 dec ebx
 jnz .pose_pt
 restore
 ret

constellations:
 save
 call lagoon
 mov eax,[age]
 mov ecx,eax
 shr ecx,13
 mov [phase2],ecx
 and eax,8191
 sub eax,5120
 jg .tweening
 mov dword ptr [blend],0
 mov dword ptr [spread],0
 jmp .posenow
.tweening:
 shl eax,1
 xor edx,edx
 mov ecx,3
 div ecx
 mov edx,[sines+rax*4]
 sar edx,7
 mov [spread],edx
 mov edx,[cosines+rax*4]
 sar edx,7
 mov ecx,128
 sub ecx,edx
 mov [blend],ecx
.posenow:
 mov edi,[phase2]
 mov esi,offset poses
 call pose
 mov edi,[phase2]
 inc edi
 and edi,3
 mov esi,offset poses+MODEL_BYTES
 call pose
 movd xmm6,[blend]
 pshuflw xmm6,xmm6,0
 pxor xmm7,xmm7
 mov r12d,offset poses
 mov r13d,[blend]
 mov r14d,[spread]
 xor ebx,ebx
.constellation:
 mov edi,[r12]
 mov esi,[r12+4]
 mov eax,[r12+MODEL_BYTES]
 mov ecx,[r12+MODEL_BYTES+4]
 sub eax,edi
 sub ecx,esi
 imul eax,r13d
 imul ecx,r13d
 movsx edx,byte ptr [lattice+30000+rbx*2]
 imul edx,r14d
 add eax,edx
 movsx edx,byte ptr [lattice+30001+rbx*2]
 imul edx,r14d
 add ecx,edx
 sar eax,8
 sar ecx,8
 add edi,eax
 add esi,ecx
 mov eax,[age]
 cmp eax,2048
 jae .formed
 imul edi,eax
 imul esi,eax
 sar edi,11
 sar esi,11
.formed:
 add edi,320
 add esi,125
 lea eax,[rdi-6]
 cmp eax,W-12
 jae .dotnext
 lea eax,[rsi-5]
 cmp eax,SEA_Y-10
 jae .dotnext
 movd xmm0,[r12+8]
 movd xmm1,[r12+MODEL_BYTES+8]
 punpcklbw xmm0,xmm7
 punpcklbw xmm1,xmm7
 psubw xmm1,xmm0
 pmullw xmm1,xmm6
 psllw xmm0,8
 paddw xmm0,xmm1
 psrlw xmm0,8
 packuswb xmm0,xmm7
 movd ecx,xmm0
 imul eax,esi,PITCH
 lea edx,[frame+rax+rdi*4]
 # Hot core with a fainter cross and a soft halo.
 movd xmm1,[rdx]
 paddusb xmm1,xmm0
 movd [rdx],xmm1
 mov eax,ecx
 and eax,0xfcfcfc
 shr eax,2
 movd xmm2,eax
 .irp dx,-4,4,-PITCH,PITCH
 movd xmm1,[rdx+\dx]
 paddusb xmm1,xmm2
 movd [rdx+\dx],xmm1
 .endr
 test ebx,7
 jnz .dotnext
 mov ecx,eax
 mov edx,6
 call glow
.dotnext:
 add r12d,16
 inc ebx
 cmp ebx,DOTS
 jb .constellation
 mov edx,690
 sub edx,[age]
 jle .reflected
 shr edx,3
 mov edi,320
 mov esi,125
 mov ecx,0x8feaff
 call spark
.reflected:
 call mirror
 restore
 ret
