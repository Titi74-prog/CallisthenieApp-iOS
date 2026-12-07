# Génère l'icône 1024×1024 de l'appli (Python 3 seul, sans dépendance).
import math, struct, zlib, os

W = 1024
TOP, BOT = (92, 107, 192), (126, 87, 194)

def seg(px, py, ax, ay, bx, by):
    dx, dy = bx - ax, by - ay
    t = max(0.0, min(1.0, ((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy)))
    return math.hypot(px - (ax + t * dx), py - (ay + t * dy))

def blanc(x, y):
    if 170 <= x <= 854 and 250 <= y <= 300: return True                 # barre
    if (200 <= x <= 240 or 784 <= x <= 824) and 300 <= y <= 420: return True
    if math.hypot(x - 512, y - 390) <= 60: return True                  # tête
    if seg(x, y, 400, 300, 470, 470) <= 23: return True                 # bras
    if seg(x, y, 624, 300, 554, 470) <= 23: return True
    if seg(x, y, 512, 500, 512, 650) <= 60: return True                 # tronc
    if seg(x, y, 480, 690, 450, 860) <= 28: return True                 # jambes
    if seg(x, y, 544, 690, 574, 860) <= 28: return True
    return False

rows = []
for y in range(W):
    t = y / W
    fond = bytes(int(a + (b - a) * t) for a, b in zip(TOP, BOT))
    row = bytearray(b"\x00")
    for x in range(W):
        row += b"\xff\xff\xff" if (200 <= y <= 880 and 160 <= x <= 864 and blanc(x, y)) else fond
    rows.append(bytes(row))

def chunk(tag, data):
    return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

png = (b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", W, W, 8, 2, 0, 0, 0))
       + chunk(b"IDAT", zlib.compress(b"".join(rows), 9)) + chunk(b"IEND", b""))
out = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                   "Callisthenie/Assets.xcassets/AppIcon.appiconset/icon-1024.png")
with open(out, "wb") as f:
    f.write(png)
print("Icône générée :", out)
