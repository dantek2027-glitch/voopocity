"""Generate an original pixel-city app icon without external dependencies."""
import struct, zlib, sys
N = 180
img = [[(18,29,36) for _ in range(N)] for _ in range(N)]
def rect(x,y,w,h,c):
    for yy in range(max(0,y),min(y+h,N)):
        for xx in range(max(0,x),min(x+w,N)):
            img[yy][xx]=c
rect(12,12,156,156,(47,69,74));rect(16,16,148,148,(21,32,41))
for x,bh in [(25,52),(53,83),(80,65),(106,98),(135,69)]:
    rect(x,128-bh,20,bh,(66,91,93))
    for y in range(140-bh,115,14):
        rect(x+4,y,5,5,(219,172,98));rect(x+12,y,4,5,(139,157,137))
rect(18,128,144,4,(175,193,164))
# Geometric V atop the city silhouettes.
for i in range(9):
    rect(39+i*5,34+i*7,14,12,(222,227,207))
    rect(127-i*5,34+i*7,14,12,(222,227,207))
rect(84,97,18,10,(222,227,207))
rect(143,23,10,10,(215,101,86))
def chunk(tag,data):
    return struct.pack('>I',len(data))+tag+data+struct.pack('>I',zlib.crc32(tag+data)&0xffffffff)
raw=b''.join(b'\x00'+bytes(v for pix in row for v in pix) for row in img)
png=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',N,N,8,2,0,0,0))+chunk(b'IDAT',zlib.compress(raw,9))+chunk(b'IEND',b'')
open(sys.argv[1],'wb').write(png)
