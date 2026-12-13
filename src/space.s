# Sky atlas, spherical mapping, and orbital fly-by.
# Work in body coordinates with planet radius 256. The equator is
# inclined by asin(1/3). A point on a ring obeys z = sqrt(8) * y.
.equ SKY_W, 864
.equ SKY_H, 432
.section .bss
.balign 64
cosmos:   .skip SKY_W*SKY_H*4
deep_pal: .skip 256*4
cold_pal: .skip 256*4
sea_pal:  .skip 256*4
rock_pal: .skip 256*4
ring_pal: .skip 640*4
globe:    .skip 512*512*4
halo:     .skip 512*512*4
terrain_map: .skip 512*512*4
moon_map: .skip 512*512*4
rad:    .skip 4
du:     .skip 4
dv:     .skip 4
u0:     .skip 4
v0:     .skip 4
body_map: .skip 4
spin_u: .skip 4
sun_x:  .skip 4
.section .rodata
deep_stops:
 .long 0,0x010212, 39,0x04031c, 62,0x0d0b38, 84,0x251356
 .long 102,0x512173, 125,0x9f467e, 151,0xe6877b
 .long 178,0xffd3be, 205,0xfff6f7, 255,0xffffff,-1
cold_stops:
 .long 0,0x010212, 39,0x03051d, 62,0x06123f, 84,0x112677
 .long 102,0x244888, 125,0x3965bd, 151,0x579ddd
 .long 178,0xb0f2ef, 205,0xf2f9ff, 255,0xffffff,-1
sea_stops:
 .long 0,0x01113d, 70,0x032967, 99,0x024099, 122,0x0076b0
 .long 135,0x0996b2, 141,0x55d1c3, 144,0x81d0bd, 145,0x296665
 .long 157,0x388569, 163,0x629666, 174,0xb4a472, 196,0xb89176
 .long 207,0xcfbeb0, 237,0xf5f2d8, 255,0xffffff,-1
rock_stops:
 .long 0,0x0a0719, 64,0x3b2443, 117,0x935862, 141,0xc17a6a
 .long 198,0xffb875, 235,0xffdaa1, 255,0xfff2ce,-1
ring_stops:
 .long 0,0x03051c, 304,0x141832, 326,0x643c71, 336,0xc05e84
 .long 343,0x271739, 345,0x201534, 349,0xffb58f, 372,0xc08084
 .long 389,0xffdabe, 391,0x725172, 403,0xf1a281, 410,0xffc099
 .long 438,0xffebbe, 441,0x935b69, 450,0xffe6c1, 455,0x432644
 .long 460,0x271236, 467,0xf89c82, 488,0xa1597b, 502,0xca8091
 .long 504,0xf55481, 508,0x573170, 544,0x373469, 551,0xe094ac
 .long 555,0x573476, 576,0x13092e, 584,0x271940, 600,0x0a122e,-1

.section .text
init_space:
 save
 mov edi,offset deep_pal
 mov esi,offset deep_stops
 call ramp
 mov edi,offset cold_pal
 mov esi,offset cold_stops
 call ramp
 mov edi,offset sea_pal
 mov esi,offset sea_stops
 call ramp
 mov edi,offset rock_pal
 mov esi,offset rock_stops
 call ramp
 mov edi,offset ring_pal
 mov esi,offset ring_stops
 call ramp
 xor ebx,ebx
.dust_bands:
 movzx ecx,byte ptr [lattice+3000+rbx]
 shr ecx,2
 add ecx,193
 mov eax,[ring_pal+rbx*4]
 call scale_rgb
 mov [ring_pal+rbx*4],eax
 inc ebx
 cmp ebx,600
 jb .dust_bands
 mov edi,offset cosmos
 xor ebp,ebp
.galaxy_y:
 xor ebx,ebx
.galaxy_x:
 lea eax,[rbx+rbp]
 and eax,511
 imul edx,ebp,512
 movzx esi,byte ptr [noise+rax+rdx]
 lea eax,[rbx+rsi]
 and eax,511
 lea ecx,[rbp+rbp]
 sub ecx,ebx
 and ecx,511
 shl ecx,9
 movzx edx,byte ptr [noise+rax+rcx]
 add esi,edx
 sub esi,137
 imul esi,esi,3
 sar esi,2
 mov eax,ebx
 sar eax,1
 sub eax,ebp
 lea ecx,[rbx*8]
 sin14 ecx
 sar ecx,9
 sub eax,ecx
 mov edx,eax
 neg edx
 cmovs edx,eax
 imul edx,edx,3
 shr edx,2
 sub esi,edx
 jg .nebula
 xor esi,esi
.nebula:
 mov ecx,255
 cmp esi,ecx
 cmovg esi,ecx
 # Blend a cool and a warm emission band, keeping dim regions dark.
 lea edx,[rbx+rbp]
 imul edx,edx,6
 add edx,360
 sin14 edx
 sar edx,7
 add edx,128
 movd xmm0,[deep_pal+rsi*4]
 movd xmm1,[cold_pal+rsi*4]
 movd xmm2,edx
 pshuflw xmm2,xmm2,0
 pxor xmm3,xmm3
 punpcklbw xmm0,xmm3
 punpcklbw xmm1,xmm3
 psubw xmm1,xmm0
 pmullw xmm1,xmm2
 psllw xmm0,8
 paddw xmm0,xmm1
 psrlw xmm0,8
 packuswb xmm0,xmm3
 movd eax,xmm0
 stosd
 inc ebx
 cmp ebx,SKY_W
 jb .galaxy_x
 inc ebp
 cmp ebp,SKY_H
 jb .galaxy_y

 # Planet texture. Warp the cloud coordinates using a second octave.
 # The moon uses the same underlying height field with a steep bump term.
 xor ebp,ebp
.map_y:
 xor ebx,ebx
.map_x:
 imul r12d,ebp,512
 add r12d,ebx
 movzx r13d,byte ptr [noise+r12]
 lea eax,[rbx+rbp*2]
 and eax,511
 mov edx,ebp
 sub edx,ebx
 and edx,511
 shl edx,9
 movzx ecx,byte ptr [noise+rax+rdx]
 sub ecx,126
 sar ecx,2
 add ecx,r13d
 mov edx,ebp
 sub edx,256
 mov eax,edx
 neg eax
 cmovs eax,edx
 sub eax,236
 jle .temperate
 lea ecx,[rcx+rax*4]
.temperate:
 mov eax,255
 cmp ecx,eax
 cmovg ecx,eax
 xor eax,eax
 cmp ecx,eax
 cmovl ecx,eax
 movd xmm3,[sea_pal+rcx*4]
 mov r14d,ecx
 mov eax,r13d
 sub eax,126
 sar eax,2
 lea ecx,[rbx+rax+165]
 and ecx,511
 lea edx,[rbp*4]
 lea edx,[rdx+rax*2]
 and edx,511
 shl edx,9
 movzx ecx,byte ptr [noise+rcx+rdx]
 sub ecx,139
 jle .no_cloud
 imul ecx,ecx,3
 mov eax,163
 cmp ecx,eax
 cmovg ecx,eax
 imul ecx,ecx,0x010101
 movd xmm1,ecx
 paddusb xmm3,xmm1
.no_cloud:
 movd [terrain_map+r12*4],xmm3
 # Small settlements cluster near coastlines in breaks in the clouds.
 # The unused high byte carries light intensity, independent of albedo.
 cmp ecx,0
 jg .uncivil
 sub r14d,143
 cmp r14d,16
 ja .uncivil
 lea eax,[r12+30000]
 and eax,512*512-1
 movzx eax,byte ptr [lattice+rax]
 cmp eax,204
 jb .uncivil
 sub eax,133
 mov [terrain_map+r12*4+3],al
.uncivil:
 lea eax,[rbx+2]
 and eax,511
 mov edx,ebp
 shl edx,9
 movzx ecx,byte ptr [noise+rax+rdx]
 sub ecx,r13d
 lea ecx,[r13+rcx*4]
 movzx eax,byte ptr [lattice+r12]
 shr eax,3
 add ecx,eax
 xor eax,eax
 cmp ecx,eax
 cmovl ecx,eax
 mov eax,255
 cmp ecx,eax
 cmovg ecx,eax
 mov eax,[rock_pal+rcx*4]
 mov [moon_map+r12*4],eax
 inc ebx
 cmp ebx,512
 jb .map_x
 inc ebp
 cmp ebp,512
 jb .map_y

 # Orthographic sphere -> tilted latitude and longitude, diffuse light,
 # and a grazing-angle atmospheric rim. All are independent of rotation.
 sub rsp,8
 xor edi,edi
 mov ebp,-256
.sphere_y:
 mov ebx,-256
.sphere_x:
 mov eax,ebx
 imul eax,eax
 mov ecx,ebp
 imul ecx,ecx
 add eax,ecx
 mov edx,65536
 sub edx,eax
 jl .sphere_next
 cvtsi2ss xmm1,edx
 sqrtss xmm1,xmm1
 cvtss2si r12d,xmm1
 imul eax,r12d,241
 imul edx,ebp,85
 add eax,edx
 mov [rsp],ebx
 shl dword ptr [rsp],8
 mov [rsp+4],eax
 fild dword ptr [rsp]
 fild dword ptr [rsp+4]
 fpatan
 fmul qword ptr [to_radial]
 fistp dword ptr [rsp]
 mov eax,[rsp]
 sar eax,2
 and eax,511
 imul edx,ebp,241
 imul ecx,r12d,85
 sub edx,ecx
 sar edx,8
 mov r14d,edx
 add edx,256
 and edx,511
 shl edx,9
 or eax,edx
 mov [globe+rdi*4],eax
 imul esi,ebx,-197
 imul edx,ebp,-137
 add esi,edx
 imul edx,r12d,86
 add esi,edx
 sar esi,8
 mov r15d,esi
 imul ecx,esi,5
 sar ecx,2
 add ecx,46
 mov eax,19
 cmp ecx,eax
 cmovl ecx,eax
 mov eax,255
 cmp ecx,eax
 cmovg ecx,eax
 # Ray from the southern hemisphere to the light, intersecting the
 # equatorial plane. Dimming the surface gives the rings a cast shadow.
 test r14d,r14d
 jle .lit
 imul eax,r14d,320
 imul edx,eax,197
 sar edx,16
 mov esi,ebx
 sub esi,edx
 imul esi,esi
 imul edx,eax,137
 sar edx,16
 mov eax,ebp
 sub eax,edx
 imul eax,eax
 imul eax,eax,9
 add eax,esi
 cmp eax,340*340
 jb .lit
 cmp eax,510*510
 ja .lit
 imul ecx,ecx,5
 shr ecx,3
.lit:
 shl ecx,24
 or [globe+rdi*4],ecx
 mov eax,256
 sub eax,r12d
 imul eax,eax
 shr eax,8
 mov ecx,eax
 imul ecx,eax
 shr ecx,8
 add r15d,100
 cmp r15d,256
 jle .limb_shade
 mov r15d,256
.limb_shade:
 cmp r15d,56
 jge .limb
 mov r15d,56
.limb:
 imul ecx,r15d
 shr ecx,8
 mov eax,0x65eaff
 call scale_rgb
 add eax,0x010318
 mov [halo+rdi*4],eax
.sphere_next:
 inc edi
 inc ebx
 cmp ebx,256
 jl .sphere_x
 inc ebp
 cmp ebp,256
 jl .sphere_y
 add rsp,8
 restore
 ret


# edi/esi center, edx radius in screen pixels, ecx axial roll, r8d map
planet:
 save
 mov [body_map],r8d
 # Radius in 24.8 for sub-pixel changes in focal length.
 mov [rad],edx
 and ecx,4095
 mov eax,[cosines+rcx*4]
 shl eax,12
 cdq
 idiv dword ptr [rad]
 mov [du],eax
 mov eax,[sines+rcx*4]
 shl eax,12
 cdq
 idiv dword ptr [rad]
 mov [dv],eax
 imul eax,esi
 mov edx,[du]
 imul edx,edi
 add eax,edx
 neg eax
 mov [u0],eax
 mov eax,[dv]
 imul eax,edi
 mov edx,[du]
 imul edx,esi
 sub eax,edx
 mov [v0],eax
 mov edi,offset frame
 xor ebp,ebp
.orbit_y:
 mov r12d,[u0]
 mov r13d,[v0]
 xor ebx,ebx
.orbit_x:
 mov r8d,r12d
 mov r9d,r13d
 sar r8d,10
 sar r9d,10
 lea eax,[r8+600]
 cmp eax,1200
 jae .orbit_next
 lea eax,[r9+256]
 cmp eax,512
 jae .orbit_next
 mov r10d,r8d
 imul r10d,r8d
 mov eax,r9d
 imul eax,r9d
 add r10d,eax
 cmp dword ptr [body_map],offset moon_map
 je .body
 cmp r10d,65536
 jae .ring
 test r9d,r9d
 js .body
.ring:
 lea r11d,[r10+rax*8]
 cmp r11d,306*306
 jb .body
 cmp r11d,580*580
 ja .body
 cvtsi2ss xmm0,r11d
 sqrtss xmm0,xmm0
 cvtss2si edx,xmm0
 mov eax,[ring_pal+rdx*4]
 # Where a ray toward the sun intersects the globe, its rings go dim.
 imul ecx,r8d,197
 imul edx,r9d,106
 sub ecx,edx
 jle .ring_px
 sar ecx,8
 imul ecx,ecx
 sub r11d,ecx
 cmp r11d,65536
 ja .ring_px
 mov ecx,52
 call scale_rgb
.ring_px:
 mov [rdi],eax
 jmp .orbit_next
.body:
 cmp r10d,65536
 jae .orbit_next
 lea eax,[r8+256]
 cmp eax,512
 jae .orbit_next
 lea edx,[r9+256]
 shl edx,9
 add eax,edx
 mov r10d,eax
 mov ecx,[globe+rax*4]
 mov eax,ecx
 shr ecx,24
 mov edx,eax
 and edx,511<<9
 add eax,[spin_u]
 and eax,511
 or eax,edx
 mov esi,[body_map]
 mov eax,[rsi+rax*4]
 mov r11d,eax
 call scale_rgb
 movd xmm0,eax
 shr r11d,24
 jz .no_cities
 cmp ecx,78
 jae .no_cities
 neg ecx
 add ecx,78
 imul ecx,r11d
 shr ecx,5
 mov eax,0xffb54a
 call scale_rgb
 movd xmm1,eax
 paddusb xmm0,xmm1
.no_cities:
 movd xmm1,[halo+r10*4]
 cmp dword ptr [body_map],offset moon_map
 je .warm_limb
 paddusb xmm0,xmm1
 jmp .body_ink
.warm_limb:
 mov eax,0x0d0515
 movd xmm1,eax
 paddusb xmm0,xmm1
.body_ink:
 movd [rdi],xmm0
.orbit_next:
 add r12d,[du]
 sub r13d,[dv]
 add edi,4
 inc ebx
 cmp ebx,W
 jb .orbit_x
 mov eax,[dv]
 add [u0],eax
 mov eax,[du]
 add [v0],eax
 inc ebp
 cmp ebp,H
 jb .orbit_y
 restore
 ret

space:
 save
 mov ebx,[age]
 mov eax,ebx
 sar eax,3
 sin14 eax
 sar eax,9
 add eax,36
 imul esi,eax,SKY_W
 mov eax,ebx
 sar eax,8
 add esi,eax
 add esi,16
 lea esi,[cosmos+rsi*4]
 mov edi,offset frame
 mov ebp,H
.space_y:
 mov ecx,W
 rep movsd
 add esi,(SKY_W-W)*4
 dec ebp
 jnz .space_y
 mov edi,H
 mov esi,768
 xor edx,edx
 call stars
 # Warm sun at the rim of the frame.
 mov eax,ebx
 sar eax,9
 mov ecx,142
 sub ecx,eax
 mov [sun_x],ecx
 mov edi,ecx
 mov esi,73
 mov edx,152
 mov ecx,0x341235
 call glow
 mov edi,[sun_x]
 mov esi,73
 mov edx,79
 mov ecx,0x93321a
 call glow
 mov edi,[sun_x]
 mov esi,73
 mov edx,30
 mov ecx,0xff9a34
 call glow
 mov edi,[sun_x]
 mov esi,73
 mov edx,68
 mov ecx,0xfff3cf
 call spark
 # Pass behind the main planet while the camera closes the distance.
 mov eax,ebx
 sar eax,5
 mov [spin_u],eax
 mov edi,ebx
 sar edi,6
 add edi,39
 mov esi,ebx
 sar esi,3
 sin14 esi
 imul esi,esi,115
 sar esi,14
 add esi,186
 mov edx,ebx
 sar edx,3
 add edx,27*256
 mov ecx,-95
 mov r8d,offset moon_map
 call planet

 mov eax,ebx
 sar eax,6
 mov [spin_u],eax
 mov r12d,ebx
 imul r12d,r12d,425
 sar r12d,15
 neg r12d
 add r12d,486
 mov r13d,ebx
 sar r13d,3
 sin14 r13d
 sar r13d,9
 add r13d,181
 mov r14d,ebx
 imul r14d,ebx
 sar r14d,15
 add r14d,88*256
 mov edi,r12d
 mov esi,r13d
 mov edx,r14d
 sar edx,8
 add edx,46
 mov ecx,0x0648c8
 call glow
 mov edi,r12d
 mov esi,r13d
 mov edx,r14d
 mov ecx,ebx
 sar ecx,3
 cos14 ecx
 sar ecx,7
 sub ecx,198
 mov r8d,offset terrain_map
 call planet
 restore
 ret
