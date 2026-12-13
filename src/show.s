.include "src/geometry.s"
.include "src/sky.s"
.include "src/type.s"
.include "src/brand.s"
.include "src/terrain.s"
.include "src/flight.s"
.include "src/tunnel.s"
.include "src/metal.s"
.include "src/lagoon.s"
.include "src/particles.s"
.include "src/space.s"
.include "src/disk.s"
.include "src/boing.s"
.include "src/cuts.s"
.include "src/finish.s"

.section .rodata
acts: .long opening,launch,hyperspace,constellations_show,flyby,encore
.section .text
init_art:
 call init_type
 call init_terrain
 call init_sky
 call init_brand
 call init_tunnel
 call init_metal
 call init_lagoon
 call init_particles
 call init_space
 call init_disk
 call init_balls
 ret

# eax = absolute sample frame within one loop. No frame-to-frame state:
# random access, the live player and the offline renderer agree exactly.
compose:
 save
 imul rax,rax,1024
 xor edx,edx
 mov ecx,BEAT
 div rcx
 mov [tick],eax
 mov edx,eax
 shr edx,15
 mov [part],edx
 and eax,TICKS-1
 mov [age],eax
 and eax,1023
 mov ecx,1024
 sub ecx,eax
 imul ecx,ecx
 shr ecx,12
 mov [pulse],ecx
 mov eax,[acts+rdx*4]
 call rax
 cmp dword ptr [clean],0
 jne .plain
 call finish
.plain:
 restore
 ret

opening:
 call title_land
 mov edi,offset scroll_a
 jmp scroll

launch:
 call flight
 cmp dword ptr [age],TICKS-1536
 jb .show_return
 call outgoing
 call tunnel
 jmp iris

hyperspace:
 call tunnel
 call knot
 call polarity
 cmp dword ptr [age],TICKS-1280
 jb .show_return
 call outgoing
 call lagoon
 call mirror
 jmp collapse

constellations_show:
 call constellations
 cmp dword ptr [age],TICKS-2048
 jb .show_return
 call outgoing
 call space
 mov eax,[age]
 add eax,2048
 cos14 eax
 sar eax,7
 mov ecx,128
 sub ecx,eax
 jmp crossfade

flyby:
 call space
 call fly_disk
 cmp dword ptr [age],TICKS-1536
 jb .show_return
 call outgoing
 call finale
 jmp check_wipe

encore:
 cmp dword ptr [age],TICKS-3072
 jl finale
 call stage_floor
 call outgoing
 call opening_back
 mov edi,offset scroll_a
 call scroll
 mov eax,[age]
 add eax,3072
 add eax,eax
 xor edx,edx
 mov ecx,3
 div ecx
 cos14 eax
 sar eax,7
 mov ecx,128
 sub ecx,eax
 mov [reprise],ecx
 call crossfade
 jmp banner
.show_return:
 ret
