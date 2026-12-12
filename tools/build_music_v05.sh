#!/bin/bash
# v0.5 music clean-up: run from the project root with ffmpeg on PATH. Reads the v0.4 tiers from tools/music_src/ (copied there once, never changed)
# and writes the four tiers into assets/audio/music/snowball_serenade/.
#  - the bass + drums layer ("pulse"): sub-bass rumble below 32 Hz removed, a gentle compressor so kick and bass peaks stop thumping (peaks about 8 dB lower, body about 3 dB lower)
#  - the other three layers: high-passed at 90 Hz so the low end belongs to the pulse layer only (no stacking)
#  - every layer: the last X seconds are cross-faded into the first X seconds (equal power), so the loop point is continuous. All four lose the
#    same X, so they stay exactly the same length and stay sample-locked in the AudioStreamSynchronized.
set -e
X=2.0
SRC=tools/music_src
DST=assets/audio/music/snowball_serenade
mkdir -p "$SRC"
for t in calm beat pulse lift; do
  [ -f "$SRC/tier_$t.ogg" ] || cp "$DST/tier_$t.ogg" "$SRC/tier_$t.ogg"
done
L=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$SRC/tier_calm.ogg")
for t in calm beat pulse lift; do
  case $t in
    pulse) F="highpass=f=32,acompressor=threshold=-22dB:ratio=2.4:attack=12:release=180:makeup=1,volume=2dB" ;;
    *)     F="highpass=f=90" ;;
  esac
  ffmpeg -hide_banner -loglevel error -y -i "$SRC/tier_$t.ogg" -af "$F" -ar 48000 -ac 2 "$SRC/proc_$t.wav"
  # head = first X s faded in, tail = last X s faded out, body = the middle; loop = head+tail mixed, then body
  ffmpeg -hide_banner -loglevel error -y -i "$SRC/proc_$t.wav" -filter_complex \
    "[0]atrim=0:$X,asetpts=PTS-STARTPTS,afade=t=in:d=$X:curve=qsin[h];\
     [0]atrim=$(python3 -c "print($L-$X)" 2>/dev/null || awk "BEGIN{print $L-$X}"),asetpts=PTS-STARTPTS,afade=t=out:d=$X:curve=qsin[tl];\
     [0]atrim=$X:$(awk "BEGIN{print $L-$X}"),asetpts=PTS-STARTPTS[b];\
     [h][tl]amix=inputs=2:normalize=0:duration=longest[m];\
     [m][b]concat=n=2:v=0:a=1" -c:a libvorbis -q:a 5 "$DST/tier_$t.ogg"
  rm -f "$SRC/proc_$t.wav"
done
for t in calm beat pulse lift; do ffprobe -v error -show_entries format=duration -of csv=p=0 "$DST/tier_$t.ogg"; done
