# Two-tap downsample, threshold and separable tent filters. Work at
# half resolution for the phosphor spill. The frame itself stays sharp.
.equ HALF_PITCH, PITCH/2+32  # guard columns prevent row-to-row bleed
.section .bss
.balign 64
bloom0: .skip HALF_PITCH*(H/2+8)
bloom1: .skip HALF_PITCH*(H/2+8)
.section .rodata
.balign 16
threshold: .fill 16,1,69
half_mask: .fill 16,1,0x7f
eighth_mask: .fill 16,1,0x1f
.section .text
finish:
 mov esi,offset frame
 mov edi,offset bloom0+4*HALF_PITCH+16
 movdqa xmm3,[threshold]
 mov edx,H/2
.bright_rows:
 mov ecx,W/4
.bright:
 movdqa xmm0,[rsi]
 movdqa xmm1,[rsi+PITCH]
 psubusb xmm0,xmm3
 psubusb xmm1,xmm3
 pavgb xmm0,xmm1
 pshufd xmm1,xmm0,0xb1
 pavgb xmm0,xmm1
 pshufd xmm0,xmm0,0x88
 movq [rdi],xmm0
 add esi,16
 add edi,8
 dec ecx
 jnz .bright
 add edi,32
 add esi,PITCH
 dec edx
 jnz .bright_rows

.macro tent src,dst,step
 mov esi,offset \src+4*HALF_PITCH+16
 mov edi,offset \dst+4*HALF_PITCH+16
 mov edx,H/2
2:
 mov ecx,W/8
1:
 movdqu xmm0,[rsi-\step]
 movdqu xmm1,[rsi+\step]
 pavgb xmm0,xmm1
 pavgb xmm0,[rsi]
 movdqa [rdi],xmm0
 add esi,16
 add edi,16
 dec ecx
 jnz 1b
 add edi,32
 add esi,32
 dec edx
 jnz 2b
.endm
 tent bloom0,bloom1,4
 tent bloom1,bloom0,HALF_PITCH
 tent bloom0,bloom1,8
 tent bloom1,bloom0,HALF_PITCH*2
 tent bloom0,bloom1,12
 tent bloom1,bloom0,HALF_PITCH*3

 mov edi,offset frame
 mov esi,offset bloom0+4*HALF_PITCH+16
 movdqa xmm6,[half_mask]
 movdqa xmm7,[eighth_mask]
 mov edx,H/2
.post_row:
 mov ecx,W/4
.post:
 movq xmm0,[rsi]
 movq xmm1,[rsi+4]
 pavgb xmm1,xmm0
 punpckldq xmm0,xmm1
 psrlw xmm0,1
 pand xmm0,xmm6
 movdqa xmm2,[rdi]
 movdqa xmm3,[rdi+PITCH]
 paddusb xmm2,xmm0
 paddusb xmm3,xmm0
 movdqa xmm4,xmm3
 psrlw xmm4,3
 pand xmm4,xmm7
 psubusb xmm3,xmm4
 movdqa [rdi],xmm2
 movdqa [rdi+PITCH],xmm3
 add esi,8
 add edi,16
 dec ecx
 jnz .post
 add esi,32
 add edi,PITCH
 dec edx
 jnz .post_row
 ret
