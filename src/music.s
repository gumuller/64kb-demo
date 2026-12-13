.include "src/score.s"

.equ STEP, BEAT/4
.equ NROWS, LENGTH/STEP
.equ TAIL, 2*BEAT
.section .bss
.balign 64
song:      .skip LENGTH*4
bus:       .skip (LENGTH+TAIL)*8      # floating point stereo
pitches:   .skip 128*4
waves:     .skip 5*4096*4
sin_f:     .skip 4096*4
kick:      .skip BEAT*4
snare:     .skip BEAT*4
hats:      .skip BEAT*4
crash:     .skip 4*BEAT*4
echo:      .skip 3*STEP*8
room:      .skip 5621*8

.section .rodata
.balign 8
note0:   .double 731558.1033617         # MIDI 0 in cycles/sample * 2^32
ratio12: .double 1.0594630943592953
norm_s:  .float 0.00006103515625
norm_w:  .float 0.000000476837158203125 # 1 / (128 * 16384)
norm_v:  .float 0.00390625
one:     .float 1.0
# Fourier coefficients /128. 16 partials leave room for the high notes.
harmonics:
 .byte 68,29,18,14,9,8,7,6,5,4,3,2,2,2,1,1   # strings
 .byte 86,16,30,9,14,6,9,4,5,2,4,2,3,1,2,1   # pulse lead
 .byte 88,35,3,2,18,0,0,0,4,0,0,0,0,0,0,0    # glass
 .byte 79,34,19,15,12,8,6,5,4,3,2,1,0,0,0,0   # pluck
 .byte 105,30,14,7,8,4,2,1,1,0,0,0,0,0,0,0    # bass
# Detune shift, attack increment, decay factor and release slope.
# The bass uses a single coherent phase for a stable low end.
envelopes:
 .long 8
 .float 0.000140,0.999995,0.000055
 .long 9
 .float 0.0030,0.999982,0.00027
 .long 10
 .float 0.0060,0.999926,0.00010
 .long 9
 .float 0.0080,0.99977,0.00037
 .long 30
 .float 0.0070,0.999963,0.00072
.balign 16
stereo_width: .float 0.37,0.37,0,0
center_gain:  .float 0.26,0.26,0,0
.balign 16
half: .float 0.5,0.5,0.5,0.5
.section .text
synth:
 save
 # Equal temperament, calculated once in extended precision.
 xor ecx,ecx
 fld qword ptr [note0]
.tuning:
 fist dword ptr [pitches+rcx*4]
 fmul qword ptr [ratio12]
 inc ecx
 cmp ecx,128
 jb .tuning
 fstp st(0)
 xor ebx,ebx
.waveform:
 mov eax,[sines+rbx*4]
 cvtsi2ss xmm0,eax
 mulss xmm0,[norm_s]
 movss [sin_f+rbx*4],xmm0
 xor esi,esi
.instrument:
 mov edx,ebx
 xor eax,eax
 xor ecx,ecx
.partial:
 movsx edi,byte ptr [harmonics+rsi+rcx]
 imul edi,[sines+rdx*4]
 add eax,edi
 add edx,ebx
 and edx,4095
 inc ecx
 cmp ecx,16
 jb .partial
 cvtsi2ss xmm0,eax
 mulss xmm0,[norm_w]
 imul eax,esi,4096/16
 add eax,ebx
 movss [waves+rax*4],xmm0
 add esi,16
 cmp esi,16*5
 jb .instrument
 inc ebx
 cmp ebx,4096
 jb .waveform
 call make_drums
 call harmony
 call fold_tail
 call effects
 call bassline
 call percussion
 call fold_tail
 call master
 restore
 ret

# Add one voice. edi sample offset, esi MIDI pitch, edx duration incl.
# the release, ecx instrument, r8d level. Three phase accumulators in
# unison. The outer two are hard panned. The center carries the melody.
note:
 save
 lea rdi,[bus+rdi*8]
 mov r9d,[pitches+rsi*4]
 mov esi,ecx
 shl esi,14
 add esi,offset waves
 shl ecx,4
 movss xmm9,[envelopes+rcx+4]
 movss xmm10,[envelopes+rcx+8]
 movss xmm11,[envelopes+rcx+12]
 pxor xmm8,xmm8
 movss xmm12,[one]
 cvtsi2ss xmm13,r8d
 mulss xmm13,[norm_v]
 mov ecx,[envelopes+rcx]
 mov ebp,r9d
 shr ebp,cl
 xor eax,eax
 xor ebx,ebx
 xor ecx,ecx
 xor r14d,r14d
 xor r15d,r15d
 cmp esi,offset waves+16384
 jne .noslide
 mov r15d,507800                  # 5.67 Hz vibrato
.noslide:
 movaps xmm14,[stereo_width]
 movaps xmm15,[center_gain]
.voice:
 mov r10d,eax
 shr r10d,20
 mov r11d,ebx
 shr r11d,20
 mov r12d,ecx
 shr r12d,20
 movss xmm0,[rsi+r10*4]
 unpcklps xmm0,xmm0
 movss xmm1,[rsi+r11*4]
 movss xmm2,[rsi+r12*4]
 unpcklps xmm1,xmm2
 mulps xmm0,xmm15
 mulps xmm1,xmm14
 addps xmm0,xmm1
 # Attack and release are linear. The decay continues through both.
 addss xmm8,xmm9
 minss xmm8,xmm12
 cvtsi2ss xmm3,edx
 mulss xmm3,xmm11
 minss xmm3,xmm8
 mulss xmm3,xmm13
 mulss xmm13,xmm10
 unpcklps xmm3,xmm3
 mulps xmm0,xmm3
 movq xmm1,[rdi]
 addps xmm0,xmm1
 movq [rdi],xmm0
 add edi,8
 mov r13d,r9d
 test r15d,r15d
 jz .constant_pitch
 add r14d,r15d
 mov r10d,r14d
 shr r10d,20
 mov r11d,r9d
 shr r11d,12
 imul r11d,[sines+r10*4]
 sar r11d,11
 add r13d,r11d
.constant_pitch:
 add eax,r13d
 add ebx,r13d
 add ecx,r13d
 sub ebx,ebp
 add ecx,ebp
 dec edx
 jnz .voice
 restore
 ret

# Sequencer passes share the same position registers.
.macro row_info
 mov r15d,r12d
 and r15d,15
 mov r13d,r12d
 shr r13d,4
 mov r14d,r13d
 shr r14d,3
 movzx ebx,byte ptr [chords+r13]
 lea ebx,[chord_bank+rbx*8]
 imul ebp,r12d,STEP
.endm
.macro advance_to dest
 inc r12d
 cmp r12d,NROWS
 jb \dest
.endm

harmony:
 xor r12d,r12d
.tracker:
 row_info
 test r15d,r15d
 jnz .arps
 mov r10d,1
.pad:
 mov edi,ebp
 movzx esi,byte ptr [rbx+r10]
 mov edx,BEAT*4+14100
 xor ecx,ecx
 movzx r8d,byte ptr [pad_level+r14]
 push r10
 call note
 pop r10
 inc r10d
 cmp r10d,4
 jbe .pad
.arps:
 cmp r14d,3
 jne .pulse_arp
 cmp r13d,28
 jb .melody
.pulse_arp:
 movzx eax,byte ptr [arp_select+r14]
 add eax,r15d
 movzx eax,byte ptr [arp_table+rax]
 movzx esi,byte ptr [rbx+rax]
 add esi,12
 cmp r14d,2
 jne .arp_hi
 sub esi,12
.arp_hi:
 mov edi,ebp
 mov edx,STEP+1900
 mov ecx,3
 movzx r8d,byte ptr [arp_level+r14]
 test r15d,3
 jnz .soft_arp
 add r8d,6
.soft_arp:
 call note
.melody:
 movzx eax,byte ptr [melody+r13]
 shl eax,4
 lea eax,[phrases+rax+r15]
 movzx esi,byte ptr [rax]
 cmp esi,2
 jb .row_next
 mov ecx,r15d
 mov edx,STEP
.hold:
 inc ecx
 cmp ecx,16
 jae .hold_done
 inc eax
 cmp byte ptr [rax],1
 jne .hold_done
 add edx,STEP
 jmp .hold
.hold_done:
 mov edi,ebp
 movzx ecx,byte ptr [lead_select+r14]
 movzx r8d,byte ptr [lead_level+r14]
 add edx,2400
 cmp r14d,3
 jne .not_bell
 add edx,18500
.not_bell:
 cmp r14d,5
 jne .solo
 # A quieter octave doubles the hook on the last lap.
 push rsi
 push rdx
 call note
 pop rdx
 pop rsi
 mov edi,ebp
 sub esi,12
 mov ecx,1
 mov r8d,24
.solo:
 call note
.row_next:
 advance_to .tracker
 ret

bassline:
 xor r12d,r12d
.bassrow:
 row_info
 cmp r13d,2
 jb .bassnext
 cmp r13d,24
 jb .bplay
 cmp r13d,28
 jb .bassnext
.bplay:
 movzx eax,byte ptr [bass_select+r14]
 add eax,r15d
 movsx esi,byte ptr [bass_table+rax]
 test esi,esi
 js .bassnext
 movzx eax,byte ptr [rbx]
 add esi,eax
 mov ecx,4
 mov edi,ebp
 mov edx,STEP*2-560
 mov r8d,72
 cmp r14d,2
 je .fastbass
 cmp r14d,3
 je .slowbass
 cmp r14d,4
 je .slowbass
 cmp r15d,8
 jb .bass_note
 cmp r15d,9
 ja .bass_note
.fastbass:
 mov edx,STEP-100
 jmp .bass_note
.slowbass:
 add edx,STEP
.bass_note:
 call note
.bassnext:
 advance_to .bassrow
 ret

# Fold released notes across the loop instead of abruptly cutting them.
fold_tail:
 mov esi,offset bus+LENGTH*8
 mov edi,offset bus
 mov ecx,TAIL/2
 pxor xmm1,xmm1
.fold:
 movaps xmm0,[rsi]
 addps xmm0,[rdi]
 movaps [rdi],xmm0
 movaps [rsi],xmm1
 add edi,16
 add esi,16
 dec ecx
 jnz .fold
 ret

.section .rodata
.balign 16
feedback: .float 0.36,0.32,0.0,0.0
preverb: .float 0.33,0.34,0.0,0.0
revmix: .float 0.15,0.15,0.0,0.0
.section .text
effects:
 # Pre-roll the last two seconds through the delay lines. The first
 # downbeat already contains the echoes that the next loop would hear.
 mov esi,offset bus+(LENGTH-96000)*8
 mov edx,96000
 xor ebx,ebx
 xor ebp,ebp
 xor r12d,r12d
 pxor xmm5,xmm5
.fxloop:
 movq xmm0,[rsi]
 # Offset one channel by 11.8 milliseconds.
 lea eax,[rbx+567]
 cmp eax,3*STEP
 jb .early
 sub eax,3*STEP
.early:
 movss xmm1,[echo+rbx*8]
 movss xmm4,[echo+rax*8+4]
 unpcklps xmm1,xmm4
 movq xmm2,[room+rbp*8]
 shufps xmm1,xmm1,0xe1
 mulps xmm1,[feedback]
 addps xmm0,xmm1
 movq [echo+rbx*8],xmm0
 # Filter high end on each short feedback pass.
 movaps xmm3,xmm2
 mulps xmm3,[preverb]
 addps xmm3,xmm0
 addps xmm5,xmm3
 mulps xmm5,[half]
 movq [room+rbp*8],xmm5
 mulps xmm2,[revmix]
 addps xmm0,xmm2
 test r12d,r12d
 jz .fxnext
 movq [rsi],xmm0
.fxnext:
 add esi,8
 inc ebx
 cmp ebx,3*STEP
 jb .fxmore
 xor ebx,ebx
.fxmore:
 inc ebp
 cmp ebp,5621
 jb .fxstep
 xor ebp,ebp
.fxstep:
 dec edx
 jnz .fxloop
 test r12d,r12d
 jnz .fxend
 inc r12d
 mov esi,offset bus
 mov edx,LENGTH
 jmp .fxloop
.fxend:
 ret

.section .rodata
k_start: .float 18100000.0
k_decay: .float 0.999823
k_drop: .float 0.99792
s_decay: .float 0.99977
sn_hi: .float 0.51
sn_lo: .float 0.14
s_mix: .float 0.55
s_body: .float 0.485
click_decay: .float 0.988
h_decay: .float 0.99968
c_decay: .float 0.999932
noise_scale: .float 4.65661287308e-10
tail_scale: .float 0.001953125
hit_attack: .float 0.03125
pump_fall: .float 0.00890625
pump_rate: .float 0.000057
.section .text
make_drums:
 mov ebp,0x82934af
 xor r12d,r12d
 xor r13d,r13d
 movss xmm8,[one]
 movss xmm9,xmm8
 movss xmm10,xmm8
 movss xmm11,[k_start]
 pxor xmm12,xmm12
 pxor xmm13,xmm13
 pxor xmm7,xmm7
 movss xmm14,xmm8
 movss xmm15,[s_mix]
 xor ebx,ebx
.drum_loop:
 imul ebp,ebp,1664525
 add ebp,1013904223
 cvtsi2ss xmm1,ebp
 mulss xmm1,[noise_scale]
 movaps xmm0,xmm1
 subss xmm0,xmm12
 movaps xmm12,xmm1
 mulss xmm0,[half]
 movaps xmm2,xmm0
 mulss xmm2,xmm14
 movss [crash+rbx*4],xmm2
 mulss xmm14,[c_decay]
 cmp ebx,BEAT
 jae .drum_next
 movaps xmm2,xmm0
 mulss xmm2,xmm10
 movss [hats+rbx*4],xmm2
 mulss xmm10,[h_decay]
 # A resonating body under mid-band filtered noise.
 movaps xmm2,xmm1
 subss xmm2,xmm13
 mulss xmm2,[sn_hi]
 addss xmm13,xmm2
 subss xmm1,xmm7
 mulss xmm1,[sn_lo]
 addss xmm7,xmm1
 mov eax,r13d
 shr eax,20
 movss xmm2,[sin_f+rax*4]
 mulss xmm2,[s_body]
 addss xmm2,xmm13
 subss xmm2,xmm7
 mulss xmm2,xmm9
 movss [snare+rbx*4],xmm2
 mulss xmm9,[s_decay]
 cvtss2si edx,xmm11
 mov ecx,edx
 shr ecx,2
 lea r13d,[r13+rcx+15658735]
 # Fast pitch fall into a 49 Hz sine plus a short noise click.
 mov eax,r12d
 shr eax,20
 movss xmm2,[sin_f+rax*4]
 mulss xmm0,xmm15
 addss xmm2,xmm0
 mulss xmm2,xmm8
 movss [kick+rbx*4],xmm2
 mulss xmm8,[k_decay]
 mulss xmm11,[k_drop]
 mulss xmm15,[click_decay]
 lea r12d,[r12+rdx+4384446]
.drum_next:
 inc ebx
 cmp ebx,BEAT*4
 jb .drum_loop
 ret

# Mix a generated percussion hit with level ecx and signed pan r8d.
hit:
 lea edi,[bus+rdi*8]
 mov eax,ecx
 sub eax,r8d
 add ecx,r8d
 cvtsi2ss xmm4,eax
 cvtsi2ss xmm5,ecx
 mulss xmm4,[norm_v]
 mulss xmm5,[norm_v]
 unpcklps xmm4,xmm5
 pxor xmm2,xmm2
.hit_mix:
 movss xmm0,[rsi]
 cmp edx,512
 jae .no_tail
 cvtsi2ss xmm1,edx
 mulss xmm1,[tail_scale]
 mulss xmm0,xmm1
.no_tail:
 mulss xmm0,xmm2
 addss xmm2,[hit_attack]
 minss xmm2,[one]
 unpcklps xmm0,xmm0
 mulps xmm0,xmm4
 movq xmm1,[rdi]
 addps xmm1,xmm0
 movq [rdi],xmm1
 add edi,8
 add esi,4
 dec edx
 jnz .hit_mix
 ret

percussion:
 xor r12d,r12d
.drumrow:
 row_info
 mov eax,r13d
 and eax,7
 jnz .bd
 test r15d,r15d
 jnz .bd
 mov edi,ebp
 mov esi,offset crash
 mov edx,BEAT*4
 mov ecx,47
 mov r8d,8
 call hit
.bd:
 cmp r13d,24
 jb .normalbd
 cmp r13d,28
 jb .drumnext
.normalbd:
 movzx eax,word ptr [kick_pattern+r14*2]
 bt eax,r15d
 jnc .sd
 cmp r13d,47
 jne .duck
 cmp r15d,12
 jae .drumnext
.duck:
 lea edi,[bus+rbp*8]
 movss xmm0,[one]
 mov ecx,64
.pump_down:
 movq xmm1,[rdi]
 movaps xmm2,xmm0
 unpcklps xmm2,xmm2
 mulps xmm1,xmm2
 movq [rdi],xmm1
 subss xmm0,[pump_fall]
 add edi,8
 dec ecx
 jnz .pump_down
 mov ecx,10000
.pump:
 movq xmm1,[rdi]
 movaps xmm2,xmm0
 unpcklps xmm2,xmm2
 mulps xmm1,xmm2
 movq [rdi],xmm1
 addss xmm0,[pump_rate]
 add edi,8
 dec ecx
 jnz .pump
 mov edi,ebp
 mov esi,offset kick
 mov edx,BEAT
 mov ecx,140
 xor r8d,r8d
 call hit
.sd:
 cmp r13d,2
 jb .hh
 mov eax,r13d
 and eax,7
 cmp eax,7
 jne .backbeat
 cmp r15d,10
 jb .backbeat
 mov ecx,r15d
 and ecx,1
 imul ecx,ecx,-34
 add ecx,77
 jmp .sn
.backbeat:
 mov eax,r15d
 and eax,7
 cmp eax,4
 jne .hh
 mov ecx,110
.sn:
 lea edi,[rbp+80]
 mov esi,offset snare
 mov edx,BEAT
 mov r8d,3
 call hit
 lea edi,[rbp+731]
 mov esi,offset snare
 mov edx,BEAT/2
 mov ecx,46
 mov r8d,-24
 call hit
 lea edi,[rbp+1423]
 mov esi,offset snare+91*4
 mov edx,BEAT/2
 mov ecx,32
 mov r8d,19
 call hit
 lea edi,[rbp+2973]
 mov esi,offset snare+638*4
 mov edx,BEAT/2
 mov ecx,18
 mov r8d,6
 call hit
.hh:
 cmp r13d,47
 jne .hat_play
 cmp r15d,12
 jae .drumnext
.hat_play:
 mov edi,ebp
 mov esi,offset hats
 mov edx,STEP/2
 mov ecx,16
 mov r8d,5
 test r15d,1
 jnz .ghost
 mov ecx,25
 mov r8d,-5
 test r15d,2
 jz .hat_note
 mov edx,STEP*2
 mov ecx,33
 mov r8d,8
 jmp .hat_note
.ghost:
 cmp r14d,1
 jb .drumnext
 add edi,290
.hat_note:
 call hit
.drumnext:
 advance_to .drumrow
 ret

# Symmetric soft saturation and quantization. No hard clipping.
.section .rodata
.balign 16
gain:   .float 1.34,1.34,1.34,1.34
unity:  .float 1,1,1,1
level:  .float 31000,31000,31000,31000
.section .text
master:
 mov esi,offset bus
 mov edi,offset song
 mov ecx,LENGTH/2
.mixdown:
 movaps xmm0,[rsi]
 mulps xmm0,[gain]
 movaps xmm1,xmm0
 mulps xmm1,xmm1
 addps xmm1,[unity]
 sqrtps xmm1,xmm1
 divps xmm0,xmm1
 mulps xmm0,[level]
 cvtps2dq xmm0,xmm0
 packssdw xmm0,xmm0
 movq [rdi],xmm0
 add esi,16
 add edi,8
 dec ecx
 jnz .mixdown
 ret
