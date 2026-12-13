# Polar mapping. Each lookup packs angle, inverse radius and fog.
# Angles and distances have two fractional bits and one carry bit each.
.equ UV_W,896
.equ UV_H,552
.section .bss
.balign 64
polar: .skip UV_W*UV_H*4
bore:  .skip 513*513*4
hub_x: .skip 4
hub_y: .skip 4
.section .rodata
to_radial: .double 325.94932345220167
.balign 16
x_weights:
 .irp k,0,1,2,3
 .fill 4,2,4-\k
 .fill 4,2,\k
 .endr
y_weights:
 .irp k,0,1,2,3
 .fill 8,2,\k
 .endr

.section .text
init_tunnel:
 save
 sub rsp,8
 mov edi,offset polar
 mov ebp,-UV_H/2
.polar_y:
 mov [rsp+4],ebp
 mov ebx,-UV_W/2
.polar_x:
 mov [rsp],ebx
 fild dword ptr [rsp+4]
 fild dword ptr [rsp]
 fpatan
 fmul qword ptr [to_radial]
 fistp dword ptr [rsp]
 mov ecx,[rsp]
 and ecx,2047
 mov eax,ebx
 imul eax,eax
 mov edx,ebp
 imul edx,edx
 lea eax,[rax+rdx+1]
 cvtsi2ss xmm0,eax
 sqrtss xmm0,xmm0
 cvtss2si r8d,xmm0
 mov eax,54272*4
 cvtsi2ss xmm1,eax
 divss xmm1,xmm0
 cvtss2si eax,xmm1
 and eax,2047
 shl eax,12
 or ecx,eax
 lea eax,[r8+r8-66]
 xor edx,edx
 test eax,eax
 cmovs eax,edx
 mov edx,255
 cmp eax,edx
 cmovg eax,edx
 shl eax,24
 or eax,ecx
 stosd
 inc ebx
 cmp ebx,UV_W/2
 jl .polar_x
 inc ebp
 cmp ebp,UV_H/2
 jl .polar_y
 add rsp,8

 mov edi,offset bore
 xor ebp,ebp
.tube_y:
 lea eax,[rbp*8]
 sin14 eax
 sar eax,10
 mov r12d,eax
 xor ebx,ebx
.tube_x:
 lea edx,[rbx+r12]
 and edx,511
 mov eax,ebp
 shl eax,9
 add eax,ebx
 movzx eax,byte ptr [noise+rax]
 sub eax,68
 jg .turbulence
 xor eax,eax
.turbulence:
 imul eax,eax
 shr eax,10
 mov ecx,17
 cmp eax,ecx
 cmovg eax,ecx
 imul eax,eax,0x010309
 add eax,0x02041a
 mov r8d,edx
 and r8d,31
 mov ecx,ebp
 and ecx,63
 cmp r8d,2
 jbe .rail
 cmp r8d,28
 jae .rail
 cmp ecx,3
 jb .crossrail
 cmp ecx,5
 jb .crossshine
 cmp r8d,9
 jb .cable
 cmp r8d,23
 ja .cable
 cmp ecx,22
 jae .inset
 add eax,0x0b1638
 cmp ecx,7
 jne .tstore
 mov eax,0x314dac
 jmp .tstore
.inset:
 cmp ecx,25
 jb .rail
 cmp r8d,13
 jb .tstore
 cmp r8d,18
 ja .tstore
 cmp ecx,47
 jae .tstore
 cmp ecx,30
 jb .tstore
 test ecx,2
 jz .tstore
 mov eax,0x2466ae
 jmp .tstore
.rail:
 mov eax,0x020316
 jmp .tstore
.crossrail:
 mov eax,0x010319
 jmp .tstore
.crossshine:
 mov eax,0x1767b8
 test edx,32
 jnz .tstore
 mov eax,0x643edd
 jmp .tstore
.cable:
 add eax,0x060b30
 cmp ecx,9
 jb .tstore
 cmp ecx,57
 jae .tstore
 cmp r8d,7
 je .electric
 cmp r8d,26
 jne .tstore
 test edx,32
 jz .tstore
.electric:
 mov eax,0x17c6fa
 test edx,64
 jz .tstore
 mov eax,0x9951fc
.tstore:
 stosd
 inc ebx
 cmp ebx,512
 jb .tube_x
 mov eax,[rdi-512*4]
 stosd
 inc ebp
 cmp ebp,512
 jb .tube_y
 mov esi,offset bore
 mov ecx,513
 rep movsd
 restore
 ret

tunnel:
 save
 mov eax,[age]
 shr eax,2
 sin14 eax
 imul eax,eax,112
 sar eax,14
 add eax,320
 mov [hub_x],eax
 mov ecx,[age]
 imul ecx,ecx,3
 shr ecx,3
 sin14 ecx
 imul ecx,ecx,63
 sar ecx,14
 add ecx,180
 mov [hub_y],ecx
 mov edx,UV_H/2
 sub edx,ecx
 imul esi,edx,UV_W
 sub esi,eax
 lea esi,[polar+UV_W*2+rsi*4]
 mov edi,offset frame
 mov ebx,[age]
 shr ebx,1
 cos14 ebx
 sar ebx,6
 mov eax,[age]
 shr eax,3
 add ebx,eax
 and ebx,2047
 mov eax,[age]
 neg eax
 sar eax,2
 and eax,2047
 shl eax,12
 or ebx,eax
 pxor xmm7,xmm7
 mov ebp,H
.tun_y:
 mov r12d,W
.tun_x:
 lodsd
 add eax,ebx
 mov ecx,eax
 shr ecx,24
 mov edx,eax
 mov r8d,eax
 and r8d,3
 shl r8d,4
 mov r9d,eax
 shr r9d,8
 and r9d,48
 shr edx,14
 and edx,511
 imul edx,edx,513
 shr eax,2
 and eax,511
 add eax,edx
 # Bilinear sampling: the two texels in each row occupy a pair of
 # 64-bit lanes. The last row/column repeats the first for wraparound.
 movq xmm0,[bore+rax*4]
 movq xmm1,[bore+513*4+rax*4]
 punpcklbw xmm0,xmm7
 punpcklbw xmm1,xmm7
 psubw xmm1,xmm0
 pmullw xmm1,[y_weights+r9]
 psllw xmm0,2
 paddw xmm0,xmm1
 pmullw xmm0,[x_weights+r8]
 movhlps xmm2,xmm0
 paddw xmm0,xmm2
 psrlw xmm0,4
 packuswb xmm0,xmm7
 movd eax,xmm0
 # Multiplying by the radial falloff grounds the black vanishing point.
 call scale_rgb
 stosd
 dec r12d
 jnz .tun_x
 add esi,(UV_W-W)*4
 dec ebp
 jnz .tun_y
 mov edi,[hub_x]
 mov esi,[hub_y]
 mov edx,136
 mov ecx,0x082b6f
 call glow
 mov edi,[hub_x]
 mov esi,[hub_y]
 mov edx,[pulse]
 shr edx,3
 add edx,21
 mov ecx,0x7dfcff
 call spark
 restore
 ret

# The breakdown swaps warm metal and cold light. The hue change races
# from the vanishing point to the edges over the course of one beat.
.section .text
polarity:
 mov edx,[age]
 sub edx,TICKS/2
 jl .no_swap
 mov esi,offset frame
 xor r9d,r9d
.swap_y:
 mov eax,r9d
 sub eax,[hub_y]
 imul eax,eax
 xor ecx,ecx
.swap_x:
 cmp edx,1024
 jae .colour
 mov edi,ecx
 sub edi,[hub_x]
 imul edi,edi
 add edi,eax
 shr edi,8
 cmp edi,edx
 jae .unchanged
.colour:
 mov r8d,[rsi]
 bswap r8d
 shr r8d,8
 mov [rsi],r8d
.unchanged:
 add esi,4
 inc ecx
 cmp ecx,W
 jb .swap_x
 inc r9d
 cmp r9d,H
 jb .swap_y
.no_swap:
 ret
