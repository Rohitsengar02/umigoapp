"""Builds every app icon, splash image and store graphic from Umi (lib/widgets/mascot.dart).
Run: python3 tool/gen_icons.py /path/to/umi.svg   (dump the svg with umiSvg('hello', 0))
Needs: pip install cairosvg pillow
"""
import io, json, os, re, sys
import cairosvg
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
svg = open(sys.argv[1] if len(sys.argv) > 1 else 'tool/umi.svg').read()
svg = re.sub(r'<ellipse cx="100" cy="190"[^>]*/>', '', svg)  # drop the floor shadow
svg = svg.replace('viewBox="0 0 200 200"', 'viewBox="5 -6 190 196"')
BLUSH = (255, 241, 244, 255)


def umi(w):
    h = int(w * 196 / 190)
    return Image.open(io.BytesIO(cairosvg.svg2png(bytestring=svg.encode(), output_width=w, output_height=h))).convert('RGBA')


def square(size, bg, scale, dy=0.02):
    im = Image.new('RGBA', (size, size), bg)
    m = umi(int(size * scale))
    im.alpha_composite(m, ((size - m.width) // 2, (size - m.height) // 2 + int(size * dy)))
    return im


def save(im, path, rgb=False):
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    (im.convert('RGB') if rgb else im).save(path, optimize=True)


# iOS: every size in AppIcon.appiconset, no alpha (App Store rejects transparency)
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
master = square(1024, BLUSH, 0.66)
for img in json.load(open(os.path.join(ROOT, ios, 'Contents.json')))['images']:
    pt = float(img['size'].split('x')[0]); sc = int(img['scale'][0])
    save(master.resize((int(pt * sc),) * 2, Image.LANCZOS), f"{ios}/{img['filename']}", rgb=True)

# Android legacy launcher icons + adaptive icon (foreground keeps Umi inside the 66dp safe zone)
for d, px in {'mdpi': 48, 'hdpi': 72, 'xhdpi': 96, 'xxhdpi': 144, 'xxxhdpi': 192}.items():
    save(master.resize((px, px), Image.LANCZOS), f'android/app/src/main/res/mipmap-{d}/ic_launcher.png', rgb=True)
    fg = square(int(px * 108 / 48), (0, 0, 0, 0), 0.44)
    save(fg, f'android/app/src/main/res/mipmap-{d}/ic_launcher_foreground.png')
    save(umi(px * 2), f'android/app/src/main/res/drawable-{d}/splash_umi.png')  # 96dp splash

# iOS launch image (centred on a light or dark background from LaunchBackground colour)
for sc in (1, 2, 3):
    save(umi(120 * sc), f"ios/Runner/Assets.xcassets/LaunchImage.imageset/LaunchImage{'' if sc == 1 else f'@{sc}x'}.png")

# Store graphics
save(master.resize((512, 512), Image.LANCZOS), 'store/graphics/play-icon-512.png', rgb=True)
save(master, 'store/graphics/app-store-icon-1024.png', rgb=True)
fg = Image.new('RGBA', (1024, 500), BLUSH)
m = umi(330); fg.alpha_composite(m, (110, (500 - m.height) // 2))
dr = ImageDraw.Draw(fg)
fdir = os.path.join(ROOT, 'assets/fonts')
big = ImageFont.truetype(os.path.join(fdir, 'BricolageGrotesque-800.ttf'), 112)
small = ImageFont.truetype(os.path.join(fdir, 'PlusJakartaSans-700.ttf'), 40)
dr.text((500, 150), 'umigo', font=big, fill=(214, 69, 107))
dr.text((506, 290), 'Go live. Meet people.', font=small, fill=(46, 28, 48))
save(fg, 'store/graphics/play-feature-graphic-1024x500.png', rgb=True)
print('done')
