# Three successive plane rotations in signed 2.14. Reused for all the
# 3D models. A full turn is 4096 units.
.section .bss
rotation: .skip 24
.section .text
set_rotation:
 .macro set_angle reg,i
 and \reg,4095
 mov eax,[sines+\reg*4]
 mov [rotation+\i],eax
 mov eax,[cosines+\reg*4]
 mov [rotation+\i+4],eax
 .endm
 set_angle edi,0
 set_angle esi,8
 set_angle edx,16
 ret

# (eax, ecx, edx) -> rotated (x, y, z), with r8d and r9d as scratch.
rotate:
 .macro plane_rot a,b,i
 mov r8d,\a
 mov r9d,\b
 imul \a,[rotation+\i+4]
 imul \b,[rotation+\i+4]
 imul r8d,[rotation+\i]
 imul r9d,[rotation+\i]
 sub \a,r9d
 add \b,r8d
 sar \a,14
 sar \b,14
 .endm
 plane_rot eax,edx,0
 plane_rot ecx,edx,8
 plane_rot eax,ecx,16
 ret
