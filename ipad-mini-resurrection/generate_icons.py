import os
from PIL import Image, ImageDraw, ImageFont

BASE = "/Users/yagobentes/.gemini/antigravity/scratch/ipad-mini-resurrection"
S = 608  # 4x supersampling for crisp 152x152 icons


def make_gradient(top_rgb, bot_rgb):
    img = Image.new("RGB", (S, S), top_rgb)
    draw = ImageDraw.Draw(img)
    for y in range(S):
        t = y / (S - 1)
        r = int(top_rgb[0] * (1 - t) + bot_rgb[0] * t)
        g = int(top_rgb[1] * (1 - t) + bot_rgb[1] * t)
        b = int(top_rgb[2] * (1 - t) + bot_rgb[2] * t)
        draw.line([(0, y), (S, y)], fill=(r, g, b))
    return img


def load_font(size, bold=True):
    candidates = [
        "/System/Library/Fonts/Helvetica.ttc",
        "/System/Library/Fonts/SFNS.ttf",
        "/Library/Fonts/Arial Bold.ttf",
    ]
    for path in candidates:
        if os.path.exists(path):
            try:
                return ImageFont.truetype(path, size)
            except Exception:
                pass
    return ImageFont.load_default()


def save_icon_set(img, out_dir):
    os.makedirs(out_dir, exist_ok=True)
    for name, px in [("Icon-76@2x.png", 152), ("Icon-60@2x.png", 120), ("Icon-76.png", 76)]:
        resized = img.resize((px, px), Image.Resampling.LANCZOS)
        resized.save(os.path.join(out_dir, name), "PNG")


def draw_pocket_reader(out_dir):
    img = make_gradient((244, 236, 216), (222, 206, 174))
    d = ImageDraw.Draw(img)
    # Book cover
    d.rounded_rectangle([120, 104, 488, 504], radius=36, fill=(59, 47, 35))
    # Spine highlight
    d.rounded_rectangle([120, 104, 168, 504], radius=16, fill=(84, 67, 50))
    # Pages block
    d.rounded_rectangle([176, 132, 464, 476], radius=16, fill=(252, 248, 238))
    # Text lines
    for y in range(180, 390, 44):
        w = 420 if y != 356 else 330
        d.rounded_rectangle([208, y, w, y + 18], radius=9, fill=(140, 125, 108))
    # Red bookmark ribbon
    d.polygon([(380, 132), (432, 132), (432, 270), (406, 240), (380, 270)], fill=(192, 57, 43))
    save_icon_set(img, out_dir)


def draw_web_terminal(out_dir):
    img = make_gradient((15, 23, 42), (30, 41, 59))
    d = ImageDraw.Draw(img)
    # Terminal window frame
    d.rounded_rectangle([88, 120, 520, 488], radius=36, fill=(11, 17, 32), outline=(56, 189, 248), width=12)
    # Top dots
    for i, col in enumerate([(248, 113, 113), (251, 191, 36), (52, 211, 153)]):
        cx = 136 + i * 36
        d.ellipse([cx - 10, 152, cx + 10, 172], fill=col)
    # Prompt ">_"
    d.line([(148, 256), (228, 316), (148, 376)], fill=(56, 189, 248), width=28, joint="curve")
    d.rounded_rectangle([264, 356, 396, 384], radius=12, fill=(52, 211, 153))
    save_icon_set(img, out_dir)


def draw_chrome_remote(out_dir):
    img = make_gradient((30, 27, 75), (49, 46, 129))
    d = ImageDraw.Draw(img)
    # Browser card
    d.rounded_rectangle([88, 112, 520, 460], radius=32, fill=(248, 250, 252))
    # Top bar
    d.rounded_rectangle([88, 112, 520, 184], radius=32, fill=(96, 165, 250))
    d.rectangle([88, 152, 520, 184], fill=(96, 165, 250))
    # Content lines
    d.rounded_rectangle([128, 224, 360, 256], radius=12, fill=(203, 213, 225))
    d.rounded_rectangle([128, 280, 460, 308], radius=12, fill=(226, 232, 240))
    d.rounded_rectangle([128, 332, 310, 360], radius=12, fill=(226, 232, 240))
    # Remote touch/cursor pointer
    d.polygon([(356, 316), (356, 496), (404, 452), (446, 512), (478, 490), (436, 430), (496, 424)],
              fill=(37, 99, 235), outline=(255, 255, 255))
    save_icon_set(img, out_dir)


def draw_wiki_reader(out_dir):
    img = make_gradient((248, 250, 252), (226, 232, 240))
    d = ImageDraw.Draw(img)
    # Subtle sepia accent bar
    d.rounded_rectangle([164, 444, 444, 466], radius=11, fill=(180, 83, 9))
    # Bold "W"
    font = load_font(300)
    bbox = d.textbbox((0, 0), "W", font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text(((S - tw) / 2 - bbox[0], (S - th) / 2 - bbox[1] - 24), "W", fill=(30, 41, 59), font=font)
    save_icon_set(img, out_dir)


def draw_hn_reader(out_dir):
    img = make_gradient((255, 110, 16), (234, 88, 12))
    d = ImageDraw.Draw(img)
    # Crisp white inner frame
    d.rounded_rectangle([96, 96, 512, 512], radius=48, outline=(255, 255, 255), width=18)
    font = load_font(310)
    bbox = d.textbbox((0, 0), "Y", font=font)
    tw, th = bbox[2] - bbox[0], bbox[3] - bbox[1]
    d.text(((S - tw) / 2 - bbox[0], (S - th) / 2 - bbox[1] - 10), "Y", fill=(255, 255, 255), font=font)
    save_icon_set(img, out_dir)


if __name__ == "__main__":
    draw_pocket_reader(os.path.join(BASE, "PocketReader/Icons"))
    draw_web_terminal(os.path.join(BASE, "NativeWebApps/Icons/WebTerminal"))
    draw_chrome_remote(os.path.join(BASE, "NativeWebApps/Icons/ChromeRemote"))
    draw_wiki_reader(os.path.join(BASE, "NativeWebApps/Icons/WikiReader"))
    draw_hn_reader(os.path.join(BASE, "NativeWebApps/Icons/HNReader"))
    print("ALL_ICONS_GENERATED")
