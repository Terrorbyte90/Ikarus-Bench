#!/usr/bin/env python3
"""
Generate Ikarus App Icon (1024x1024 PNG) using Pillow.
Greek god themed icon with teal background and gold figure.
Usage: python3 generate_icon.py
"""

from PIL import Image, ImageDraw, ImageFont
import os
import math

def generate_icon():
    size = 1024
    corner_radius = 226
    
    # Create image with alpha channel
    img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    draw = ImageDraw.Draw(img)
    
    # Draw rounded rectangle background
    # Gradient from #1a5c5f to #0d2e30
    for y in range(size):
        progress = y / size
        r = int(26 + (13 - 26) * progress)
        g = int(92 + (46 - 92) * progress)
        b = int(95 + (48 - 95) * progress)
        draw.line([(0, y), (size, y)], fill=(r, g, b))
    
    # Create mask for rounded corners
    mask = Image.new('L', (size, size), 0)
    mask_draw = ImageDraw.Draw(mask)
    
    # Draw rounded rectangle mask
    mask_draw.rounded_rectangle([0, 0, size-1, size-1], radius=corner_radius, fill=255)
    
    # Apply mask
    img.putalpha(mask)
    
    # Create main drawing layer
    main_img = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    main_draw = ImageDraw.Draw(main_img)
    
    # Greek columns (subtle)
    column_color = (244, 208, 63, 20)  # Gold with low alpha
    for x in [100, 180, 804, 884]:
        main_draw.rounded_rectangle([x, 200, x+40, 824], radius=8, fill=column_color)
    
    # Gold gradient colors
    gold_light = (244, 208, 63)
    gold_mid = (212, 160, 23)
    gold_dark = (184, 134, 11)
    
    # Greek God Figure (simplified Athena-style)
    figure_color = gold_mid
    
    # Head
    main_draw.ellipse([432, 220, 592, 420], fill=figure_color)
    
    # Helmet crest (arc)
    main_draw.arc([432, 180, 592, 320], 180, 0, fill=gold_light, width=16)
    
    # Face profile (simplified nose/chin)
    face_points = [(480, 300), (460, 340), (470, 380), (480, 400), (500, 410), (520, 400), (530, 380), (540, 340), (520, 300)]
    main_draw.polygon(face_points, fill=figure_color)
    
    # Body/Torso
    body_points = [
        (440, 420), (420, 500), (400, 600), (380, 700), (420, 780),
        (604, 780), (644, 700), (624, 600), (604, 500), (584, 420),
        (512, 380)
    ]
    main_draw.polygon(body_points, fill=figure_color)
    
    # Armor details
    armor_color = (26, 92, 95)
    main_draw.line([(460, 480), (512, 460), (564, 480)], fill=armor_color, width=4)
    main_draw.line([(450, 540), (512, 520), (574, 540)], fill=armor_color, width=4)
    main_draw.line([(440, 600), (512, 580), (584, 600)], fill=armor_color, width=4)
    
    # Lightning bolt (Zeus symbol) - subtle
    bolt_color = (244, 208, 63, 64)
    bolt_points = [(512, 100), (480, 300), (520, 300), (490, 500), (530, 350), (490, 350)]
    main_draw.polygon(bolt_points, fill=bolt_color)
    
    # Composite figure onto background
    img = Image.alpha_composite(img, main_img)
    
    # Add text "IKARUS"
    draw = ImageDraw.Draw(img)
    try:
        font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 72)
    except:
        try:
            font = ImageFont.truetype("/System/Library/Fonts/HelveticaNeue.ttc", 72)
        except:
            font = ImageFont.load_default()
    
    text = "IKARUS"
    bbox = draw.textbbox((0, 0), text, font=font)
    text_width = bbox[2] - bbox[0]
    x = (size - text_width) // 2
    y = 860
    
    # Text shadow
    draw.text((x+2, y+2), text, fill=(0, 0, 0, 100), font=font)
    # Text
    draw.text((x, y), text, fill=gold_light, font=font)
    
    # Greek key pattern at bottom
    key_color = (244, 208, 63, 38)
    key_y = 930
    key_points = []
    for x in range(200, 821, 20):
        key_points.extend([(x, key_y), (x, key_y-20), (x+20, key_y-20), (x+20, key_y)])
    # Simplified - just draw a line pattern
    for x in range(200, 820, 40):
        main_draw.rectangle([x, key_y-15, x+20, key_y+5], fill=key_color)
    
    # Save
    output_path = os.path.join(os.path.dirname(__file__), "AppIcon-1024.png")
    img.save(output_path, 'PNG')
    print(f"Icon generated at: {output_path}")

if __name__ == "__main__":
    generate_icon()
