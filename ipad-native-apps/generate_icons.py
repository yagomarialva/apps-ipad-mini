#!/usr/bin/env python3
import os, struct, zlib

APPS = {
    "Hestia":        ((0xFF, 0x6B, 0x6B), "checklist"),
    "Minerva":       ((0x23, 0x2F, 0x3E), "book"),
    "Ares":          ((0x0B, 0x0C, 0x14), "spotify"),
    "CineVault":     ((0x0A, 0x0A, 0x0F), "cinema"),
    "MrScrapper":    ((0x0A, 0x0A, 0x0F), "youtube"),
    "ServerMonitor": ((0x0F, 0x17, 0x2A), "monitor"),
    "Dioniso":       ((0x14, 0x14, 0x14), "dioniso"),
}

SIZES = {
    "Icon-76.png": 76,
    "Icon-76@2x.png": 152,
    "Icon-60@2x.png": 120,
}

def draw_pixel(kind, nx, ny, rgb):
    # nx, ny in [-1, 1]
    r0, g0, b0 = rgb
    t = (ny + 1.0) * 0.5
    r = max(0, min(255, int(r0 * (1.08 - 0.16 * t))))
    g = max(0, min(255, int(g0 * (1.08 - 0.16 * t))))
    b = max(0, min(255, int(b0 * (1.08 - 0.16 * t))))

    if kind == "checklist":
        for row_y in (-0.36, 0.0, 0.36):
            if abs(ny - row_y) < 0.08 and -0.22 <= nx <= 0.55:
                return (255, 255, 255)
            if ((nx + 0.42)**2 + (ny - row_y)**2) ** 0.5 < 0.10:
                return (255, 255, 255)
    elif kind == "book":
        if abs(nx) < 0.56 and abs(ny) < 0.42:
            if abs(nx) < 0.04:
                return (r, g, b)
            if abs(ny) < 0.36 and abs(nx) > 0.07:
                return (255, 255, 255)
    elif kind == "spotify":
        d = (nx*nx + ny*ny) ** 0.5
        if d < 0.62:
            r, g, b = (0xFF, 0x12, 0x7C)
            for arc_y in (-0.18, 0.02, 0.22):
                if abs(ny - (arc_y + 0.18 * nx * nx)) < 0.065 and abs(nx) < (0.36 - arc_y * 0.25):
                    return (0x0B, 0x0C, 0x14)
    elif kind == "cinema":
        if -0.35 <= nx <= 0.45 and abs(ny) <= 0.48 * (1.0 - (nx + 0.35) / 0.85):
            return (0xE5, 0x09, 0x14)
    elif kind == "youtube":
        if abs(nx) < 0.62 and abs(ny) < 0.44:
            if -0.18 <= nx <= 0.24 and abs(ny) <= 0.24 * (1.0 - (nx + 0.18) / 0.44):
                return (0x0A, 0x0A, 0x0F)
            return (0x7C, 0x3A, 0xED)
    elif kind == "monitor":
        # Cyan pulse / bar chart on dark slate
        if abs(ny - 0.15) < 0.35 and abs(nx + 0.35) < 0.10:
            return (0x06, 0xB6, 0xD4)
        if abs(ny) < 0.50 and abs(nx) < 0.10:
            return (0x10, 0xB9, 0x81)
        if abs(ny - 0.08) < 0.42 and abs(nx - 0.35) < 0.10:
            return (0x06, 0xB6, 0xD4)
    elif kind == "dioniso":
        # Bold crimson D / cinema emblem on #141414
        if abs(ny) < 0.54 and -0.40 <= nx <= 0.40:
            if nx <= -0.18:
                return (0xE5, 0x09, 0x14)
            d = ((nx + 0.18)**2 + (ny * 1.1)**2) ** 0.5
            if 0.34 <= d <= 0.56:
                return (0xE5, 0x09, 0x14)
    return (r, g, b)

def write_png(path, w, h, rgb, kind):
    rows = []
    for y in range(h):
        ny = (y / float(h - 1)) * 2.0 - 1.0
        row = bytearray([0])
        for x in range(w):
            nx = (x / float(w - 1)) * 2.0 - 1.0
            row.extend(draw_pixel(kind, nx, ny, rgb))
        rows.append(bytes(row))
    raw = b"".join(rows)

    def chunk(tag, data):
        return struct.pack(">I", len(data)) + tag + data + struct.pack(">I", zlib.crc32(tag + data) & 0xffffffff)

    png = b"\x89PNG\r\n\x1a\n"
    png += chunk(b"IHDR", struct.pack(">IIBBBBB", w, h, 8, 2, 0, 0, 0))
    png += chunk(b"IDAT", zlib.compress(raw, 9))
    png += chunk(b"IEND", b"")
    with open(path, "wb") as f:
        f.write(png)

base = os.path.dirname(os.path.abspath(__file__))
for app, (rgb, kind) in APPS.items():
    out_dir = os.path.join(base, "Icons", app)
    os.makedirs(out_dir, exist_ok=True)
    for fname, sz in SIZES.items():
        write_png(os.path.join(out_dir, fname), sz, sz, rgb, kind)
print("Generated 2016-style icons for:", ", ".join(APPS.keys()))
