# Transition passes. Keep the outgoing image, then draw the incoming
# scene with a negative lead-in time. Both sides continue moving.
.section .bss
.balign 64
prev: .skip PIXELS*4
reprise: .skip 4
.section .text
outgoing:
 mov esi,offset frame
 mov edi,offset prev
 mov ecx,PIXELS/2
 rep movsq
 sub dword ptr [age],TICKS
 ret

# ecx = amount of incoming frame, 0 to 256 inclusive
crossfade:
 movd xmm6,ecx
 pshuflw xmm6,xmm6,0
 punpcklqdq xmm6,xmm6
 mov esi,offset prev
 mov edi,offset frame
 pxor xmm7,xmm7
 mov ecx,PIXELS/2
.fading:
 movq xmm0,[rsi]
 movq xmm1,[rdi]
 punpcklbw xmm0,xmm7
 punpcklbw xmm1,xmm7
 psubw xmm1,xmm0
 pmullw xmm1,xmm6
 psllw xmm0,8
 paddw xmm0,xmm1
 psrlw xmm0,8
 packuswb xmm0,xmm7
 movq [rdi],xmm0
 add esi,8
 add edi,8
 dec ecx
 jnz .fading
 ret

# A hot ring opens in the sky just as the glider vanishes.
iris:
 save
 mov eax,[age]
 add eax,1536
 imul eax,eax
 imul eax,eax,45
 shr eax,18
 mov r12d,eax
 mov r13d,eax
 imul r13d,r13d
 mov edi,offset frame
 mov esi,offset prev
 mov ebp,-155
.iris_y:
 mov ebx,-320
.iris_x:
 mov eax,ebp
 imul eax,eax
 mov edx,ebx
 imul edx,edx
 add eax,edx
 sub eax,r13d
 movd xmm0,[rdi]
 mov edx,eax
 neg edx
 cmovs edx,eax
 test eax,eax
 js .inner_ring
 movd xmm0,[rsi]
.inner_ring:
 imul eax,r12d,32
 add eax,128
 cmp edx,eax
 jae .iris_store
 sub eax,edx
 mov ecx,eax
 shl ecx,8
 lea eax,[r12+4]
 shl eax,5
 xchg eax,ecx
 xor edx,edx
 div ecx
 imul eax,eax
 shr eax,8
 mov ecx,eax
 mov eax,0x78edff
 call scale_rgb
 movd xmm1,eax
 paddusb xmm0,xmm1
 cmp ecx,138
 jb .iris_store
 paddusb xmm0,xmm1
.iris_store:
 movd [rdi],xmm0
 add edi,4
 add esi,4
 inc ebx
 cmp ebx,W-320
 jl .iris_x
 inc ebp
 cmp ebp,H-155
 jl .iris_y
 restore
 ret

# A vertical CRT collapse to the origin of the next particle figure.
collapse:
 save
 mov eax,[age]
 neg eax
 imul eax,eax
 imul eax,eax,H
 xor edx,edx
 mov ecx,1280*1280
 div ecx
 inc eax
 mov ebp,eax
 cmp ebp,H
 jbe .crt
 mov ebp,H
.crt:
 mov eax,H
 sub eax,ebp
 imul eax,eax,125
 xor edx,edx
 mov ecx,H
 div ecx
 mov r12d,eax
 imul edi,eax,PITCH
 add edi,offset frame
 xor ebx,ebx
.crt_y:
 imul eax,ebx,H
 xor edx,edx
 div ebp
 imul esi,eax,PITCH
 add esi,offset prev
 mov ecx,W/2
 rep movsq
 inc ebx
 cmp ebx,ebp
 jb .crt_y
 mov edx,H
 sub edx,ebp
 shr edx,2
 add edx,15
 mov edi,320
 lea esi,[r12+rbp]
 sub esi,1
 mov ecx,0x48aaff
 call spark
 mov edi,320
 mov esi,r12d
 mov edx,H
 sub edx,ebp
 shr edx,2
 add edx,15
 mov ecx,0x81d8ff
 call spark
 restore
 ret

# Two interleaved sets of checkerboard tiles grow out of the picture.
check_wipe:
 save
 mov r12d,[age]
 add r12d,1536
 imul r12d,r12d,43
 shr r12d,10
 mov edi,offset frame
 mov esi,offset prev
 xor ebp,ebp
.check_y:
 xor ebx,ebx
.check_x:
 mov eax,ebx
 and eax,31
 sub eax,16
 mov edx,eax
 neg edx
 cmovs edx,eax
 mov eax,ebp
 and eax,31
 sub eax,16
 mov ecx,eax
 neg ecx
 cmovs ecx,eax
 cmp edx,ecx
 cmovl edx,ecx
 mov eax,ebp
 xor eax,ebx
 and eax,32
 shr eax,1
 add edx,eax
 mov ecx,ebx
 shr ecx,5
 add edx,ecx
 cmp edx,r12d
 jl .checked
 mov eax,[rsi]
 jne .check_store
 mov eax,0xc0eaff
.check_store:
 mov [rdi],eax
.checked:
 add edi,4
 add esi,4
 inc ebx
 cmp ebx,W
 jb .check_x
 inc ebp
 cmp ebp,H
 jb .check_y
 restore
 ret
