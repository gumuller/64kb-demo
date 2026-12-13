# Last page. Seven spinning checker balls and a perspective playfield.
# Project the texture of a unit sphere once and spin it in longitude.
.section .bss
.balign 64
ball_uv:   .skip 256*256*4
ball_lit:  .skip 256*256*4
stage_pal: .skip 256*4
raster:    .skip 6*11*4
ball_step: .skip 4
ball_x:    .skip 4
ball_y:    .skip 4
ball_r:    .skip 4
ball_diff: .skip 4
ball_spin: .skip 4
ball_base: .skip 4
ball_drop: .skip 4
.section .rodata
stage_stops:
 .long 0,0x030314, 75,0x0d0628, 131,0x100b37
 .long 173,0x102461, 180,0x18449b, 189,0x66d4e4, 192,0xffffff,-1
bouncer:
 .long 52,222,21,0xff3f98, 131,236,27,0x14e7a6
 .long 220,248,33,0x3989ff, 320,268,46,0xf21330
 .long 420,248,33,0xffa711, 509,236,27,0xa447fd
 .long 588,222,21,0x19dcee
copper_col: .long 0x585aff,0x21bcff,0x22ffaa,0xffda28,0xff4b21,0xf12ada
copper_lum: .byte 41,83,147,212,255,255,220,165,106,65,21
to_check: .double 488.9239851783025  # 12*256 / 2pi

.section .text
init_balls:
 save
 mov edi,offset stage_pal
 mov esi,offset stage_stops
 call ramp
 mov edi,offset raster
 xor ebp,ebp
.mkbar:
 xor ebx,ebx
.mkstrip:
 mov eax,[copper_col+rbp*4]
 movzx ecx,byte ptr [copper_lum+rbx]
 call scale_rgb
 cmp ebx,4
 jne .bar_store
 movd xmm0,eax
 mov ecx,0x858585
 movd xmm1,ecx
 paddusb xmm0,xmm1
 movd eax,xmm0
.bar_store:
 stosd
 inc ebx
 cmp ebx,11
 jb .mkstrip
 inc ebp
 cmp ebp,6
 jb .mkbar
 sub rsp,8
 xor edi,edi
 mov ebp,-128
.map_ball_y:
 mov ebx,-128
.map_ball_x:
 mov eax,ebp
 imul eax,ebp
 mov edx,ebx
 imul edx,ebx
 add eax,edx
 mov edx,128*128
 sub edx,eax
 mov dword ptr [ball_uv+rdi*4],-1
 jle .map_ball_next
 cvtsi2ss xmm1,edx
 sqrtss xmm1,xmm1
 cvtss2si r12d,xmm1
 imul eax,ebx,236
 imul edx,ebp,99
 add eax,edx
 mov [rsp],eax
 mov edx,r12d
 shl edx,8
 mov [rsp+4],edx
 fild dword ptr [rsp]
 fild dword ptr [rsp+4]
 fpatan
 fmul qword ptr [to_check]
 fistp dword ptr [rsp]
 mov ecx,[rsp]
 and ecx,511
 imul eax,ebp,236
 imul edx,ebx,99
 sub eax,edx
 mov [rsp],eax
 imul eax,eax
 mov edx,1<<30
 sub edx,eax
 mov [rsp+4],edx
 fild dword ptr [rsp]
 fild dword ptr [rsp+4]
 fsqrt
 fpatan
 fmul qword ptr [to_check]
 fistp dword ptr [rsp]
 mov eax,[rsp]
 and eax,256
 xor ecx,eax
 mov [ball_uv+rdi*4],ecx
 # Store diffuse and specular terms separately so light is fixed in
 # world space as the checks run around the ball.
 imul eax,r12d,229
 imul edx,ebx,130
 sub eax,edx
 imul edx,ebp,193
 sub eax,edx
 sar eax,8
 add eax,110
 mov ecx,255
 cmp eax,ecx
 cmovg eax,ecx
 mov ecx,55
 cmp eax,ecx
 cmovl eax,ecx
 mov word ptr [ball_uv+rdi*4+2],ax
 lea eax,[rbx+51]
 lea edx,[rbp+66]
 imul eax,eax
 imul edx,edx
 add eax,edx
 mov edx,4010
 sub edx,eax
 jg .spec
 xor edx,edx
.spec:
 imul edx,edx
 shr edx,16
 imul edx,edx
 shr edx,8
 imul eax,edx,0x010101
 movd xmm0,eax
 mov ecx,128
 sub ecx,r12d
 imul ecx,ecx
 shr ecx,6
 mov eax,0x705ca1
 call scale_rgb
 movd xmm1,eax
 paddusb xmm0,xmm1
 movd [ball_lit+rdi*4],xmm0
.map_ball_next:
 inc edi
 inc ebx
 cmp ebx,128
 jl .map_ball_x
 inc ebp
 cmp ebp,128
 jl .map_ball_y
 add rsp,8
 restore
 ret

# Clock-driven copper palette changes, including one bright specular line.
raster_bars:
 save
 xor ebx,ebx
.cu_x:
 xor ebp,ebp
.cu_index:
 imul eax,ebx,8
 mov ecx,[age]
 shr ecx,1
 add eax,ecx
 imul edx,ebp,213
 add eax,edx
 sin14 eax
 imul eax,eax,31
 sar eax,14
 imul edx,ebp,10
 add eax,edx
 add eax,59
 imul edi,eax,PITCH
 lea edi,[frame+rdi+rbx*4]
 imul esi,ebp,44
 add esi,offset raster
 mov ecx,11
.cu_ink:
 lodsd
 mov [rdi],eax
 add edi,PITCH
 dec ecx
 jnz .cu_ink
 inc ebp
 cmp ebp,6
 jb .cu_index
 inc ebx
 cmp ebx,W
 jb .cu_x
 restore
 ret

dance_floor:
 save
 mov edi,offset frame
 xor ebp,ebp
.stage:
 mov eax,[stage_pal+rbp*4]
 mov ecx,W
 rep stosd
 inc ebp
 cmp ebp,193
 jb .stage
 mov edi,188
 mov esi,480
 xor edx,edx
 call stars
 call raster_bars
 mov ebp,193
 mov edi,offset frame+193*PITCH
.tiles_y:
 mov eax,400000
 lea ecx,[rbp-183]
 xor edx,edx
 div ecx
 mov r13d,eax
 shl eax,8
 mov r14d,[age]
 shl r14d,7
 add r14d,eax
 mov eax,[age]
 shr eax,2
 sin14 eax
 shl eax,4
 imul edx,r13d,320
 sub eax,edx
 mov r15d,eax
 xor ebx,ebx
.tiles_x:
 mov eax,r15d
 xor eax,r14d
 test eax,1<<18
 jz .black_tile
 mov eax,0x8034b5
 jmp .tile_shade
.black_tile:
 mov eax,0x160f51
.tile_shade:
 mov ecx,ebp
 sub ecx,185
 shl ecx,1
 add ecx,45
 call scale_rgb
 movd xmm0,eax
 mov ecx,267
 sub ecx,ebp
 jle .tile_store
 imul ecx,ecx
 shr ecx,5
 mov eax,0x41a4e7
 call scale_rgb
 movd xmm1,eax
 paddusb xmm0,xmm1
.tile_store:
 movd [rdi],xmm0
 add edi,4
 add r15d,r13d
 inc ebx
 cmp ebx,W
 jb .tiles_x
 inc ebp
 cmp ebp,280
 jb .tiles_y
 restore
 ret


bounce:
 save
 mov r15d,offset bouncer
 xor r14d,r14d
.ball:
 mov eax,[r15+8]
 mov [ball_r],eax
 mov edx,[r15+12]
 mov [ball_diff],edx
 mov edx,[r15+4]
 mov [ball_base],edx
 imul eax,r14d,469
 mov ecx,[age]
 shr ecx,1
 add eax,ecx
 and eax,4095
 mov edx,[sines+rax*4]
 sar edx,10
 add edx,[r15]
 mov [ball_x],edx
 mov ecx,[age]
 imul ecx,ecx,3
 shr ecx,1
 add ecx,eax
 mov [ball_spin],ecx
 # Each arc is an exact parabola with an elastic bounce on contact.
 mov ecx,r14d
 sub ecx,3
 mov eax,ecx
 neg eax
 cmovs eax,ecx
 imul eax,eax,175
 mov ecx,[age]
 shr ecx,1
 add eax,ecx
 and eax,1023
 mov edx,1024
 sub edx,eax
 imul eax,edx
 mov edx,57
 cmp r14d,3
 jne .arc
 mov edx,38
.arc:
 imul eax,edx
 shr eax,18
 mov [ball_drop],eax
 mov edx,[ball_base]
 sub edx,[ball_r]
 sub edx,eax
 mov [ball_y],edx
 # Soft shadows, flattened by the perspective of the stage.
 mov ebp,-9
.shadow_y:
 mov edi,[ball_base]
 add edi,ebp
 imul edi,edi,PITCH
 mov eax,[ball_x]
 lea edi,[frame+rdi+rax*4]
 mov ebx,[ball_r]
 neg ebx
.shadow_x:
 mov eax,ebx
 imul eax,ebx
 mov edx,[ball_r]
 imul edx,edx
 shl eax,8
 mov ecx,edx
 xor edx,edx
 div ecx
 imul edx,ebp,3
 imul edx,ebp
 add eax,edx
 cmp eax,256
 jae .shadow_step
 mov ecx,256
 sub ecx,eax
 imul ecx,ecx
 mov eax,[ball_drop]
 neg eax
 add eax,103
 imul ecx,eax
 shr ecx,15
 neg ecx
 add ecx,256
 movsxd rsi,ebx
 mov eax,[rdi+rsi*4]
 call scale_rgb
 mov [rdi+rsi*4],eax
.shadow_step:
 inc ebx
 cmp ebx,[ball_r]
 jl .shadow_x
 inc ebp
 cmp ebp,10
 jl .shadow_y

 mov eax,32768
 xor edx,edx
 div dword ptr [ball_r]
 mov [ball_step],eax
 mov r12d,eax
 shr r12d,1
 mov ebp,[ball_r]
 neg ebp
.ball_y_loop:
 mov edi,[ball_y]
 add edi,ebp
 imul edi,edi,PITCH
 mov eax,[ball_x]
 sub eax,[ball_r]
 lea edi,[frame+rdi+rax*4]
 mov r13d,r12d
 and r13d,0xff00
 mov esi,[ball_step]
 shr esi,1
 mov ebx,[ball_r]
 add ebx,ebx
.ball_x_loop:
 mov eax,esi
 shr eax,8
 or eax,r13d
 mov ecx,[ball_uv+rax*4]
 cmp ecx,-1
 je .ball_step
 movd xmm1,[ball_lit+rax*4]
 mov edx,ecx
 add edx,[ball_spin]
 shr ecx,16
 mov eax,[ball_diff]
 test edx,256
 jz .ball_colour
 mov eax,0xfffdf6
.ball_colour:
 call scale_rgb
 movd xmm0,eax
 paddusb xmm0,xmm1
 movd [rdi],xmm0
.ball_step:
 add edi,4
 add esi,[ball_step]
 dec ebx
 jnz .ball_x_loop
 add r12d,[ball_step]
 inc ebp
 cmp ebp,[ball_r]
 jl .ball_y_loop
 add r15d,16
 inc r14d
 cmp r14d,7
 jb .ball
 restore
 ret

# The finale banner grows back to the full logo in the reprise.
banner:
 mov eax,[reprise]
 cmp eax,253
 jb .small_brand
 mov edi,45
 jmp brand
.small_brand:
 save
 mov r12d,eax
 shr eax,1
 lea r13d,[rax+512]
 mov r14d,W
 sub r14d,r13d
 shr r14d,1
 mov eax,W*65536
 xor edx,edx
 div r13d
 mov r15d,eax
 xor ebx,ebx
.banner_x:
 imul eax,ebx,8
 mov ecx,[age]
 sar ecx,1
 add eax,ecx
 sin14 eax
 mov edx,256
 sub edx,r12d
 imul eax,edx
 sar eax,19
 mov ecx,[age]
 sar ecx,1
 sin14 ecx
 sar ecx,12
 add ecx,44
 imul ecx,r12d
 sar ecx,8
 lea eax,[rax+rcx+2]
 imul edi,eax,PITCH
 add edi,offset frame
 lea edi,[rdi+r14*4]
 lea edi,[rdi+rbx*4]
 mov esi,ebx
 imul esi,r15d
 shr esi,16
 lea esi,[brand_img+rsi*4]
 xor ebp,ebp
.banner_y:
 mov eax,ebp
 shr eax,16
 imul eax,eax,PITCH
 mov eax,[rsi+rax]
 test eax,eax
 jz .banner_skip
 mov [rdi],eax
.banner_skip:
 add edi,PITCH
 add ebp,r15d
 cmp ebp,BRAND_H*65536
 jb .banner_y
 inc ebx
 cmp ebx,r13d
 jb .banner_x
 restore
 ret

stage_floor:
 call dance_floor
 call bounce
 mov dword ptr [scroll_px],0
 mov edi,offset scroll_b
 jmp scroll

finale:
 call stage_floor
 mov dword ptr [reprise],0
 jmp banner
