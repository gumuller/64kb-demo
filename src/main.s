.intel_syntax noprefix
# AFTERGLOW / VORTEX
# x86-64 Linux. One translation unit, no C runtime, flat static working storage.
# Internal calls preserve rbx, rbp, r12..r15 and use integer arguments in
# edi, esi, edx, ecx, r8d, r9d. Only the player below makes library calls.
.equ W, 640
.equ H, 360
.equ PITCH, 4*W
.equ PIXELS, W*H
.equ BEAT, 22500                   # 48000 Hz, 128 BPM
.equ ACT, 32*BEAT
.equ PARTS, 6
.equ LENGTH, PARTS*ACT
.equ FRAMES, LENGTH/800
.equ BAR_TICKS, 4096               # one turn of the sine table
.equ TICKS, 32768
.equ SDL_INIT_AUDIO, 0x10
.equ SDL_INIT_VIDEO, 0x20

.macro save
 push rbx
 push rbp
 push r12
 push r13
 push r14
 push r15
.endm
.macro restore
 pop r15
 pop r14
 pop r13
 pop r12
 pop rbp
 pop rbx
.endm

.section .bss
.balign 64
frame:      .skip PIXELS*4+80*PITCH   # offscreen rows for the scroll exit
scroll_px:  .skip 4
tick:       .skip 4
part:       .skip 4
age:        .skip 4
pulse:      .skip 4
position:   .skip 4
cursor:     .skip 4
ended:      .skip 4
paused:     .skip 4
muted:      .skip 4
once:       .skip 4
full:       .skip 4
noaudio:    .skip 4
export:     .skip 4
firstframe: .skip 4
device:     .skip 4
.balign 8
window:     .skip 8
renderer:   .skip 8
texture:    .skip 8
epoch:      .skip 8
lastframe:  .skip 8
audiotime:  .skip 8
clean:      .skip 4
resync:     .skip 4
event:      .skip 128

.section .rodata
name: .asciz "VORTEX  /  Afterglow     *     64K"
usage: .ascii "AFTERGLOW  /  64K  /  x86-64\n"
       .ascii "  ./afterglow [--fullscreen] [--once] [--mute] [--silent]\n"
       .ascii "  Space pause   F fullscreen   M mute   C CRT   1-6 or arrows jump   Esc quit\n"
       .ascii "  --frame N   one 640x360 BGR0 frame, N = 0..5399 at 60 fps\n"
       .ascii "  --video     entire loop as 640x360 BGR0 at 60 fps\n"
       .ascii "  --audio     entire loop as stereo 48 kHz signed 16-bit LE\n"
       .ascii "  Raw media goes to stdout. See README.md for preview commands.\n"
.equ HELP_LEN, .-usage
silentwarn: .ascii "Afterglow: audio unavailable. Using the system clock.\n"
.equ WARN_LEN, .-silentwarn
newline: .byte 10
.balign 8
# SDL_AudioSpec, exact stereo format. SDL handles conversion to the hardware.
want: .long 48000
      .short 0x8010
      .byte 2,0
      .short 256,0
      .long 0
      .quad audio_callback,0
options:
 .asciz "--fullscreen"
 .asciz "--once"
 .asciz "--mute"
 .asciz "--silent"
 .asciz "--audio"
 .asciz "--video"
 .asciz "--frame"
 .asciz "--help"
 .asciz "-h"
 .byte 0

.section .text
.global _start
_start:
 mov r12, [rsp]
 lea r13, [rsp+16]
.args:
 dec r12d
 jz .ready
 mov esi, offset options
 xor ebx, ebx
.option:
 inc ebx
 mov rdi, [r13]
.match:
 lodsb
 cmp al,[rdi]
 jne .skipopt
 inc rdi
 test al,al
 jnz .match
 add r13,8
 cmp ebx,4
 ja .raw
 mov edx, dword ptr [flags+rbx*4-4]
 mov dword ptr [rdx],1
 jmp .args
.skipopt:
 test al,al
 jz .nextopt
 lodsb
 jmp .skipopt
.nextopt:
 cmp byte ptr [rsi],0
 jne .option
 jmp .usage_error
.raw:
 cmp ebx,8
 jae .help
 mov [export],ebx
 cmp ebx,7
 jne .args
 dec r12d
 jz .usage_error
 mov rsi, [r13]
 add r13,8
 xor eax,eax
 cmp byte ptr [rsi],0
 je .usage_error
.number:
 movzx edx,byte ptr [rsi]
 sub edx,'0'
 cmp edx,9
 ja .usage_error
 imul eax,eax,10
 add eax,edx
 cmp eax,FRAMES
 jae .usage_error
 inc rsi
 cmp byte ptr [rsi],0
 jne .number
 mov [firstframe],eax
 jmp .args
.usage_error:
 mov ebx,2
 jmp .show_usage
.help:
 xor ebx,ebx
.show_usage:
 mov esi,offset usage
 mov edx,HELP_LEN
 mov edi,1
 test ebx,ebx
 cmovnz edi,ebx
 call write_all
 mov edi,ebx
 jmp exit
.balign 4
flags: .long full,once,muted,noaudio

.ready:
 call init_math
 cmp dword ptr [export],5
 jb .live
 ja .rawvideo
 call synth
 mov esi,offset song
 mov edx,LENGTH*4
 mov edi,1
 call write_all
 jmp success
.rawvideo:
 call init_art
 mov ebx, [firstframe]
.nextframe:
 imul eax,ebx,800
 call compose
 mov esi,offset frame
 mov edx,PIXELS*4
 mov edi,1
 call write_all
 cmp dword ptr [export],7
 je success
 inc ebx
 cmp ebx,FRAMES
 jb .nextframe
 jmp success

.live:
 mov edi,SDL_INIT_VIDEO
 call SDL_Init
 test eax,eax
 js fail
 mov edi,offset name
 mov esi,0x2fff0000
 mov edx,esi
 mov ecx,W*2
 mov r8d,H*2
 imul r9d,[full],0x1001
 or r9d,0x20
 call SDL_CreateWindow
 test rax,rax
 jz fail
 mov [window],rax
 mov rdi,rax
 mov esi,-1
 mov edx,6                      # accelerated, vsync
 call SDL_CreateRenderer
 test rax,rax
 jnz .gotrenderer
 mov rdi,[window]
 mov esi,-1
 xor edx,edx
 call SDL_CreateRenderer
 test rax,rax
 jz fail
.gotrenderer:
 mov [renderer],rax
 mov rdi,rax
 mov esi,W
 mov edx,H
 call SDL_RenderSetLogicalSize
 test eax,eax
 js fail
 mov rdi,[renderer]
 mov esi,0x16362004             # SDL_PIXELFORMAT_ARGB8888
 mov edx,1                      # streaming
 mov ecx,W
 mov r8d,H
 call SDL_CreateTexture
 test rax,rax
 jz fail
 mov [texture],rax
 mov rdi,rax
 xor esi,esi
 call SDL_SetTextureBlendMode
 test eax,eax
 js fail
 xor edi,edi
 call SDL_ShowCursor
 call init_art
 cmp dword ptr [noaudio],0
 jne .start_show
 mov edi,SDL_INIT_AUDIO
 call SDL_InitSubSystem
 test eax,eax
 js .silent
 xor edi,edi
 xor esi,esi
 mov edx,offset want
 xor ecx,ecx
 xor r8d,r8d
 call SDL_OpenAudioDevice
 test eax,eax
 jz .silent
 mov [device],eax
 call synth
 mov edi,[device]
 xor esi,esi
 call SDL_PauseAudioDevice
 jmp .start_show
.silent:
 mov edi,2
 mov esi,offset silentwarn
 mov edx,WARN_LEN
 call write_all
.start_show:
 call SDL_GetTicks64
 mov [epoch],rax
 mov [audiotime],rax
.poll:
 mov edi,offset event
 call SDL_PollEvent
 test eax,eax
 jz .play
 cmp dword ptr [event],0x100
 je .quit
 cmp dword ptr [event],0x300
 jne .poll
 cmp byte ptr [event+13],0      # no repeats
 jne .poll
 mov eax,[event+20]             # SDL_Keysym.sym
 cmp eax,27
 je .quit
 cmp eax,'q'
 je .quit
 cmp eax,'m'
 jne .notmute
 xor dword ptr [muted],1
 jmp .poll
.notmute:
 cmp eax,'c'
 jne .notcrt
 xor dword ptr [clean],1
 jmp .poll
.notcrt:
 cmp eax,'f'
 je .togglefull
 cmp eax,0x40000044             # F11
 jne .notfull
.togglefull:
 xor dword ptr [full],1
 imul esi,[full],0x1001
 mov rdi,[window]
 call SDL_SetWindowFullscreen
 jmp .poll
.notfull:
 cmp eax,' '
 je .pause
 cmp eax,'p'
 jne .seek
.pause:
 mov dword ptr [resync],1
 xor dword ptr [paused],1
 mov edi,[device]
 test edi,edi
 jz .new_epoch
 mov esi,[paused]
 call SDL_PauseAudioDevice
 jmp .poll
.seek:
 mov ebx,[part]
 cmp eax,0x4000004f             # right
 je .forward
 cmp eax,0x40000050             # left
 je .back
 sub eax,'1'
 cmp eax,PARTS
 jae .poll
 mov ebx,eax
 jmp .jump
.back:
 dec ebx
 jns .jump
 mov ebx,PARTS-1
 jmp .jump
.forward:
 inc ebx
 cmp ebx,PARTS
 jb .jump
 xor ebx,ebx
.jump:
 mov dword ptr [resync],1
 imul ebx,ebx,ACT
 mov [position],ebx
 mov edi,[device]
 test edi,edi
 jz .new_epoch
 call SDL_LockAudioDevice
 mov [cursor],ebx
 mov edi,[device]
 call SDL_UnlockAudioDevice
 jmp .poll
.new_epoch:
 mov eax,[position]
 xor edx,edx
 mov ecx,48
 div ecx
 mov ebx,eax
 call SDL_GetTicks64
 sub rax,rbx
 mov [epoch],rax
 jmp .poll
.play:
 cmp dword ptr [once],0
 je .time
 cmp dword ptr [ended],0
 je .time
 # Let the final audio block drain before destroying the device.
 cmp dword ptr [device],0
 je .quit
 mov edi,24
 call SDL_Delay
 jmp .quit
.time:
 cmp dword ptr [paused],0
 jne .present
 cmp dword ptr [device],0
 je .wall
 # The sound card is the master. Interpolate between callback blocks
 # with a monotonic clock and feed back 1/8 of the phase error each
 # frame. Ignore the interpolation after a seek or a long stall.
 call SDL_GetTicks64
 mov rdx,rax
 sub rax,[audiotime]
 mov [audiotime],rdx
 mov ecx,[cursor]
 cmp rax,120
 ja .lock_to_audio
 cmp dword ptr [resync],0
 jne .lock_to_audio
 imul eax,eax,48
 add eax,[position]
 cmp eax,LENGTH
 jb .in_loop
 sub eax,LENGTH
.in_loop:
 mov edx,ecx
 sub edx,eax
 cmp edx,LENGTH/2
 jle .smallerr
 sub edx,LENGTH
.smallerr:
 cmp edx,-LENGTH/2
 jge .smooth
 add edx,LENGTH
.smooth:
 lea esi,[rdx+4096]
 cmp esi,8192
 ja .lock_to_audio
 sar edx,3
 add eax,edx
 js .wrap_left
 cmp eax,LENGTH
 jb .stamp
 sub eax,LENGTH
 jmp .stamp
.wrap_left:
 add eax,LENGTH
 jmp .stamp
.lock_to_audio:
 mov dword ptr [resync],0
 mov eax,ecx
 jmp .stamp
.wall:
 call SDL_GetTicks64
 sub rax,[epoch]
 imul rax,rax,48
 cmp rax,LENGTH
 jb .stamp
 cmp dword ptr [once],0
 jne .quit
 xor edx,edx
 mov ecx,LENGTH
 div rcx
 mov rax,rdx
.stamp:
 mov [position],eax
.present:
 mov eax,[position]
 call compose
 mov rdi,[texture]
 xor esi,esi
 mov edx,offset frame
 mov ecx,PITCH
 call SDL_UpdateTexture
 test eax,eax
 js fail
 mov rdi,[renderer]
 call SDL_RenderClear
 mov rdi,[renderer]
 mov rsi,[texture]
 xor edx,edx
 xor ecx,ecx
 call SDL_RenderCopy
 test eax,eax
 js fail
 mov rdi,[renderer]
 call SDL_RenderPresent
 # Pace software playback too. Deadline units are thirds of a
 # millisecond, which represent 60 Hz without rounding each interval.
 call SDL_GetTicks64
 lea rdx,[rax+rax*2]
 mov rax,[lastframe]
 add rax,50
 cmp dword ptr [paused],0
 je .rate
 lea rax,[rdx+120]
.rate:
 mov [lastframe],rax
 sub rax,rdx
 cmp rax,-50
 jg .on_time
 mov [lastframe],rdx
 jmp .poll
.on_time:
 cmp eax,3
 jl .poll
 xor edx,edx
 mov ecx,3
 div ecx
 mov edi,eax
 call SDL_Delay
 jmp .poll
.quit:
 mov edi,[device]
 test edi,edi
 jz .cleanup
 call SDL_CloseAudioDevice
.cleanup:
 mov rdi,[texture]
 call SDL_DestroyTexture
 mov rdi,[renderer]
 call SDL_DestroyRenderer
 mov rdi,[window]
 call SDL_DestroyWindow
 call SDL_Quit
success:
 xor edi,edi
exit:
 mov eax,231                   # exit_group
 syscall
fail:
 call SDL_GetError
 mov rsi,rax
 xor edx,edx
.errlen:
 cmp byte ptr [rsi+rdx],0
 je .printerr
 inc edx
 jmp .errlen
.printerr:
 test edx,edx
 jz .noerr
 mov edi,2
 call write_all
.noerr:
 mov esi,offset newline
 mov edx,1
 call write_all
 call SDL_Quit
.io_error:
 mov edi,1
 jmp exit

write_all:
 mov eax,1
 syscall
 cmp eax,-4
 je write_all
 test eax,eax
 jle .io_error
 add rsi,rax
 sub edx,eax
 jnz write_all
 ret

# SDL invokes this on its mixer thread. Publish the playback position in
# samples with a single aligned store. No allocations or syscalls here.
audio_callback:
 mov rdi,rsi
 shr edx,2
 mov eax,[cursor]
 cmp dword ptr [ended],0
 jne .drain
.copy:
 mov ecx,LENGTH
 sub ecx,eax
 cmp ecx,edx
 cmova ecx,edx
 sub edx,ecx
 lea rsi,[song+rax*4]
 add eax,ecx
 cmp dword ptr [muted],0
 jne .zeros
 rep movsd
 jmp .copied
.zeros:
 mov r8d,eax
 xor eax,eax
 rep stosd
 mov eax,r8d
.copied:
 cmp eax,LENGTH
 jb .publish
 cmp dword ptr [once],0
 je .loop_audio
 mov dword ptr [ended],1
.drain:
 mov ecx,edx
 xor eax,eax
 rep stosd
 ret
.loop_audio:
 xor eax,eax
 test edx,edx
 jnz .copy
.publish:
 mov [cursor],eax
 ret

.include "src/pixels.s"
.include "src/show.s"
.include "src/music.s"
.section .note.GNU-stack,"",@progbits
