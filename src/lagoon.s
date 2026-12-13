# In the break, the lower portion of the screen becomes a rippling
# reflection. The sky curtains are shaded in vertical strips.
.equ SEA_Y, 252
.section .rodata
night_stops:
 .long 0,0x03051b, 40,0x040626, 108,0x060835, 167,0x090637
 .long 220,0x180843, 241,0x40156d, 250,0x964f9a,251,0xd387ad,-1
.section .bss
night_pal: .skip 256*4
.section .text
init_lagoon:
 mov edi,offset night_pal
 mov esi,offset night_stops
 jmp ramp

lagoon:
 save
 mov edi,offset frame
 xor ebp,ebp
.nightsky:
 mov eax,[night_pal+rbp*4]
 mov ecx,W
 rep stosd
 inc ebp
 cmp ebp,SEA_Y
 jb .nightsky
 xor ebx,ebx
.curtains:
 mov edx,[age]
 shr edx,3
 lea eax,[rbx*4]
 add eax,edx
 sin14 eax
 imul eax,eax,38
 sar eax,14
 imul ecx,ebx,13
 sub ecx,edx
 cos14 ecx
 sar ecx,10
 add eax,ecx
 imul ecx,ebx,41
 add ecx,[age]
 cos14 ecx
 sar ecx,11
 add eax,ecx
 lea r12d,[rax+133]
 mov r13d,[age]
 shr r13d,4
 add r13d,ebx
 and r13d,511
 movzx r14d,byte ptr [noise+77*512+r13]
 movzx edx,byte ptr [noise+212*512+r13]
 add r14d,edx
 sub r14d,156
 jle .aurora_next
 movzx edx,byte ptr [lattice+415*512+r13]
 shr edx,2
 add r14d,edx
 mov eax,ebx
 sub eax,320
 imul eax,eax
 shr eax,10
 add eax,24
 imul r14d,eax
 shr r14d,7
 lea eax,[rbx*8]
 add eax,ecx
 add eax,[age]
 sin14 eax
 sar eax,8
 add eax,158
 mov r15d,eax
 xor ebp,ebp
 lea edi,[frame+rbx*4]
.aurora_y:
 mov eax,r12d
 sub eax,ebp
 test eax,eax
 jns .rise
 imul eax,eax,-17
.rise:
 mov edx,139
 sub edx,eax
 jle .aurora_step
 imul edx,edx
 imul edx,r14d
 shr edx,15
 mov ecx,edx
 imul ecx,r15d
 shr ecx,8
 mov eax,ecx
 shl eax,8
 or eax,edx
 sub edx,ecx
 shr edx,1
 shl edx,16
 or eax,edx
 movd xmm0,eax
 movd xmm1,[rdi]
 paddusb xmm0,xmm1
 movd [rdi],xmm0
.aurora_step:
 add edi,PITCH
 inc ebp
 cmp ebp,198
 jl .aurora_y
.aurora_next:
 inc ebx
 cmp ebx,W
 jb .curtains
 mov edi,SEA_Y-2
 mov esi,576
 xor edx,edx
 call stars
 # Thin luminous mist on the waterline.
 mov ebx,0
.mist:
 imul eax,ebx,19
 mov ecx,[age]
 shr ecx,3
 add eax,ecx
 sin14 eax
 sar eax,11
 lea edx,[rax+45]
 mov esi,SEA_Y
 mov edi,ebx
 mov ecx,0x0a2856
 call glow
 add ebx,28
 cmp ebx,W
 jb .mist
 restore
 ret

mirror:
 save
 mov edi,offset frame+SEA_Y*PITCH
 xor ebp,ebp
.water_row:
 imul eax,ebp,23
 mov ecx,[age]
 shr ecx,4
 sub eax,ecx
 and eax,511
 shl eax,9
 lea r12d,[noise+rax]
 imul eax,ebp,2
 mov r13d,SEA_Y-2
 sub r13d,eax
 movzx eax,byte ptr [r12+317]
 sub eax,126
 sar eax,3
 add r13d,eax
 mov ecx,SEA_Y-1
 cmp r13d,ecx
 cmovge r13d,ecx
 mov r14d,[age]
 shr r14d,3
 imul eax,ebp,173
 add r14d,eax
 sin14 r14d
 imul r14d,ebp
 sar r14d,17
 movzx eax,byte ptr [r12+24]
 shr eax,1
 add eax,108
 mov edx,ebp
 shr edx,1
 sub eax,edx
 mov r15d,eax
 xor ebx,ebx
.water_x:
 mov eax,ebx
 and eax,511
 movzx eax,byte ptr [r12+rax]
 sub eax,127
 mov edx,eax
 sar eax,4
 add eax,r13d
 mov ecx,SEA_Y-1
 cmp eax,ecx
 cmovg eax,ecx
 imul eax,eax,W
 imul edx,ebp
 sar edx,10
 add edx,r14d
 add edx,ebx
 add edx,W
 cmp edx,W
 jb .wrap
 sub edx,W
 cmp edx,W
 jb .wrap
 sub edx,W
.wrap:
 add eax,edx
 mov eax,[frame+rax*4]
 mov ecx,r15d
 test ecx,ecx
 jg .reflection_px
 xor ecx,ecx
.reflection_px:
 call scale_rgb
 add eax,0x040821
 stosd
 inc ebx
 cmp ebx,W
 jb .water_x
 inc ebp
 cmp ebp,H-SEA_Y
 jb .water_row
 restore
 ret
