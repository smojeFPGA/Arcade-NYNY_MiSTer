"""ppm2png.py out.png a.ppm [b.ppm ...]: contact sheet, frames rotated 90 degrees counter-clockwise (ROT270)"""
import sys, zlib, struct
def load(p):
    b = open(p,'rb').read(); h, r = b.split(b'\n',1); _, w, hh, _ = h.split(); return int(w), int(hh), r
im = []
for p in sys.argv[2:]:
    w, h, d = load(p)
    im.append((h, w, [b''.join(d[(y*w+(w-1-ry))*3:][:3] for y in range(h)) for ry in range(w)]))
cols = 5; rows = []
for i in range(0, len(im), cols):
    g = im[i:i+cols]; H = max(x[1] for x in g)
    for y in range(H):
        l = b''.join((x[2][y] if y < x[1] else bytes(x[0]*3)) + b'\x60\x60\x60'*4 for x in g); rows.append(l)
    rows += [b'\x60\x60\x60'*(len(rows[-1])//3)]*4
W = max(len(r) for r in rows)//3
raw = b''.join(b'\0' + r.ljust(W*3, b'\x60') for r in rows)
ch = lambda t, d: struct.pack('>I', len(d)) + t + d + struct.pack('>I', zlib.crc32(t+d))
open(sys.argv[1],'wb').write(b'\x89PNG\r\n\x1a\n'+ch(b'IHDR',struct.pack('>IIBBBBB',W,len(rows),8,2,0,0,0))+ch(b'IDAT',zlib.compress(raw))+ch(b'IEND',b''))
