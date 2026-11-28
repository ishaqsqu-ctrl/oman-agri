"""Write app/assets/map/land_class_1990.png from geo/classes_001.npy.

One pixel per 0.01 degree, north up, west to east from 51.75 E, south from 26.5 N.
Gray value = class x 60: 0 none, 1 N (not suitable), 2 S2, 3 S1, 4 Oman land without a sheet."""
import sys
from pathlib import Path
import numpy as np
import cv2

ROOT = Path(__file__).parents[2]
src = np.load('geo/classes_001.npy')
lut = np.zeros(256, np.uint8); lut[2] = 1; lut[3] = 2; lut[4] = 3; lut[9] = 4
out = (lut[src] * 60).astype(np.uint8)
dst = ROOT / 'app/assets/map/land_class_1990.png'
cv2.imwrite(str(dst), out, [cv2.IMWRITE_PNG_COMPRESSION, 9])
print(dst, out.shape, dst.stat().st_size, 'bytes')
