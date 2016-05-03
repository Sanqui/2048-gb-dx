#!/bin/python3
from sys import argv

home = False
size = -1

for line in open(argv[1]):
    line = line.strip()
    if line.endswith(":"):
        if line.startswith("ROM Bank #0"):
            home = True
        else:
            home = False
    if home:
        if line.startswith("SECTION"):
            start, end = (int(x[1:], 16) for x in line.strip().split(' ')[1].split('-'))
            if size <= end:
                size = end

print("ROM size: ${:04x} ({:}%)".format(size, round(size/0x8000 * 100, 1)))
