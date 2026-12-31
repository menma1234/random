#!/usr/bin/env python3.8

import os
import sys
import subprocess


ffmpeg = f'{os.path.dirname(__file__)}/ffmpeg'

if len(sys.argv) != 2:
    print(f'Usage: {__file__} <file>')
    sys.exit(1)

filename = sys.argv[1]

subprocess.call([ffmpeg, '-i', filename, '-c:a', 'copy', '-vn', '-f', 'adts', 'out.aac'])
assert os.path.isfile('out.aac')

with open('out.aac', 'rb') as f:
    data = f.read(3)

data = bytearray([data[0], data[1], data[2] & ~(0b1111 << 2) | (3 << 2)])

with open('out.aac', 'rb+') as f:
    f.write(data)

new_file = f'{os.path.splitext(filename)[0]}.new.m4a'
subprocess.call([ffmpeg, '-i', 'out.aac', '-c', 'copy', new_file])
assert os.path.isfile(new_file)

os.remove('out.aac')
