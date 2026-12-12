#!/bin/bash
# v0.6.5: smaller audio for the CrazyGames load size (the pck was 92 % audio). Run from the project root with ffmpeg on PATH.
# Originals: tools/music_src (the four music tiers) and tools/audio_src (the two wind beds); nothing here ever reads the shipped files.
#  - music tiers: 56 kbps stereo Ogg Vorbis (were about 94 kbps)
#  - wind beds: mono, 32 kHz, 32 kbps (were 128 kbps stereo 44.1 kHz: it is noise, the stereo image is not heard)
set -e
M=assets/audio/music/snowball_serenade
A=assets/audio/ambience
for t in calm beat pulse lift; do
  ffmpeg -hide_banner -loglevel error -y -i tools/music_src/tier_$t.ogg -c:a libvorbis -b:a 56k $M/tier_$t.ogg
done
for w in wind_early wind_late; do
  ffmpeg -hide_banner -loglevel error -y -i tools/audio_src/$w.ogg -ac 1 -ar 32000 -c:a libvorbis -b:a 32k $A/$w.ogg
done
for f in $M/*.ogg $A/*.ogg; do printf "%s: " "$f"; ffprobe -v error -show_entries format=duration,size -of csv=p=0 "$f"; done
