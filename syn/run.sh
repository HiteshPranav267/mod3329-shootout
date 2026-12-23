#!/bin/sh
# Runs the sweep in the LibreLane image. From Git Bash on Windows, in the project folder:
#   sh syn/run.sh
# The Docker volume ece-pdk holds SKY130 as installed by ciel.
export MSYS_NO_PATHCONV=1
HERE=$(pwd -W 2>/dev/null || pwd)
docker run --rm --memory 2g --cpus 3 -v ece-pdk:/pdk -v "$HERE:/work" \
  ghcr.io/librelane/librelane:3.0.19 bash /work/syn/sweep.sh
