# make_frames.py - draws Bomboclat the teddy bear animation frames (PNG).
# One mood = 4 frames in a 2x2 sprite sheet (frame order: 0 1 / 2 3).
# Run: python make_frames.py   (needs Pillow)  Output: widget/Bomboclat/frames/
import math
import os

from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "Bomboclat", "frames")
W = H = 300          # one frame
SHEET = 600          # 2x2 sprite sheet
BODY = (167, 116, 72)        # teddy brown
BODY_D = (128, 84, 48)
MUZZLE = (232, 204, 168)
BELLY = (232, 204, 168)
DARK = (40, 26, 18)


def font(size):
    for name in ("arialbd.ttf", "arial.ttf", "DejaVuSans-Bold.ttf"):
        try:
            return ImageFont.truetype(name, size)
        except OSError:
            continue
    return ImageFont.load_default()


def teddy(d, cx, cy, s, mood, frame, shake=0):
    """Draw one teddy centered at (cx, cy) with scale s (body radius px)."""
    x0 = cx + shake
    # ears
    for sx in (-1, 1):
        ex = x0 + sx * s * 0.72
        d.ellipse([ex - s * .42, cy - s * 1.02, ex + s * .42, cy - s * .18], fill=BODY_D)
        d.ellipse([ex - s * .22, cy - s * .86, ex + s * .22, cy - s * .34], fill=MUZZLE)
    # body + belly
    d.ellipse([x0 - s * .8, cy - s * .25, x0 + s * .8, cy + s * 1.15], fill=BODY)
    d.ellipse([x0 - s * .45, cy + s * .3, x0 + s * .45, cy + s * 1.0], fill=BELLY)
    # arms (positions vary by mood/frame)
    arm_y = cy + s * .35
    if mood in ("scared", "haunted"):
        arm_y = cy - s * .1 - (s * .12 if frame % 2 else 0)
    for sx in (-1, 1):
        ax = x0 + sx * s * .95
        d.ellipse([ax - s * .3, arm_y - s * .25, ax + s * .3, arm_y + s * .55], fill=BODY_D)
    # feet
    for sx in (-1, 1):
        fx = x0 + sx * s * .5
        d.ellipse([fx - s * .32, cy + s * .95, fx + s * .32, cy + s * 1.35], fill=BODY_D)
    # head
    d.ellipse([x0 - s * .85, cy - s * 1.05, x0 + s * .85, cy + s * .65], fill=BODY)
    # muzzle + nose
    d.ellipse([x0 - s * .42, cy + s * .08, x0 + s * .42, cy + s * .52], fill=MUZZLE)
    d.ellipse([x0 - s * .16, cy + s * .14, x0 + s * .16, cy + s * .36], fill=DARK)
    # eyes by mood
    ex, ey = s * .38, cy - s * .28
    for sx in (-1, 1):
        X = x0 + sx * ex
        if mood == "happy":
            d.arc([X - 9, ey - 6, X + 9, ey + 10], 180, 360, fill=DARK, width=4)
        elif mood in ("tired", "sleeping"):
            d.line([X - 9, ey, X + 9, ey], fill=DARK, width=4)
        elif mood == "haunted":
            d.line([X - 8, ey - 8, X + 8, ey + 8], fill=DARK, width=4)
            d.line([X + 8, ey - 8, X - 8, ey + 8], fill=DARK, width=4)
        elif mood == "hungry":
            d.ellipse([X - 8, ey - 8, X + 8, ey + 8], fill=DARK)
        else:  # feverish, scared, worried
            d.ellipse([X - 10, ey - 10, X + 10, ey + 10], fill=(255, 255, 255))
            d.ellipse([X - 5, ey - 5, X + 5, ey + 5], fill=DARK)
    # mouth by mood
    my = cy + s * .42
    if mood == "happy":
        d.arc([x0 - 16, my, x0 + 16, my + 20], 0, 180, fill=DARK, width=4)
    elif mood in ("feverish", "scared"):
        d.ellipse([x0 - 10, my, x0 + 10, my + 16], outline=DARK, width=4)
    elif mood == "hungry":
        d.ellipse([x0 - 14, my - 2, x0 + 14, my + 18], fill=(140, 60, 60))
    elif mood == "worried":
        d.arc([x0 - 14, my + 8, x0 + 14, my + 26], 180, 360, fill=DARK, width=4)
    elif mood == "sleeping":
        d.ellipse([x0 - 8, my, x0 + 8, my + 12], outline=DARK, width=3)
    else:
        d.line([x0 - 12, my + 6, x0 + 12, my + 6], fill=DARK, width=3)


def extras(d, mood, frame, t):
    """Mood props + animation motion, drawn after the bear."""
    if mood == "happy":      # gentle bob + wave arm bounce
        pass
    elif mood == "tired":     # sweat drop falling
        y = 60 + (frame * 22) % 90
        d.polygon([(215, y), (225, y + 16), (205, y + 16)], fill=(110, 190, 240))
        d.ellipse([205, y + 12, 225, y + 28], fill=(110, 190, 240))
    elif mood == "hungry":    # honey pot appears bottom-right growing
        r = 18 + frame * 4
        d.rounded_rectangle([205, 225 - r, 205 + 2 * r, 225 + r], 8, fill=(214, 154, 46))
        d.ellipse([205, 225 - r - 6, 205 + 2 * r, 225 - r + 10], fill=(240, 190, 90))
    elif mood == "feverish":  # heat waves at the sides only (keep face clear)
        for i, xx in enumerate((36, 258)):
            yy = 66 + (frame * 6 + i * 9) % 20
            pts = []
            for k in range(7):
                pts.append((xx + math.sin(k * 0.9 + frame) * 7, yy + k * 12))
            d.line(pts, fill=(230, 90, 60), width=6)
    elif mood == "scared":    # exclamation + sweat, shaking handled by offset
        d.text((238, 42 + (frame % 2) * 6), "!", font=font(52), fill=(220, 60, 60))
        d.ellipse([60, 78, 78, 98], fill=(110, 190, 240))
    elif mood == "worried":   # thought bubble + ?
        d.text((222, 52), "?", font=font(54), fill=(70, 130, 200))
        d.ellipse([196, 112, 208, 124], outline=(70, 130, 200), width=3)
        d.ellipse([206, 96, 224, 114], outline=(70, 130, 200), width=3)
    elif mood == "sleeping":  # floating Zzz rising
        sizes = [22, 30, 40]
        for i in range(3):
            ph = (frame + i) % 3
            dlo = 190 + i * 26
            d.text((dlo, 130 - ph * 26), "Z", font=font(sizes[ph]), fill=(150, 170, 220))
    elif mood == "haunted":   # ghost wisps around
        for i, (gx, gy) in enumerate(((52, 66), (238, 90), (70, 200))):
            off = (frame + i) % 2 * 6 - 3
            d.ellipse([gx + off, gy, gx + 34 + off, gy + 30], fill=(200, 230, 230))
            d.ellipse([gx + 9 + off, gy + 10, gx + 15 + off, gy + 17], fill=DARK)
            d.ellipse([gx + 19 + off, gy + 10, gx + 25 + off, gy + 17], fill=DARK)


def make_sheet(mood):
    img = Image.new("RGBA", (SHEET, SHEET), (0, 0, 0, 0))
    d = ImageDraw.Draw(img)
    for f in range(4):
        ox, oy = (f % 2) * W, (f // 2) * H
        bob = 0
        shake = 0
        if mood == "happy":
            bob = -6 if f in (1, 2) else 0
        elif mood == "tired":
            bob = 4 if f in (0, 3) else 10
        elif mood == "hungry":
            bob = -3 if f == 1 else (2 if f == 3 else 0)
        elif mood == "feverish":
            shake = (-3, 3, -3, 3)[f]
        elif mood == "scared":
            shake = (-4, 4, -4, 4)[f]
            bob = -4 if f in (1, 3) else 0
        elif mood == "worried":
            bob = 2 if f % 2 else -2
        elif mood == "sleeping":
            bob = 3 + (f % 2) * 3   # slow breathing rise
        elif mood == "haunted":
            bob = (-5, 5, -5, 5)[f]
        teddy(d, ox + W // 2, oy + 128 + bob, 78, mood, f, shake=shake)
        # offset extras into this frame's quadrant
        tmp = Image.new("RGBA", (W, H), (0, 0, 0, 0))
        td = ImageDraw.Draw(tmp)
        extras(td, mood, f, f)
        img.alpha_composite(tmp, (ox, oy))
    return img


def main():
    os.makedirs(OUT, exist_ok=True)
    for mood in ("happy", "tired", "hungry", "feverish",
                 "scared", "worried", "sleeping", "haunted"):
        make_sheet(mood).save(os.path.join(OUT, f"{mood}.png"))
        print("wrote", mood)


if __name__ == "__main__":
    main()
