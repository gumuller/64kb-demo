# A rolling mesh built a row at a time, far to near. All three positions
# use 8.8 cells. With this 256 px lens, 1/z in 8.8 is (1<<24)/z.
.equ COLS, 97
.equ ROW, COLS*8
.section .bss
.balign 64
land_pts: .skip ROW*2
drive: .skip 4
cam_x: .skip 4
cam_h: .skip 4
road_p: .skip 34*4
hill_p: .skip 34*4
line_p: .skip 34*4
edge_p: .skip 34*4
.section .rodata
road_c:
 .long 0,0x1e063c, 5,0x280744, 12,0x45105e, 21,0x83107e, 33,0xea387d, -1
hill_c:
 .long 0,0x03051c, 8,0x0b062b, 19,0x16083b, 33,0x410a5d, -1
line_c:
 .long 0,0x41caff, 6,0x3aa9fc, 14,0x575ae3, 21,0x99268c, 33,0x601548, -1
edge_c:
 .long 0,0xc11494, 8,0xf324c3, 19,0x8e2699, 33,0x290a42, -1

.section .text
init_terrain:
 mov edi,offset road_p
 mov esi,offset road_c
 call ramp
 mov edi,offset hill_p
 mov esi,offset hill_c
 call ramp
 mov edi,offset line_p
 mov esi,offset line_c
 call ramp
 mov edi,offset edge_p
 mov esi,offset edge_c
 jmp ramp

opening_back:
 mov eax,[age]
 sar eax,2
 mov [drive],eax
 mov [sky_shift],eax
 mov dword ptr [cam_x],0
 mov dword ptr [cam_h],712
 mov dword ptr [horizon],204
 call sunset
 call terrain
 mov dword ptr [scroll_px],0
 ret
title_land:
 call opening_back
 mov eax,[age]
 cmp eax,TICKS-2048
 jb .float_brand
 call gates
 mov eax,[age]
 sub eax,TICKS-2048
 imul eax,eax
 shr eax,14
 mov ecx,eax
 imul eax,eax,80
 shr eax,8
 mov [scroll_px],eax
 mov edi,46
 sub edi,ecx
 call brand
 ret
.float_brand:
 mov eax,[age]
 shr eax,1
 sin14 eax
 sar eax,12
 lea edi,[rax+46]
 call brand
 ret

terrain:
 save
 mov r12d,33
 mov r13d,offset land_pts
 mov r14d,offset land_pts+ROW
.row:
 mov eax,[drive]
 movzx edx,al
 mov ecx,r12d
 shl ecx,8
 sub ecx,edx
 add ecx,256
 mov eax,1<<24
 xor edx,edx
 div ecx
 mov ebp,eax
 mov ecx,[drive]
 shr ecx,8
 add ecx,r12d
 imul ecx,ecx,43
 and ecx,511
 shl ecx,9
 xor ebx,ebx
.point:
 lea eax,[rbx-48]
 mov edx,eax
 neg edx
 cmovs edx,eax
 shl eax,8
 sub eax,[cam_x]
 imul eax,ebp
 sar eax,16
 add eax,320
 mov [r13+rbx*8],eax
 sub edx,3
 jg .mountain
 xor eax,eax
 jmp .project_y
.mountain:
 mov eax,9
 cmp edx,eax
 cmovg edx,eax
 imul eax,ebx,35
 and eax,511
 movzx eax,byte ptr [noise+rax+rcx]
 sub eax,75
 imul eax,edx
 lea eax,[rax+rdx*4]
 add eax,eax
.project_y:
 mov edx,[cam_h]
 sub edx,eax
 imul edx,ebp
 sar edx,16
 add edx,[horizon]
 mov [r13+rbx*8+4],edx
 inc ebx
 cmp ebx,COLS
 jb .point
 cmp r12d,33
 je .rowstep
 xor ebx,ebx
.cell:
 cmp dword ptr [r14+rbx*8+8],0
 jl .cellstep
 cmp dword ptr [r14+rbx*8],W
 jge .rowstep
 lea eax,[rbx-45]
 mov ecx,[hill_p+r12*4]
 cmp eax,6
 jae .is_hill
 mov ecx,[road_p+r12*4]
.is_hill:
 mov r15d,ecx
 lea rdi,[r14+rbx*8]
 lea rsi,[rdi+8]
 lea rdx,[r13+rbx*8]
 call triangle
 lea rdi,[r13+rbx*8]
 lea rsi,[rdi+8]
 lea rdx,[r14+rbx*8+8]
 lea ecx,[r15+0x030205]
 call triangle
 lea eax,[rbx-45]
 mov r15d,[edge_p+r12*4]
 cmp eax,6
 jae .hill_lines
 mov r15d,[line_p+r12*4]
.hill_lines:
 mov edi,[r14+rbx*8]
 mov esi,[r14+rbx*8+4]
 mov edx,[r14+rbx*8+8]
 mov ecx,[r14+rbx*8+12]
 mov r8d,r15d
 call line
 cmp ebx,45
 je .laser
 cmp ebx,51
 jne .normal
.laser:
 mov r15d,0xff8840
.normal:
 mov edi,[r14+rbx*8]
 mov esi,[r14+rbx*8+4]
 mov edx,[r13+rbx*8]
 mov ecx,[r13+rbx*8+4]
 mov r8d,r15d
 call line
.cellstep:
 inc ebx
 cmp ebx,COLS-1
 jb .cell
.rowstep:
 xchg r13,r14
 dec r12d
 jnz .row
 restore
 ret
