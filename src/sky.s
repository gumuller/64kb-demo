# A periodic, seven-octave height field. Also the raw material for the
# gas clouds, mountain relief and surface maps. Each lattice wraps at 512.
.section .bss
.balign 64
noise:     .skip 512*512
lattice:   .skip 512*512
smooth:    .skip 512*4
sky:       .skip W*240*4
sky_pal:   .skip 256*4
sun_pal:   .skip 256*4
stars_xy:  .skip 768*8
horizon:   .skip 4
sky_shift: .skip 4
.section .rodata
sky_stops:
 .long 0,0x030321, 22,0x0b0635, 65,0x280b63, 107,0x650f92
 .long 138,0xb91194, 170,0xfa367e, 191,0xff8167, 205,0xffbf73
 .long 220,0xe83982, 239,0x490d66, -1
sun_stops:
 .long 0,0xffffde, 14,0xfff69d, 43,0xffbe49, 80,0xff703c
 .long 118,0xf8325d, 170,0xff2294, 204,0xdd168b, -1
# prime offsets keep the octaves independent
weights: .byte 76,56,40,32,24,16,10
starcols: .long 0x879ade,0x6a499b,0xe995cb,0x75bfff,0xccfaff,0x9e99fa,0xb36fdb,0xf8d9d4

.section .text
init_sky:
 save
 mov eax,0x191164
 xor ecx,ecx
.rnd:
 imul eax,eax,1664525
 add eax,1013904223
 mov edx,eax
 shr edx,24
 mov [lattice+rcx],dl
 inc ecx
 cmp ecx,512*512
 jb .rnd
 mov esi,offset lattice
 mov edi,offset stars_xy
 mov ecx,768*2
 rep movsd

 mov r12d,128
 xor r13d,r13d
.octave:
 mov eax,2048
 xor edx,edx
 div r12d
 xor ecx,ecx
.fades:
 mov edx,ecx
 imul edx,eax
 mov edx,[cosines+rdx*4]
 mov esi,16384
 sub esi,edx
 sar esi,7
 mov [smooth+rcx*4],esi
 inc ecx
 cmp ecx,r12d
 jb .fades
 xor r14d,r14d
 mov ebp,r12d
 neg ebp
.noise_y:
 mov esi,r14d
 and esi,ebp
 imul eax,r13d,67
 add esi,eax
 imul eax,r14d,512
 lea rdi,[noise+rax]
 lea edx,[rsi+r12]
 and esi,511
 and edx,511
 shl esi,9
 shl edx,9
 mov r15d,r12d
 dec r15d
 and r15d,r14d
 mov r15d,[smooth+r15*4]
 xor ebx,ebx
.noise_x:
 lea eax,[rbx+r12]
 and eax,511
 movzx ecx,byte ptr [lattice+rsi+rbx]
 movzx r8d,byte ptr [lattice+rsi+rax]
 movzx r9d,byte ptr [lattice+rdx+rbx]
 movzx r10d,byte ptr [lattice+rdx+rax]
 sub r9d,ecx
 sub r10d,r8d
 imul r9d,r15d
 imul r10d,r15d
 shl ecx,8
 shl r8d,8
 add ecx,r9d
 add r8d,r10d
 sub r8d,ecx
 shl ecx,8
 movzx r9d,byte ptr [weights+r13]
 xor r10d,r10d
.noise_cell:
 mov eax,[smooth+r10*4]
 imul eax,r8d
 add eax,ecx
 shr eax,8
 imul eax,r9d
 add eax,32768
 shr eax,16
 add [rdi],al
 inc rdi
 inc r10d
 cmp r10d,r12d
 jb .noise_cell
 add ebx,r12d
 cmp ebx,512
 jb .noise_x
 inc r14d
 cmp r14d,512
 jb .noise_y
 inc r13d
 shr r12d,1
 cmp r12d,2
 jae .octave

 mov edi,offset sky_pal
 mov esi,offset sky_stops
 call ramp
 mov edi,offset sun_pal
 mov esi,offset sun_stops
 call ramp
 mov edi,offset sky
 xor ebp,ebp
.sky_y:
 movd xmm6,[sky_pal+rbp*4]
 mov ebx,-320
.sky_x:
 # Violet scarps of cloud. Horizontal striations near the horizon.
 lea eax,[rbx+320]
 and eax,511
 imul edx,ebp,3
 and edx,511
 shl edx,9
 movzx esi,byte ptr [noise+rax+rdx]
 sub esi,117
 jg .clouds
 xor esi,esi
.clouds:
 imul esi,esi
 shr esi,7
 imul esi,esi,0x10002
 movd xmm0,esi
 paddusb xmm0,xmm6
 movd [rdi],xmm0
 add edi,4
 inc ebx
 cmp ebx,320
 jl .sky_x
 inc ebp
 cmp ebp,240
 jb .sky_y
 # Paint a radial sunset into a scratch screen, then cache it.
 mov esi,offset sky
 mov edi,offset frame
 mov ecx,W*240
 rep movsd
 mov edi,320
 mov esi,125
 mov edx,231
 mov ecx,0x8c1a05
 call glow
 mov edi,320
 mov esi,118
 mov edx,140
 mov ecx,0xdf3604
 call glow
 xor ebp,ebp
.sun_y:
 cmp ebp,52
 jb .sun_row
 mov eax,ebp
 sub eax,52
 xor edx,edx
 mov ecx,13
 div ecx
 shr eax,1
 inc eax
 cmp edx,eax
 jb .sun_step
.sun_row:
 lea eax,[rbp-101]
 imul eax,eax
 mov edx,101*101
 sub edx,eax
 cvtsi2ss xmm0,edx
 sqrtss xmm0,xmm0
 cvtss2si ecx,xmm0
 imul eax,ebp,W
 sub eax,ecx
 lea edi,[frame+20*PITCH+320*4+rax*4]
 add ecx,ecx
 mov eax,[sun_pal+rbp*4]
 rep stosd
.sun_step:
 inc ebp
 cmp ebp,203
 jb .sun_y
 mov esi,offset frame
 mov edi,offset sky
 mov ecx,W*240
 rep movsd
 restore
 ret

# Sky offset follows camera pitch. horizon = 150..210.
sunset:
 save
 mov ecx,210
 sub ecx,[horizon]
 imul esi,ecx,PITCH
 add esi,offset sky
 mov edi,offset frame
 mov ecx,[horizon]
 add ecx,30
 imul ecx,ecx,W
 rep movsd
 mov edi,[horizon]
 sub edi,32
 mov esi,440
 mov edx,1
 call stars
 call meteor
 # Several distant jagged ridge silhouettes in atmospheric perspective.
 xor r12d,r12d
.ridge:
 imul ebp,r12d,0x9200
 mov r13d,[horizon]
 sub r13d,22
 imul eax,r12d,10
 add r13d,eax
 mov ebx,[sky_shift]
 inc r12d
 imul ebx,r12d
 sar ebx,5
 xor r14d,r14d
.ridgex:
 lea eax,[r14+rbx]
 and eax,511
 movzx eax,byte ptr [noise+rax+rbp]
 sub eax,107
 imul eax,eax,3
 sar eax,2
 mov ecx,r14d
 sub ecx,320
 mov edx,ecx
 neg edx
 cmovs edx,ecx
 sub edx,148
 sar edx,2
 add eax,edx
 mov ecx,r13d
 sub ecx,eax
 xor eax,eax
 cmp ecx,eax
 cmovl ecx,eax
 mov edx,[horizon]
 add edx,29
 cmp ecx,edx
 jge .ridgenext
 imul edi,ecx,PITCH
 lea edi,[frame+rdi+r14*4]
 sub edx,ecx
 mov eax,[ridgecol+r12*4-4]
.ridgecol:
 mov [rdi],eax
 add edi,PITCH
 dec edx
 jnz .ridgecol
.ridgenext:
 inc r14d
 cmp r14d,W
 jb .ridgex
 cmp r12d,3
 jb .ridge
 restore
 ret
.section .rodata
ridgecol: .long 0xbd2277,0x731073,0x360955
.section .text

# Scrolling parallax starfield edi = height, esi = count, edx = mask sun.
stars:
 save
 mov ebp,edi
 mov r12d,esi
 mov r13d,edx
 # Whole screen traversals on each layer over the complete music loop.
 imul eax,[tick],5
 xor edx,edx
 mov ecx,3
 div ecx
 mov r10d,eax
 xor ebx,ebx
.star:
 mov r14d,[stars_xy+rbx*8]
 mov r15d,[stars_xy+rbx*8+4]
 movzx eax,r14w
 imul eax,eax,W
 shr eax,16
 mov ecx,ebx
 and ecx,3
 add ecx,6
 mov edx,r10d
 sar edx,cl
 sub eax,edx
 add eax,6400
 xor edx,edx
 mov ecx,W
 div ecx
 mov edi,edx
 movzx esi,r15w
 imul esi,ebp
 shr esi,16
 test r13d,r13d
 jz .shine_star
 lea eax,[rdi-320]
 imul eax,eax
 lea edx,[rsi+89]
 sub edx,[horizon]
 imul edx,edx
 add eax,edx
 cmp eax,10404
 jb .starnext
.shine_star:
 shr r14d,16
 mov eax,r14d
 and eax,7
 mov eax,[starcols+rax*4]
 mov ecx,[tick]
 add ecx,r14d
 sin14 ecx
 sar ecx,8
 add ecx,184
 cmp ebx,40
 jb .starbright
 shr ecx,1
.starbright:
 call scale_rgb
 imul edx,esi,W
 add edx,edi
 movd xmm0,[frame+rdx*4]
 movd xmm1,eax
 paddusb xmm0,xmm1
 movd [frame+rdx*4],xmm0
 cmp ebx,18
 jae .starnext
 mov edx,ecx
 shr edx,5
 mov ecx,eax
 push r10
 call spark
 pop r10
.starnext:
 inc ebx
 cmp ebx,r12d
 jb .star
 restore
 ret


# A short meteor with a cool head and a tapered tail. The fall alternates
# between left and right. Gates and terrain occlude it later in the pass.
meteor:
 mov eax,[age]
 and eax,8191
 sub eax,2760
 cmp eax,2112
 ja .meteor_out
 save
 mov r13d,eax
 shr r13d,4
 sub r13d,26
 lea r12d,[rax+rax*2]
 shr r12d,3
 sub r12d,65
 mov r14d,-6
 test dword ptr [age],8192
 jnz .streak
 neg r12d
 add r12d,W
 neg r14d
 add r13d,22
.streak:
 mov edi,r12d
 mov esi,r13d
 mov edx,14
 mov ecx,0x83deff
 call spark
 mov ebx,15
.streak_fade:
 mov edi,r12d
 mov esi,r13d
 add r12d,r14d
 dec r13d
 mov edx,r12d
 mov ecx,r13d
 imul r8d,ebx,0x050c10
 call line
 dec ebx
 jnz .streak_fade
 restore
.meteor_out:
 ret
