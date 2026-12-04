#!/usr/bin/env python3
"""
Creates a professional DMG background image for Clamper installer.
Size: 660x400 pixels at 72 DPI
"""

from PIL import Image, ImageDraw, ImageFont
import os

# Image dimensions
WIDTH = 660
HEIGHT = 400
DPI = 72

# Colors (Clamper blue theme)
GRADIENT_START = (45, 55, 72)      # Dark blue-gray
GRADIENT_END = (25, 32, 45)        # Darker blue-gray
ACCENT_COLOR = (66, 133, 244)      # Blue accent
ARROW_COLOR = (100, 160, 255)      # Light blue for arrow
TEXT_COLOR = (200, 210, 220)       # Light gray text

def create_gradient_background(width, height):
    """Create a subtle vertical gradient background."""
    img = Image.new('RGB', (width, height))
    draw = ImageDraw.Draw(img)

    for y in range(height):
        ratio = y / height
        r = int(GRADIENT_START[0] + (GRADIENT_END[0] - GRADIENT_START[0]) * ratio)
        g = int(GRADIENT_START[1] + (GRADIENT_END[1] - GRADIENT_START[1]) * ratio)
        b = int(GRADIENT_START[2] + (GRADIENT_END[2] - GRADIENT_START[2]) * ratio)
        draw.line([(0, y), (width, y)], fill=(r, g, b))

    return img

def draw_arrow(draw, start_x, end_x, y, color, thickness=4):
    """Draw a stylized arrow pointing right."""
    # Main arrow line
    for i in range(-thickness//2, thickness//2 + 1):
        draw.line([(start_x, y + i), (end_x - 20, y + i)], fill=color)

    # Arrow head
    arrow_head_size = 15
    for i in range(arrow_head_size):
        alpha = i / arrow_head_size
        draw.line([
            (end_x - 20 + i, y - int(arrow_head_size * (1 - alpha))),
            (end_x - 20 + i, y + int(arrow_head_size * (1 - alpha)))
        ], fill=color)

def draw_dashed_arrow(draw, start_x, end_x, y, color, dash_length=15, gap_length=10, thickness=3):
    """Draw a dashed arrow pointing right."""
    x = start_x
    while x < end_x - 30:
        segment_end = min(x + dash_length, end_x - 30)
        for i in range(-thickness//2, thickness//2 + 1):
            draw.line([(x, y + i), (segment_end, y + i)], fill=color)
        x += dash_length + gap_length

    # Arrow head (solid triangle)
    arrow_head_size = 12
    points = [
        (end_x, y),
        (end_x - arrow_head_size * 1.5, y - arrow_head_size),
        (end_x - arrow_head_size * 1.5, y + arrow_head_size)
    ]
    draw.polygon(points, fill=color)

def create_dmg_background():
    """Create the complete DMG background image."""
    # Create gradient background
    img = create_gradient_background(WIDTH, HEIGHT)
    draw = ImageDraw.Draw(img)

    # Icon positions (matching create-dmg settings)
    # App icon at x=180, Applications at x=480, both at y=200
    app_x = 180
    apps_x = 480
    icon_y = 200

    # Draw subtle circles/glows behind icon positions
    for x in [app_x, apps_x]:
        for radius in range(80, 40, -5):
            alpha = int(20 * (80 - radius) / 40)
            circle_color = (
                GRADIENT_START[0] + alpha,
                GRADIENT_START[1] + alpha,
                GRADIENT_START[2] + alpha + 5
            )
            draw.ellipse([
                x - radius, icon_y - radius,
                x + radius, icon_y + radius
            ], fill=circle_color)

    # Draw the arrow between icon positions
    arrow_start = app_x + 70
    arrow_end = apps_x - 70
    draw_dashed_arrow(draw, arrow_start, arrow_end, icon_y, ARROW_COLOR)

    # Add instruction text at bottom
    try:
        # Try to use system font
        font = ImageFont.truetype("/System/Library/Fonts/Helvetica.ttc", 14)
    except:
        font = ImageFont.load_default()

    text = "Drag Clamper to Applications to install"
    bbox = draw.textbbox((0, 0), text, font=font)
    text_width = bbox[2] - bbox[0]
    text_x = (WIDTH - text_width) // 2
    text_y = HEIGHT - 50

    draw.text((text_x, text_y), text, fill=TEXT_COLOR, font=font)

    # Add subtle top border accent
    for y in range(3):
        alpha = (3 - y) / 3
        color = tuple(int(c * alpha + GRADIENT_START[i] * (1 - alpha))
                      for i, c in enumerate(ACCENT_COLOR))
        draw.line([(0, y), (WIDTH, y)], fill=color)

    return img

def main():
    # Get script directory
    script_dir = os.path.dirname(os.path.abspath(__file__))
    project_dir = os.path.dirname(script_dir)
    installer_dir = os.path.join(project_dir, "Installer")

    # Ensure Installer directory exists
    os.makedirs(installer_dir, exist_ok=True)

    # Create and save the background
    output_path = os.path.join(installer_dir, "background.png")

    img = create_dmg_background()

    # Save with 72 DPI (critical for macOS DMG)
    img.save(output_path, 'PNG', dpi=(DPI, DPI))

    print(f"Created DMG background: {output_path}")
    print(f"Size: {WIDTH}x{HEIGHT} @ {DPI} DPI")

if __name__ == "__main__":
    main()
