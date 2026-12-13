# Integer graphics toolkit. Colors are 00RRGGBB, one dword per pixel.
.section .bss
.balign 64
sines: .skip 5120*4
.equ cosines, sines+4096

.section .rodata
.turn: .double 0.0015339807878856412      # 2 pi / 4096
.unit: .long 16384

.section .text
.macro sin14 reg
 and \reg,4095
 mov \reg,[sines+\reg*4]
.endm
.macro cos14 reg
 and \reg,4095
 mov \reg,[cosines+\reg*4]
.endm

init_math:
 sub rsp,8
 xor eax,eax
.angles:
 mov [rsp],eax
 fild dword ptr [rsp]
 fmul qword ptr [.turn]
 fsin
 fimul dword ptr [.unit]
 fistp dword ptr [sines+rax*4]
 inc eax
 cmp eax,5120
 jb .angles
 add rsp,8
 ret

# Expand pairs of (index, RGB) to a gradient through the final stop.
# edi = destination, esi = pairs terminated by the index -1
ramp:
 pxor xmm5,xmm5
.ramp_next:
 mov r8d,[rsi]
 movd xmm1,[rsi+4]
 movd [rdi+r8*4],xmm1
 add rsi,8
 mov ecx,[rsi]
 test ecx,ecx
 js .ramp_done
 sub ecx,r8d
 jbe .ramp_next
 mov eax,0x1000000
 xor edx,edx
 div ecx
 movd xmm2,[rsi+4]
 punpcklbw xmm1,xmm5
 punpcklbw xmm2,xmm5
 psubw xmm2,xmm1
 psllw xmm1,8
 mov edx,eax
 dec ecx
 jz .ramp_next
.ramp_pixel:
 mov r9d,edx
 shr r9d,16
 movd xmm0,r9d
 pshuflw xmm0,xmm0,0
 pmullw xmm0,xmm2
 paddw xmm0,xmm1
 psrlw xmm0,8
 packuswb xmm0,xmm5
 inc r8d
 movd [rdi+r8*4],xmm0
 add edx,eax
 dec ecx
 jnz .ramp_pixel
 jmp .ramp_next
.ramp_done:
 ret

# eax = color, ecx = brightness / 256, destroys edx
scale_rgb:
 mov edx,eax
 and eax,0xff00ff
 and edx,0xff00
 imul eax,ecx
 imul edx,ecx
 and eax,0xff00ff00
 and edx,0xff0000
 or eax,edx
 shr eax,8
 ret

# Soft additive light, edi/esi center, edx radius, ecx peak RGB.
# Truncated biquadratic kernel, evaluated incrementally along each row.
glow:
 test edx,edx
 jle .light_out
 save
 movsxd r12,edi
 mov r13d,esi
 mov ebp,edx
 movd xmm3,ecx
 pxor xmm4,xmm4
 punpcklbw xmm3,xmm4
 imul edx,edx
 mov ebx,edx
 mov eax,1<<24
 xor edx,edx
 div ebx
 mov r14d,eax
 mov r15d,ebp
 neg r15d
 mov eax,r13d
 neg eax
 cmp r15d,eax
 cmovl r15d,eax
.light_y:
 lea eax,[r13+r15]
 cmp eax,H
 jae .light_end
 imul eax,eax,PITCH
 lea rdi,[frame+rax+r12*4]
 mov edx,r15d
 imul edx,edx
 mov esi,ebx
 sub esi,edx
 jle .light_ynext
 mov ecx,ebp
 neg ecx
 mov eax,r12d
 neg eax
 cmp ecx,eax
 cmovl ecx,eax
 mov r9d,W
 sub r9d,r12d
 cmp r9d,ebp
 cmovg r9d,ebp
 cmp ecx,r9d
 jge .light_ynext
 mov eax,ecx
 imul eax,ecx
 sub esi,eax
.lemit:
 test esi,esi
 jle .light_xnext
 mov eax,esi
 imul eax,r14d
 shr eax,12
 imul eax,eax
 shr eax,16
 movd xmm0,eax
 pshuflw xmm0,xmm0,0
 pmullw xmm0,xmm3
 psrlw xmm0,8
 packuswb xmm0,xmm4
 movsxd rdx,ecx
 movd xmm1,[rdi+rdx*4]
 paddusb xmm0,xmm1
 movd [rdi+rdx*4],xmm0
.light_xnext:
 sub esi,ecx
 sub esi,ecx
 dec esi
 inc ecx
 cmp ecx,r9d
 jl .lemit
.light_ynext:
 inc r15d
 cmp r15d,ebp
 jl .light_y
.light_end:
 restore
.light_out:
 ret

# Wu-style additive line from edi,esi to edx,ecx with RGB in r8d.
line:
 save
 movd xmm3,r8d
 pxor xmm4,xmm4
 punpcklbw xmm3,xmm4
 sub edx,edi
 sub ecx,esi
 mov eax,edx
 neg eax
 cmovs eax,edx
 mov ebx,ecx
 neg ebx
 cmovs ebx,ecx
 mov r12d,W
 mov r13d,H-1
 mov r14d,4
 mov r15d,PITCH
 cmp eax,ebx
 jae .shallow
 xchg edi,esi
 xchg edx,ecx
 mov r12d,H
 mov r13d,W-1
 xchg r14d,r15d
.shallow:
 test edx,edx
 jns .ascending
 add edi,edx
 add esi,ecx
 neg edx
 neg ecx
.ascending:
 lea ebp,[rdi+rdx]
 cmp ebp,0
 jl .line_out
 cmp edi,r12d
 jge .line_out
 dec r12d
 cmp ebp,r12d
 cmovg ebp,r12d
 shl esi,16
 mov ebx,edx
 test edx,edx
 jz .linedx
 mov eax,ecx
 shl eax,16
 cdq
 idiv ebx
 mov ebx,eax
.linedx:
 test edi,edi
 jns .linepx
 imul edi,ebx
 sub esi,edi
 xor edi,edi
.linepx:
 mov eax,esi
 sar eax,16
 cmp eax,r13d
 jae .linestep
 imul eax,r15d
 mov edx,edi
 imul edx,r14d
 lea rdx,[frame+rax+rdx]
 movzx eax,si
 shr eax,8
 movd xmm1,eax
 pshuflw xmm1,xmm1,0
 pmullw xmm1,xmm3
 psrlw xmm1,8
 movdqa xmm0,xmm3
 psubw xmm0,xmm1
 packuswb xmm1,xmm4
 packuswb xmm0,xmm4
 movd xmm2,[rdx]
 paddusb xmm0,xmm2
 movd [rdx],xmm0
 movd xmm2,[rdx+r15]
 paddusb xmm1,xmm2
 movd [rdx+r15],xmm1
.linestep:
 add esi,ebx
 inc edi
 cmp edi,ebp
 jle .linepx
.line_out:
 restore
 ret

# A specular glint with four long, tapered diffraction spikes.
# edi,esi center, edx radius, ecx RGB.
spark:
 save
 mov r12d,edi
 mov r13d,esi
 mov r14d,edx
 mov r15d,ecx
 shr edx,1
 call glow
 mov ebx,r14d
 test ebx,ebx
 jle .spark_end
 imul eax,r13d,W
 add eax,r12d
 cdqe
 lea rbp,[frame+rax*4]
.sparksteps:
 mov eax,ebx
 shl eax,8
 xor edx,edx
 div r14d
 mov ecx,256
 sub ecx,eax
 imul ecx,ecx
 shr ecx,8
 mov eax,r15d
 call scale_rgb
 movd xmm1,eax
 mov esi,ebx
.sparkboth:
 lea ecx,[r12+rsi]
 cmp ecx,W
 jae .spark_v
 cmp r13d,H
 jae .spark_v
 movsxd rdx,esi
 movd xmm0,[rbp+rdx*4]
 paddusb xmm0,xmm1
 movd [rbp+rdx*4],xmm0
.spark_v:
 lea ecx,[r13+rsi]
 cmp ecx,H
 jae .spark_next
 cmp r12d,W
 jae .spark_next
 imul edx,esi,PITCH
 movsxd rdx,edx
 movd xmm0,[rbp+rdx]
 paddusb xmm0,xmm1
 movd [rbp+rdx],xmm0
.spark_next:
 neg esi
 js .sparkboth
 dec ebx
 jns .sparksteps
.spark_end:
 restore
 ret

# Solid flat triangle. rdi,rsi,rdx = pointers to {x,y}, ecx = RGB.
# Clip spans, not geometry. The top and left edges are inclusive.
triangle:
 save
 mov r15d,ecx
 mov r12,rdi
 mov r13,rsi
 mov r14,rdx
 mov eax,[r13+4]
 cmp [r12+4],eax
 jle .ordered1
 xchg r12,r13
.ordered1:
 mov eax,[r14+4]
 cmp [r13+4],eax
 jle .ordered2
 xchg r13,r14
.ordered2:
 mov eax,[r13+4]
 cmp [r12+4],eax
 jle .ordered3
 xchg r12,r13
.ordered3:
 mov ebx,[r12+4]
 cmp ebx,H
 jge .triout
 mov ebp,[r14+4]
 test ebp,ebp
 jle .triout
 sub ebp,ebx
 jle .triout
 mov eax,[r14]
 sub eax,[r12]
 shl eax,16
 cdq
 idiv ebp
 mov r8d,eax
 mov r9d,[r12]
 shl r9d,16
 add r9d,32768
 call .trihalf
 mov r12,r13
 mov r13,r14
 call .trihalf
.triout:
 restore
 ret
.trihalf:
 cmp ebx,H
 jge .triret
 mov ebp,[r13+4]
 mov ecx,ebp
 sub ecx,ebx
 jle .triret
 mov eax,[r13]
 sub eax,[r12]
 shl eax,16
 cdq
 idiv ecx
 mov r10d,eax
 mov r11d,[r12]
 shl r11d,16
 add r11d,32768
 cmp ebp,H
 jle .triloop
 mov ebp,H
.triloop:
 cmp ebx,0
 jl .tristep
 mov edi,r9d
 mov ecx,r11d
 cmp edi,ecx
 jle .triorder
 xchg edi,ecx
.triorder:
 sar edi,16
 sar ecx,16
 xor eax,eax
 cmp edi,eax
 cmovl edi,eax
 mov eax,W
 cmp ecx,eax
 cmovg ecx,eax
 sub ecx,edi
 jle .tristep
 imul eax,ebx,W
 add edi,eax
 lea rdi,[frame+rdi*4]
 mov eax,r15d
 rep stosd
.tristep:
 add r9d,r8d
 add r11d,r10d
 inc ebx
 cmp ebx,ebp
 jl .triloop
.triret:
 ret
