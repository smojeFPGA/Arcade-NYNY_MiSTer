"""Builds the simulation ROM images from the MAME zips. usage: mkrom.py zipdir outdir"""
import sys, zipfile, zlib, os
SETS = {
 'nyny': ['a2b76eca','ef2d4dae','2734c229','bd94087f','248b22c4','8c073052','d49d7429','19ddb6c3','a359c6f1','a72a70fa','650450fc'],
 'warcadia': ['7b7e8f27','81d9e172','2c5feb05','66fcbd7f','b2320e20','27b79cc0','be77a477','38569b25','a359c6f1','a72a70fa','208f4488'],
}
src, out = sys.argv[1:3]
crc = {}
for z in ('nyny.zip', 'warcadia.zip'):
    with zipfile.ZipFile(os.path.join(src, z)) as f:
        for n in f.namelist():
            d = f.read(n); crc['%08x' % zlib.crc32(d)] = d
for s, l in SETS.items():
    b = b''.join(crc[c] for c in l); assert len(b) == 0x5800
    open(os.path.join(out, s + '.bin'), 'wb').write(b)
