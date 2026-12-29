"""Cuts icon-source.png into every platform size under platform_assets/ (needs Pillow)."""
import json, os, shutil
from PIL import Image, ImageDraw, ImageFilter

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'platform_assets')
src = Image.open(os.path.join(ROOT, 'branding', 'icon-source.png')).convert('RGB')
full = src.crop((18, 12, 1236, 1238)).resize((1024, 1024), Image.LANCZOS)

def rounded(img, inset=0, radius=230, blur=0):
    m = Image.new('L', (4096, 4096), 0)
    ImageDraw.Draw(m).rounded_rectangle((inset*4, inset*4, 4095-inset*4, 4095-inset*4), radius=radius*4, fill=255)
    m = m.resize((1024, 1024), Image.LANCZOS)
    if blur:
        m = m.filter(ImageFilter.GaussianBlur(blur))
    out = img.convert('RGBA'); out.putalpha(m)
    return out

soft = rounded(full)

def save(img, path, size):
    p = os.path.join(OUT, path)
    os.makedirs(os.path.dirname(p), exist_ok=True)
    img.resize((size, size), Image.LANCZOS).save(p)

shutil.rmtree(OUT, ignore_errors=True)

# Android: legacy icon plus adaptive layers (art kept inside the safe zone)
art = rounded(full, inset=14, blur=10)
fg = Image.new('RGBA', (1024, 1024), (0, 0, 0, 0))
fg.alpha_composite(art.resize((730, 730), Image.LANCZOS), (147, 147))
for name, k in {'mdpi': 1, 'hdpi': 1.5, 'xhdpi': 2, 'xxhdpi': 3, 'xxxhdpi': 4}.items():
    res = 'android/app/src/main/res'
    save(soft, f'{res}/mipmap-{name}/ic_launcher.png', int(48*k))
    save(fg, f'{res}/mipmap-{name}/ic_launcher_foreground.png', int(108*k))
p = os.path.join(OUT, 'android/app/src/main/res')
os.makedirs(f'{p}/mipmap-anydpi-v26'); os.makedirs(f'{p}/values')
open(f'{p}/mipmap-anydpi-v26/ic_launcher.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
    '    <background android:drawable="@color/ic_launcher_background"/>\n'
    '    <foreground android:drawable="@mipmap/ic_launcher_foreground"/>\n</adaptive-icon>\n')
open(f'{p}/values/ic_launcher_background.xml', 'w').write(
    '<?xml version="1.0" encoding="utf-8"?>\n<resources>\n    <color name="ic_launcher_background">#0C0424</color>\n</resources>\n')

# iOS: one opaque 1024 px image
ios = 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
save(full, f'{ios}/icon.png', 1024)
json.dump({'images': [{'filename': 'icon.png', 'idiom': 'universal', 'platform': 'ios', 'size': '1024x1024'}],
           'info': {'author': 'xcode', 'version': 1}}, open(os.path.join(OUT, ios, 'Contents.json'), 'w'), indent=2)

for s in (16, 32, 64, 128, 256, 512, 1024):
    save(soft, f'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_{s}.png', s)

ico = os.path.join(OUT, 'windows/runner/resources/app_icon.ico')
os.makedirs(os.path.dirname(ico))
soft.save(ico, sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])

save(soft, 'web/favicon.png', 48)
for s in (192, 512):
    save(soft, f'web/icons/Icon-{s}.png', s)
    save(full, f'web/icons/Icon-maskable-{s}.png', s)

save(soft, 'linux/minute.png', 512)
save(soft, '../assets/brand/icon.png', 384)
