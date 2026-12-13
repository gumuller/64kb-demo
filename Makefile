# Binutils only. The SDL2 library is the sole dynamic dependency.
AS      ?= as
LD      ?= ld
ELF      = afterglow
ASFLAGS  = --64 -march=generic64 --fatal-warnings
LDFLAGS  = -m elf_x86_64 -z noexecstack -z noseparate-code --build-id=none \
           --dynamic-linker /lib64/ld-linux-x86-64.so.2
SOURCES := $(sort $(wildcard src/*.s))
RELEASE  = dist/afterglow-64k.tar.xz
FILES    = $(ELF) Play.sh Makefile FILE_ID.DIZ AFTERGLOW.NFO README.md \
           tests/check.py $(SOURCES)

.PHONY: all clean run size debug preview check pack
.DELETE_ON_ERROR:
all: size

build dist:
	mkdir -p $@

build/intro.o: $(SOURCES) Makefile | build
	$(AS) $(ASFLAGS) -g -o $@ src/main.s

$(ELF): build/intro.o
	$(LD) $(LDFLAGS) -s -o $@ $< -l:libSDL2-2.0.so.0

size: $(ELF)
	@bytes=$$(wc -c < $(ELF)); echo "$(ELF)  $$bytes / 64000 bytes"; test "$$bytes" -le 64000

debug: build/intro.o
	$(LD) $(LDFLAGS) -o build/intro-gdb $< -l:libSDL2-2.0.so.0

run: size
	./$(ELF)

check: size
	python3 tests/check.py

pack: size $(RELEASE)
	@bytes=$$(wc -c < $(RELEASE)); echo "$(RELEASE)  $$bytes / 64000 bytes"; test "$$bytes" -le 64000

$(RELEASE): $(FILES) | dist
	XZ_OPT=-6e tar --owner=0 --group=0 --numeric-owner --mtime='@0' \
	    --transform='s,^,Afterglow/,' -cJf $@ $(FILES)

preview: size dist/afterglow.mp4 dist/title.png

dist/title.png: $(ELF) | dist
	./$(ELF) --frame 0 | ffmpeg -y -v error -f rawvideo -video_size 640x360 \
	    -pixel_format bgr0 -i - -vf scale=1280:720:flags=neighbor -frames:v 1 $@

dist/afterglow.mp4: $(ELF) | build dist
	./$(ELF) --audio > build/score.pcm
	./$(ELF) --video | ffmpeg -y -v warning -f rawvideo -video_size 640x360 \
	    -pixel_format bgr0 -framerate 60 -i - -f s16le -ar 48000 -ac 2 -i build/score.pcm \
	    -vf scale=1280:720:flags=neighbor:out_color_matrix=bt709:out_range=tv,format=yuv420p \
	    -colorspace bt709 -color_trc bt709 -color_primaries bt709 -c:v libx264 \
	    -crf 17 -preset medium -threads 5 -c:a aac -b:a 256k -movflags +faststart \
	    -metadata title="VORTEX / Afterglow" $@
	rm -f build/score.pcm

clean:
	rm -f build/intro.o build/intro-gdb build/score.pcm $(ELF)
