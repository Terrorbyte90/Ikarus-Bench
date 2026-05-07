#!/usr/bin/env python3
from PIL import Image, ImageDraw, ImageFont, ImageFilter
import os


def font(size, weight="Regular"):
    candidates = [
        f"/System/Library/Fonts/SFNS{weight}.ttf",
        "/System/Library/Fonts/Supplemental/Avenir Next.ttc",
        "/System/Library/Fonts/Helvetica.ttc",
    ]
    for path in candidates:
        try:
            return ImageFont.truetype(path, size)
        except Exception:
            continue
    return ImageFont.load_default()


def generate_icon():
    size = 1024
    img = Image.new("RGBA", (size, size), (255, 255, 255, 255))
    draw = ImageDraw.Draw(img)

    # Soft premium ivory gradient.
    for y in range(size):
        p = y / size
        value = int(255 - 10 * p)
        draw.line([(0, y), (size, y)], fill=(value, value, value, 255))

    # Subtle inner plate and shadow.
    shadow = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    sd = ImageDraw.Draw(shadow)
    sd.rounded_rectangle([118, 166, 906, 858], radius=188, fill=(0, 0, 0, 28))
    shadow = shadow.filter(ImageFilter.GaussianBlur(34))
    img = Image.alpha_composite(img, shadow)
    draw = ImageDraw.Draw(img)

    draw.rounded_rectangle([110, 150, 914, 838], radius=196, fill=(255, 255, 255, 236))
    draw.rounded_rectangle([110, 150, 914, 838], radius=196, outline=(0, 0, 0, 16), width=2)

    # Minimal black wing mark, abstract enough to stay premium at small sizes.
    mark = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    md = ImageDraw.Draw(mark)
    for i, width in enumerate([34, 30, 26, 22, 18]):
        x0 = 290 + i * 62
        y0 = 390 - i * 26
        x1 = 730 - i * 24
        y1 = 345 + i * 44
        md.line([(x0, y0), (x1, y1)], width=width, fill=(18, 18, 18, 235))
    md.ellipse([454, 332, 570, 448], fill=(18, 18, 18, 245))
    mark = mark.rotate(-8, resample=Image.Resampling.BICUBIC, center=(512, 512))
    img = Image.alpha_composite(img, mark)
    draw = ImageDraw.Draw(img)

    text = "Ikarus"
    text_font = font(132, "Bold")
    bbox = draw.textbbox((0, 0), text, font=text_font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    draw.text(((size - tw) / 2, 650 - th / 2), text, font=text_font, fill=(6, 6, 6, 255))

    output = os.path.join(os.path.dirname(__file__), "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png")
    img.convert("RGB").save(output, "PNG", optimize=True)
    print(output)


if __name__ == "__main__":
    generate_icon()
