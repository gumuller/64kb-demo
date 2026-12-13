# Neon causeway. The glider is modeled as a half-hull. Local +Z points
# away from the pilot, +Y points down. Its two sides bank as one body.
.section .rodata
hull:
 .byte 0,0,122      # 0 bow
 .byte 0,-10,66
 .byte 0,-25,19
 .byte 0,-20,-10
 .byte 0,-10,-48
 .byte 0,5,-58     # 5 tail
 .byte 13,-3,58
 .byte 15,-9,12
 .byte 13,-4,-19
 .byte 10,-6,-48
 .byte 40,-4,-48   # 10 engine
 .byte 41,11,-49
 .byte 9,11,-48
 .byte 31,0,32
 .byte 86,2,-23
 .byte 108,-3,-49  # 15 wingtip
 .byte 100,4,-56
 .byte 41,7,-37
 .byte 54,-53,-55  # 18 fin
 .byte 43,-48,-47
 .byte 28,-9,-2
 .byte 32,-8,-43
 .byte 24,3,-54    # 22 exhaust center
 .byte 11,0,-52
 .byte 37,0,-52
 .byte 37,8,-52
 .byte 11,8,-52
 .byte 66,2,-5     # 27 wing bands
 .byte 85,4,-53
 .byte 79,4,-52
 .byte 57,2,4
 .byte 33,-2,-18
 .byte 54,-1,-43
 .byte 34,-5,22
 .byte 26,-9,24
 .byte 7,-16,26
 .byte 6,-16,2
 .byte 5,-9,-44
 .byte 8,5,-52
 .byte 10,0,-49
 .byte 38,-1,-47
 .byte 38,8,-47
 .byte 9,8,-48
 .byte 43,-27,-34
 .byte 48,-26,-51
 .byte 45,-18,-49
 .byte 39,-20,-26
hull_end:
.equ N_HULL, (hull_end-hull)/3
paint:
 .long 0x170e38,0x353681,0x636bb9,0xa7cbf2,0xf6faff,0x47c6ff
 .long 0xfc2b79,0xffbb60,0x0d4782,0x1a75af,0x452a6b,0x271340
 .long 0x0a0724,0x74ffff,0xc389ec,0x6a2a82,0xed6087,0xfbbde5
# Triangles are ordered by depth within each part of the hull.
facets:
 .byte 13,14,17,3, 14,16,17,2, 14,15,16,4
 .byte 15,16,28,2, 13,17,31,2, 13,31,27,4
 .byte 30,27,28,6, 28,29,30,6, 27,14,28,2
 .byte 30,31,29,8, 29,31,32,1, 16,28,32,1
 .byte 0,6,1,4, 6,13,7,3, 1,6,7,3
 .byte 0,1,2,4, 1,7,2,8, 2,7,3,9
 .byte 1,2,35,13, 2,35,36,5, 2,3,36,8
 .byte 7,3,8,1, 8,3,4,2, 8,9,4,3
 .byte 3,37,4,4, 4,9,5,15, 5,9,12,11
 .byte 7,13,20,4, 13,31,20,3, 7,20,8,14
 .byte 8,20,9,2, 20,31,10,1, 20,10,9,3
 .byte 6,33,34,4, 13,33,20,2, 20,33,34,3
 .byte 20,34,7,4, 33,31,13,8
 .byte 31,17,11,0, 31,10,11,1
 # stabilizer, with a coral flash
 .byte 20,19,21,2, 19,18,21,3, 20,19,43,4
 .byte 18,21,10,1, 21,43,20,4, 43,44,45,6, 45,46,43,6
 .byte 21,10,9,1, 21,9,20,2
 # inset exhaust and stacked lips
 .byte 9,10,11,0, 9,11,12,11
 .byte 9,10,39,14, 10,39,40,4, 40,10,11,2, 11,40,41,2
 .byte 39,40,41,12, 41,42,39,12, 41,42,12,1, 12,11,41,10
 .byte 23,24,25,5, 23,25,26,9
 .byte 23,24,22,13, 25,26,22,5
facets_end:

.section .bss
.balign 16
ship_points: .skip N_HULL*8
ship_x: .skip 4
ship_y: .skip 4
ship_z: .skip 4
bank:   .skip 4

.section .text
flight:
 save
 mov ebx,[age]
 lea eax,[rbx+rbx*2]
 shr eax,2
 add eax,8192
 mov [drive],eax
 mov [sky_shift],eax
 mov eax,ebx
 shr eax,1
 sin14 eax
 imul ecx,eax,270
 sar ecx,14
 mov [cam_x],ecx
 imul ecx,eax,92
 sar ecx,14
 add ecx,320
 mov [ship_x],ecx
 mov eax,ebx
 shr eax,1
 cos14 eax
 imul ecx,eax,325
 sar ecx,14
 mov [bank],ecx
 mov eax,ebx
 imul eax,eax,3
 shr eax,2
 cos14 eax
 sar eax,8
 add eax,648
 mov [cam_h],eax
 mov eax,ebx
 shr eax,2
 cos14 eax
 imul eax,eax,11
 sar eax,14
 add eax,193
 mov [horizon],eax
 call sunset
 call terrain
 call gates
 mov eax,ebx
 sin14 eax
 imul eax,eax,17
 sar eax,14
 add eax,[horizon]
 add eax,43
 mov [ship_y],eax
 mov dword ptr [ship_z],412
 cmp ebx,1800
 jae .arrived
 mov edx,1800
 sub edx,ebx
 imul edx,edx
 shr edx,14
 add [ship_y],edx
.arrived:
 cmp ebx,TICKS-3072
 jbe .cruising
 lea eax,[rbx+3072-TICKS]
 mov edx,eax
 imul eax,eax
 shr eax,10
 add [ship_z],eax
 shr edx,5
 sub [ship_y],edx
.cruising:
 mov edi,[bank]
 neg edi
 sar edi,2
 mov esi,ebx
 sin14 esi
 sar esi,8
 add esi,342
 mov edx,[bank]
 # A complete roll, eased in and out over the fifth bar.
 mov ecx,ebx
 sub ecx,4*4096
 cmp ecx,4096
 jae .no_roll
 shr ecx,1
 cos14 ecx
 sar ecx,3
 add edx,2048
 sub edx,ecx
.no_roll:
 call set_rotation
 call glider
 restore
 ret

glider:
 save
 mov r12d,-1
.side:
 xor ebx,ebx
 mov esi,offset hull
.gpoint:
 movsx eax,byte ptr [rsi]
 imul eax,r12d
 movsx ecx,byte ptr [rsi+1]
 movsx edx,byte ptr [rsi+2]
 shl eax,6
 shl ecx,6
 shl edx,6
 call rotate
 mov r10d,[ship_z]
 shl r10d,6
 add r10d,edx
 imul eax,eax,406
 cdq
 idiv r10d
 add eax,[ship_x]
 mov [ship_points+rbx*8],eax
 imul eax,ecx,406
 cdq
 idiv r10d
 add eax,[ship_y]
 mov [ship_points+rbx*8+4],eax
 add esi,3
 inc ebx
 cmp ebx,N_HULL
 jb .gpoint
 mov ebx,offset facets
.facet3:
 movzx edi,byte ptr [rbx]
 movzx esi,byte ptr [rbx+1]
 movzx edx,byte ptr [rbx+2]
 movzx ecx,byte ptr [rbx+3]
 lea edi,[ship_points+rdi*8]
 lea esi,[ship_points+rsi*8]
 lea edx,[ship_points+rdx*8]
 mov ecx,[paint+rcx*4]
 test r12d,r12d
 js .sunlit
 mov eax,ecx
 mov ecx,215
 call scale_rgb
 mov ecx,eax
 movzx edx,byte ptr [rbx+2]
 lea edx,[ship_points+rdx*8]
.sunlit:
 call triangle
 add ebx,4
 cmp ebx,offset facets_end
 jb .facet3
 mov edi,[ship_points+13*8]
 mov esi,[ship_points+13*8+4]
 mov edx,[ship_points+14*8]
 mov ecx,[ship_points+14*8+4]
 mov r8d,0xff8456
 call line
 mov edi,[ship_points+15*8]
 mov esi,[ship_points+15*8+4]
 mov edx,12
 mov ecx,0xe94172
 call spark
 # Two foreshortened streams of ionized exhaust.
 mov r13d,[ship_points+22*8]
 mov r14d,[ship_points+22*8+4]
 mov eax,420*256
 xor edx,edx
 div dword ptr [ship_z]
 mov r15d,eax
 mov ebx,23
.jet:
 mov edi,r13d
 mov esi,r14d
 mov eax,[bank]
 sar eax,4
 imul edx,r12d,19
 sub edx,eax
 imul edx,ebx
 imul edx,r15d
 sar edx,12
 add edi,edx
 mov eax,[pulse]
 shr eax,4
 add eax,36
 imul eax,ebx
 imul eax,r15d
 sar eax,12
 add esi,eax
 mov edx,26
 sub edx,ebx
 mov ecx,edx
 imul ecx,ecx,0x010409
 imul edx,r15d
 shr edx,9
 inc edx
 call glow
 dec ebx
 jns .jet
 mov edi,r13d
 mov esi,r14d
 mov edx,r15d
 shr edx,3
 mov ecx,0x0052bd
 call glow
 mov edi,r13d
 mov esi,r14d
 mov edx,r15d
 shr edx,4
 mov ecx,0xcaffff
 call spark
 add r12d,2
 cmp r12d,1
 jle .side
 restore
 ret


# A row of segmented timing arches. One pass per bar of the tune.
.section .rodata
arch:
 .short 713,0,    782,0
 .short 713,152,  782,182
 .short 713,661,  782,693
 .short 713,803,  782,835
 .short 617,899,  664,953
 .short 484,1032, 531,1086
 .short 386,1130, 414,1203
 .short 291,1130, 312,1203
 .short 140,1130, 154,1203
 .short 0,1130,   0,1203
arch_end:
arch_paint:
 .long 0x1c1b4e,0x542a81,0x17183d,0x612d7e,0x1c2147
 .long 0x5f3197,0x24103d,0x6a2b7c,0x260d46
.section .bss
arch_pts:   .skip (arch_end-arch)*2
arch_light: .skip 4
.section .text
gates:
 save
 mov eax,[drive]
 add eax,24*256-8192
 xor edx,edx
 mov ecx,12*256
 div ecx
 mov ebp,24*256
 sub ebp,edx
 mov dword ptr [arch_light],0x40faff
 test eax,1
 jz .arch_set
 mov dword ptr [arch_light],0xffad43
.arch_set:
.nextgate:
 cmp ebp,188
 jb .gates_end
 mov r12d,-1
.arch_half:
 xor ebx,ebx
.arch_point:
 movsx eax,word ptr [arch+rbx*4]
 imul eax,r12d
 sub eax,[cam_x]
 shl eax,8
 cdq
 idiv ebp
 add eax,320
 mov [arch_pts+rbx*8],eax
 movzx edx,word ptr [arch+rbx*4+2]
 mov eax,[cam_h]
 sub eax,edx
 shl eax,8
 cdq
 idiv ebp
 add eax,[horizon]
 mov [arch_pts+rbx*8+4],eax
 inc ebx
 cmp ebx,(arch_end-arch)/4
 jb .arch_point
 xor ebx,ebx
 mov r13d,offset arch_pts
.arch_panel:
 mov r14d,[arch_paint+rbx*4]
 mov rdi,r13
 lea rsi,[r13+8]
 lea rdx,[r13+16]
 mov ecx,r14d
 call triangle
 lea rdi,[r13+8]
 lea rsi,[r13+16]
 lea rdx,[r13+24]
 lea ecx,[r14+0x090611]
 call triangle
 mov edi,[r13]
 mov esi,[r13+4]
 mov edx,[r13+16]
 mov ecx,[r13+20]
 mov r8d,[arch_light]
 call line
 mov edi,[r13+8]
 mov esi,[r13+12]
 mov edx,[r13+24]
 mov ecx,[r13+28]
 mov r8d,0x8c4ee1
 call line
 test ebx,1
 jnz .arch_next
 mov edi,[r13]
 mov esi,[r13+4]
 mov edx,[r13+8]
 mov ecx,[r13+12]
 mov r8d,[arch_light]
 call line
 mov eax,15360
 xor edx,edx
 div ebp
 mov edx,eax
 mov edi,[r13]
 mov esi,[r13+4]
 mov ecx,[arch_light]
 call glow
.arch_next:
 add r13d,16
 inc ebx
 cmp ebx,9
 jb .arch_panel
 add r12d,2
 cmp r12d,1
 jle .arch_half
 cmp dword ptr [drive],8192
 jb .gates_end
 xor dword ptr [arch_light],0x40faff ^ 0xffad43
 sub ebp,12*256
 jg .nextgate
.gates_end:
 restore
 ret
