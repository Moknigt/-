#!/usr/bin/env python3
"""
Makes the app icon of each colour theme: SAME drawing as the normal icon, only the background gradient changes colour.
    python3 tools/make_theme_icons.py ocean emerald sunset rose violet
Writes (for every id given):
  Android : app_android/.../drawable/ic_launcher_bg_<id>.xml + mipmap-anydpi-v26/ic_launcher_<id>.xml (+ _round)
  iPhone  : app_ios/NexoraEdu/Assets.xcassets/AppIcon-<id>.appiconset (icon-1024.png + Contents.json)
  Windows : app_windows/Resources/icons/app_<id>.ico
Colours are the th_<id>_1 / _2 of Android colors.xml (the same two colours the theme itself uses).
Run it from the package root, where the three app folders are (the zips unpacked as app_android / app_ios / app_windows).
"""
import json, os, re, sys
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
A = os.path.join(ROOT, 'app_android/app/src/main/res')
IOS = os.path.join(ROOT, 'app_ios/NexoraEdu/Assets.xcassets')
WIN = os.path.join(ROOT, 'app_windows/Resources')
OLD1, OLD2 = (0x14, 0xB8, 0xA6), (0x3B, 0x82, 0xF6)   # the normal icon gradient (p1 -> p2)


def theme_colors(i):
    txt = open(os.path.join(A, 'values/colors.xml'), encoding='utf-8').read()
    g = lambda n: re.search(r'name="%s">#([0-9A-Fa-f]{6})<' % n, txt).group(1)
    h = lambda s: tuple(int(s[k:k + 2], 16) for k in (0, 2, 4))
    return h(g('th_%s_1' % i)), h(g('th_%s_2' % i))


def mix(a, b, t):
    return tuple(a[k] + (b[k] - a[k]) * t for k in range(3))


def recolor(img, c1, c2):
    """Replace the old gradient by the new one; the white drawing (and the gold dot) stay as they are."""
    img = img.convert('RGBA')
    w, h = img.size
    px = img.load()
    for y in range(h):
        for x in range(w):
            r, g, b, a = px[x, y]
            if a == 0:
                continue
            if r > 200 and b < 150 and r - b > 80:          # the gold atom nucleus: keep
                continue
            t = (x + y) / float(max(1, w + h - 2))
            o, n = mix(OLD1, OLD2, t), mix(c1, c2, t)
            p = (r, g, b)
            k = max(range(3), key=lambda c: 255 - o[c])       # most reliable channel to measure "how white"
            wt = min(1.0, max(0.0, (p[k] - o[k]) / max(1.0, 255 - o[k])))
            px[x, y] = tuple(int(round(n[c] * (1 - wt) + 255 * wt)) for c in range(3)) + (a,)
    return img


def hexs(c):
    return '#%02X%02X%02X' % c


def main(ids):
    base = Image.open(os.path.join(IOS, 'AppIcon.appiconset/icon-1024.png'))
    ico = Image.open(os.path.join(WIN, 'app.ico'))
    sizes = sorted(ico.info.get('sizes', {(256, 256)}))
    big = ico.ico.getimage(max(sizes)) if hasattr(ico, 'ico') else ico
    os.makedirs(os.path.join(WIN, 'icons'), exist_ok=True)
    for i in ids:
        c1, c2 = theme_colors(i)
        # Android
        open(os.path.join(A, 'drawable/ic_launcher_bg_%s.xml' % i), 'w', encoding='utf-8').write(
            '<vector xmlns:android="http://schemas.android.com/apk/res/android" xmlns:aapt="http://schemas.android.com/aapt"\n'
            '    android:width="108dp" android:height="108dp" android:viewportWidth="108" android:viewportHeight="108">\n'
            '    <path android:pathData="M0,0h108v108h-108z">\n        <aapt:attr name="android:fillColor">\n'
            '            <gradient android:startX="0" android:startY="0" android:endX="108" android:endY="108"\n'
            '                android:startColor="%s" android:endColor="%s" />\n        </aapt:attr>\n    </path>\n</vector>\n' % (hexs(c1), hexs(c2)))
        ad = ('<?xml version="1.0" encoding="utf-8"?>\n<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">\n'
              '    <background android:drawable="@drawable/ic_launcher_bg_%s" />\n'
              '    <foreground android:drawable="@drawable/ic_launcher_foreground" />\n</adaptive-icon>\n' % i)
        for suf in ('', '_round'):
            open(os.path.join(A, 'mipmap-anydpi-v26/ic_launcher_%s%s.xml' % (i, suf)), 'w', encoding='utf-8').write(ad)
        # iPhone
        d = os.path.join(IOS, 'AppIcon-%s.appiconset' % i)
        os.makedirs(d, exist_ok=True)
        recolor(base, c1, c2).convert('RGB').save(os.path.join(d, 'icon-1024.png'))
        json.dump({"images": [{"filename": "icon-1024.png", "idiom": "universal", "platform": "ios", "size": "1024x1024"}],
                   "info": {"author": "xcode", "version": 1}}, open(os.path.join(d, 'Contents.json'), 'w'), indent=2)
        # Windows
        recolor(big, c1, c2).save(os.path.join(WIN, 'icons/app_%s.ico' % i), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])
        print('made', i, hexs(c1), hexs(c2))


if __name__ == '__main__':
    if len(sys.argv) < 2:
        sys.exit(__doc__)
    main(sys.argv[1:])
