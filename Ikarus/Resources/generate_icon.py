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

    # Premium white base: almost flat, with just enough depth to avoid a
    # default blank tile on bright home screens.
    for y in range(size):
        p = y / size
        value = int(255 - 7 * p)
        draw.line([(0, y), (size, y)], fill=(value, value, value, 255))

    # Abstract Ikarus mark: a black sun/wing symbol. It stays legible as a
    # small app icon while still reading as "flight + intelligence" up close.
    mark = Image.new("RGBA", (size, size), (0, 0, 0, 0))
    md = ImageDraw.Draw(mark)
    black = (6, 6, 6, 255)

    # Outer orbit.
    md.arc([292, 160, 732, 600], start=206, end=338, fill=black, width=34)
    md.arc([338, 206, 686, 554], start=208, end=336, fill=black, width=18)

    # Center sun / intelligence node.
    md.ellipse([438, 270, 586, 418], fill=black)

    # Three sharp feather planes.
    md.polygon([(306, 438), (472, 372), (420, 426), (280, 500)], fill=black)
    md.polygon([(548, 372), (718, 438), (746, 500), (602, 426)], fill=black)
    md.polygon([(490, 442), (534, 442), (560, 582), (464, 582)], fill=black)

    # Gentle optical correction.
    mark = mark.rotate(-2, resample=Image.Resampling.BICUBIC, center=(512, 512))
    img = Image.alpha_composite(img, mark)
    draw = ImageDraw.Draw(img)

    text = "Ikarus"
    text_font = font(124, "Bold")
    bbox = draw.textbbox((0, 0), text, font=text_font)
    tw = bbox[2] - bbox[0]
    th = bbox[3] - bbox[1]
    draw.text(((size - tw) / 2, 718 - th / 2), text, font=text_font, fill=black)

    resources_dir = os.path.dirname(__file__)
    outputs = [
        os.path.join(resources_dir, "AppIcon-1024.png"),
        os.path.join(resources_dir, "Assets.xcassets", "AppIcon.appiconset", "AppIcon-1024.png"),
    ]
    for output in outputs:
        img.convert("RGB").save(output, "PNG", optimize=True)
        print(output)


if __name__ == "__main__":
    generate_icon()
