"""Exercise the actual ELF, including every video frame. Standard library only."""
import array
import binascii
from pathlib import Path
import subprocess
import sys

app = Path(__file__).resolve().parents[1] / "afterglow"
frame_size = 640 * 360 * 4
frame_count = 90 * 60


def check(ok, error):
    if not ok:
        raise SystemExit(error)


def capture(*args):
    return subprocess.check_output([app, *args])


check(app.stat().st_size <= 64000, "Over the size limit")
check(b"--frame" in capture("--help"), "Missing help")
for value in ("-1", "", "2x", str(frame_count)):
    proc = subprocess.run([app, "--frame", value], capture_output=True)
    check(proc.returncode == 2 and not proc.stdout, "Accepted an invalid frame")

pcm = array.array("h", capture("--audio"))
if sys.byteorder != "little":
    pcm.byteswap()
check(len(pcm) == 48000 * 2 * 90, "Wrong PCM length")
check(12000 < max(map(abs, pcm)) < 32767, "Audio level out of range")
check(pcm[0::2] != pcm[1::2], "No stereo separation")
for start in range(0, len(pcm), 96000):
    check(max(pcm[start:start + 96000]) > 2000, f"Silent second at {start // 96000}")
print("Stereo mix covers 90 seconds without clipping", flush=True)

# Compare direct access with sequential rendering before, during and after
# each transition. Consume frames one by one so no raw movie is stored.
sampled = {k + n for k in range(0, frame_count, 900)
           for n in (0, 1, 120, 450, 842, 865, 891, 899)}
distinct = set()
with subprocess.Popen([app, "--video"], stdout=subprocess.PIPE) as stream:
    for n in range(frame_count):
        frame = stream.stdout.read(frame_size)
        check(len(frame) == frame_size, f"Short video read at {n}")
        distinct.add(binascii.crc32(frame))
        if n in sampled:
            check(frame == capture("--frame", str(n)), f"Seek mismatch at {n}")
            check(max(frame) > 160, f"Unexpectedly dark frame at {n}")
    check(not stream.stdout.read(1), "Too many video frames")
    check(stream.wait() == 0, "Video export failed")
check(len(distinct) == frame_count, "Duplicate frames")
print(f"{frame_count} unique frames, {len(sampled)} direct seeks match the stream")
