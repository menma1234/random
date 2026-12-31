#!/usr/bin/env bash

set -x

for file in "$@"
do
    ffmpeg -i "$file" -c:a copy -bsf:a aac_adtstoasc "${file%.*}".m4a
done
