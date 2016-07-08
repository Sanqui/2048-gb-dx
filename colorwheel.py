#!/usr/bin/python3
from random import randint
from struct import pack
from math import atan2,  sin,pi

HUES = 256
SHADES = (0.1, 2/3, 4/3, 1.9)

def output_ppm(image, f):
    f.write("P6\n{} {}\n255\n".format(len(SHADES), HUES).encode('ascii'))
    for row in image:
        for pixel in row:
            #print(pixel)
            f.write(pack("BBB", *map(int, pixel)))

image = [[[0, 0, 0] for j in range(len(SHADES))] for i in range(HUES)]

for y in range(HUES):
    for x, shade in enumerate(SHADES):
        
        hue = y/HUES
        h = hue * 6
        #print(h)
        s = 1 - abs((h % 2) - 1)
        print (s)
        
        r,g,b = (1 if 0 <= h < 1 or 5 <= h <= 6 else
                 s if 1 <= h < 2 or 4 <= h <  5 else 0,
                 1 if 1 <= h < 2 or 2 <= h <  3 else
                 s if 0 <= h < 1 or 3 <= h <  4 else 0,
                 1 if 3 <= h < 4 or 4 <= h <  5 else
                 s if 2 <= h < 3 or 5 <= h <= 6 else 0)
        
        
        if shade < 1:
            shade = 1-shade
            color = (max(r*255 - (shade*255), 0),
                     max(g*255 - (shade*255), 0),
                     max(b*255 - (shade*255), 0))
        else:
            shade -= 1
            color = (min(shade*255+r*255, 255),
                     min(shade*255+g*255, 255),
                     min(shade*255+b*255, 255))
        
        color = [c//8 * 8 for c in color] # 32
        
        image[y][x] = color
        
        


output_ppm(image, open("colorwheel.ppm", 'wb'))
