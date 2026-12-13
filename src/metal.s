# A swept tube with a floating point depth buffer. The curve is changed
# continuously between (2,3) and (2,5) torus knots. Shading is deferred
# until all cross sections have been drawn, so intersections are seamless.
.section .bss
.balign 64
depth:     .skip PIXELS*4
metal_pal: .skip 256*4
env_map:   .skip 256*256*4
knot_x:    .skip 4
knot_y:    .skip 4
knot_size: .skip 4
tube_r2:   .skip 4
morph:     .skip 4
.section .rodata
.balign 16
x_lanes: .float -7168,-6912,-6656,-6400
dx4:     .float 1024,1024,1024,1024
dy1:     .float 256,256,256,256
n_len:   .float 1048576
n_scale: .float 127
metal_stops:
 .long 0,0x542639, 12,0xffbb33, 22,0xfffcca, 25,0xffffff
 .long 27,0xd8600c, 51,0x63210f, 62,0xbb5017, 81,0xffb025
 .long 93,0xffeb81, 103,0xfffff8, 108,0xffffeb, 110,0x691431
 .long 117,0x240d23, 125,0x4f1427, 126,0x8e3835, 129,0x28071c
 .long 143,0x6a1721, 150,0xbd3710, 157,0xfc7023, 174,0xffca4e
 .long 182,0xfff598, 189,0xffffff, 193,0x923348, 213,0x431936
 .long 222,0x70262d, 242,0xff8837, 255,0xffefff, -1

.section .text
init_metal:
 save
 mov edi,offset metal_pal
 mov esi,offset metal_stops
 call ramp
 xor ebp,ebp
.my:
 imul edi,ebp,PITCH
 add edi,offset frame
 xor ebx,ebx
.mx:
 lea eax,[rbx-128]
 imul eax,eax
 mov ecx,eax
 shr eax,9
 add eax,ebp
 and eax,255
 mov eax,[metal_pal+rax*4]
 lea edx,[rbp-128]
 imul edx,edx
 add ecx,edx
 cmp ecx,14884
 jb .m_highlight
 mov eax,0xffb055
 cmp ecx,15876
 jb .put_m
 mov eax,0xfff4ab
 jmp .put_m
.m_highlight:
 # Reflections of the two dark flags next to the light sources.
 lea ecx,[rbx+rbp]
 cmp ecx,106
 ja .right_flag
 mov ecx,178
 call scale_rgb
 jmp .put_m
.right_flag:
 mov ecx,ebx
 sub ecx,ebp
 cmp ecx,124
 jb .put_m
 cmp ecx,154
 ja .put_m
 mov ecx,151
 call scale_rgb
.put_m:
 stosd
 inc ebx
 cmp ebx,256
 jb .mx
 inc ebp
 cmp ebp,256
 jb .my
 mov edi,61
 mov esi,62
 mov edx,45
 mov ecx,0xf89642
 call glow
 mov edi,61
 mov esi,62
 mov edx,24
 mov ecx,0xffffff
 call glow
 mov edi,220
 mov esi,138
 mov edx,34
 mov ecx,0xff9659
 call glow
 mov edi,222
 mov esi,140
 mov edx,15
 mov ecx,0xffffff
 call glow
 mov esi,offset frame
 mov edi,offset env_map
 mov ebp,256
.mcopy:
 mov ecx,256
 rep movsd
 add esi,(W-256)*4
 dec ebp
 jnz .mcopy
 restore
 ret

knot:
 save
 mov eax,[age]
 mov ecx,TICKS
 sub ecx,eax
 cmp eax,ecx
 cmova eax,ecx
 shr eax,3
 mov edx,256
 cmp eax,edx
 cmova eax,edx
 cmp eax,10
 jb .knot_out
 mov [knot_size],eax
 mov edx,[pulse]
 shr edx,6
 add edx,21
 imul eax,edx
 imul eax,eax
 cvtsi2ss xmm0,eax
 movss [tube_r2],xmm0
 mov edi,offset depth
 mov eax,0xc7800000
 mov ecx,PIXELS
 rep stosd
 mov eax,[age]
 sub eax,16384
 mov ecx,eax
 neg ecx
 cmovs ecx,eax
 mov eax,256
 cmp ecx,4096
 jb .shape
 xor eax,eax
 cmp ecx,8192
 jae .shape
 shr ecx,1
 cos14 ecx
 sar ecx,7
 mov eax,128
 sub eax,ecx
.shape:
 mov [morph],eax
 mov edi,[age]
 imul edi,edi,3
 shr edi,3
 sin14 edi
 sar edi,4
 mov esi,[age]
 shr esi,1
 mov edx,[age]
 shr edx,2
 call set_rotation
 mov eax,[hub_x]
 sub eax,320
 imul eax,eax,96
 add eax,320*256
 mov [knot_x],eax
 mov eax,[hub_y]
 sub eax,180
 shl eax,6
 add eax,180*256
 mov [knot_y],eax
 xor ebx,ebx
.spin:
 # Combine two curves before applying the view transformation.
 lea esi,[rbx+rbx*2]
 lea edi,[rbx+rbx*4]
 and esi,4095
 and edi,4095
 mov eax,[cosines+rsi*4]
 mov edx,[sines+rsi*4]
 mov r8d,[cosines+rdi*4]
 mov r9d,[sines+rdi*4]
 sub r8d,eax
 sub r9d,edx
 imul r8d,[morph]
 imul r9d,[morph]
 sar r8d,8
 sar r9d,8
 add eax,r8d
 add edx,r9d
 imul eax,eax,35
 sar eax,6
 add eax,71*256
 imul edx,edx,42
 sar edx,6
 lea esi,[rbx+rbx]
 and esi,4095
 mov ecx,eax
 imul eax,[cosines+rsi*4]
 imul ecx,[sines+rsi*4]
 sar eax,14
 sar ecx,14
 call rotate
 imul eax,[knot_size]
 imul ecx,[knot_size]
 imul edx,[knot_size]
 sar eax,8
 sar ecx,8
 sar edx,8
 add eax,[knot_x]
 add ecx,[knot_y]
 call cross_section
 add ebx,4
 cmp ebx,4096
 jb .spin
 # Surface gradient over a four-pixel baseline -> unit normal -> texture.
 mov esi,offset depth+2*PITCH
 mov edi,offset frame+2*PITCH
 mov ebp,PIXELS-4*W
 movss xmm4,[n_len]
 movss xmm5,[n_scale]
.shade_metal:
 cmp dword ptr [rsi],0xc7800000
 je .next_metal
 movss xmm0,[rsi-8]
 subss xmm0,[rsi+8]
 movss xmm1,[rsi-2*PITCH]
 subss xmm1,[rsi+2*PITCH]
 movaps xmm2,xmm0
 movaps xmm3,xmm1
 mulss xmm2,xmm2
 mulss xmm3,xmm3
 addss xmm2,xmm3
 addss xmm2,xmm4
 rsqrtss xmm2,xmm2
 mulss xmm2,xmm5
 mulss xmm0,xmm2
 mulss xmm1,xmm2
 cvtss2si eax,xmm0
 cvtss2si edx,xmm1
 shl edx,8
 add eax,edx
 mov eax,[env_map+128*256*4+128*4+eax*4]
 mov [rdi],eax
.next_metal:
 add esi,4
 add edi,4
 dec ebp
 jnz .shade_metal
.knot_out:
 restore
 ret

# Q8 coordinates. For a point on the visible hemisphere,
# z = center.z + sqrt(radius^2 - dx^2 - dy^2).
# The widest possible model fits in the framebuffer including the apron.
cross_section:
 mov edi,ecx
 shr edi,8
 imul edi,edi,W
 mov esi,eax
 shr esi,8
 add edi,esi
 lea edi,[depth-28*PITCH-28*4+rdi*4]
 and eax,255
 and ecx,255
 cvtsi2ss xmm0,eax
 cvtsi2ss xmm1,ecx
 cvtsi2ss xmm2,edx
 shufps xmm0,xmm0,0
 shufps xmm1,xmm1,0
 shufps xmm2,xmm2,0
 movaps xmm3,[x_lanes]
 movaps xmm4,xmm3
 shufps xmm4,xmm4,0
 subps xmm3,xmm0
 subps xmm4,xmm1
 movss xmm5,[tube_r2]
 shufps xmm5,xmm5,0
 movaps xmm10,[dx4]
 movaps xmm11,[dy1]
 mov edx,56
.drow:
 movaps xmm0,xmm4
 mulps xmm0,xmm0
 movaps xmm1,xmm5
 subps xmm1,xmm0
 movaps xmm6,xmm3
 mov ecx,14
.dspan:
 movaps xmm7,xmm6
 mulps xmm7,xmm7
 movaps xmm8,xmm1
 subps xmm8,xmm7
 # Negative radicands are outside the hemisphere. Masked sqrt produces
 # NaN there. MAXPS selects its second operand (the old depth) for NaN.
 sqrtps xmm8,xmm8
 addps xmm8,xmm2
 movups xmm9,[rdi]
 maxps xmm8,xmm9
 movups [rdi],xmm8
 addps xmm6,xmm10
 add edi,16
 dec ecx
 jnz .dspan
 addps xmm4,xmm11
 add edi,PITCH-56*4
 dec edx
 jnz .drow
 ret
