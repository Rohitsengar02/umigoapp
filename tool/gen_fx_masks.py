"""Rasterises the AR mask artwork in tool/fx_masks/*.svg to assets/fx/*.png.
Run from the repo root: python3 tool/gen_fx_masks.py (needs cairosvg)."""
import glob, os
import cairosvg

for src in sorted(glob.glob('tool/fx_masks/*.svg')):
    name = os.path.splitext(os.path.basename(src))[0]
    cairosvg.svg2png(url=src, write_to=f'assets/fx/{name}.png')
    print('assets/fx/%s.png' % name)
