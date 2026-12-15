"""Export the Rooko "Paper" icon masters (approved 2026-12-13).

Paper = Ready Rook's eyes, black on white. One geometry, defined in a
512 x 512 full-bleed square, drives every output.

Run: python tool/rook_art/export_paper_icon.py
Writes to assets/brand/paper/.
"""
from pathlib import Path
from PIL import Image, ImageDraw

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'brand' / 'paper'
INK, PAPER = '#000000', '#FFFFFF'

# Geometry in the 512 store square.
EYES = (166.0, 346.0)          # eye centre x
EYE_Y = 256.0
R = 86.0                        # eye radius (ring centre line)
RING = R * 0.13                 # ring stroke width
PUPIL = R * 0.70                # pupil radius
LOOK = -0.2 * R                 # pupil offset up-left, x and y
SHINE = PUPIL * 0.30            # highlight radius
SHINE_DX, SHINE_DY = -0.32 * PUPIL, -0.36 * PUPIL


def eye_parts(cx, cy=EYE_Y):
    px, py = cx + LOOK, cy + LOOK
    return dict(cx=cx, cy=cy, px=px, py=py, hx=px + SHINE_DX, hy=py + SHINE_DY)


def svg_eyes(mono=False, scale=1.0, dx=0.0, dy=0.0):
    out = []
    for cx in EYES:
        e = eye_parts(cx)
        t = lambda v, o: f'{v * scale + o:.2f}'
        sclera = 'none' if mono else PAPER
        out.append(f'<circle cx="{t(e["cx"], dx)}" cy="{t(e["cy"], dy)}" r="{R * scale:.2f}" fill="{sclera}" '
                   f'stroke="{INK}" stroke-width="{RING * scale:.2f}"/>')
        out.append(f'<circle cx="{t(e["px"], dx)}" cy="{t(e["py"], dy)}" r="{PUPIL * scale:.2f}" fill="{INK}"/>')
        if not mono:
            out.append(f'<circle cx="{t(e["hx"], dx)}" cy="{t(e["hy"], dy)}" r="{SHINE * scale:.2f}" fill="{PAPER}"/>')
    return ''.join(out)


def svg(view, body, bg=None):
    rect = f'<rect width="{view}" height="{view}" fill="{bg}"/>' if bg else ''
    return (f'<svg xmlns="http://www.w3.org/2000/svg" width="{view}" height="{view}" viewBox="0 0 {view} {view}">'
            f'{rect}{body}</svg>\n')


def stat_svg():
    """24 dp notification / Quick Settings glyph: one colour, white on transparent."""
    parts = []
    for cx in (6.5, 17.5):
        parts.append(f'<path fill="#FFFFFF" fill-rule="evenodd" d="M{cx - 5.4} 12a5.4 5.4 0 1 0 10.8 0a5.4 5.4 0 1 0 -10.8 0z'
                     f'M{cx - 4.1} 12a4.1 4.1 0 1 0 8.2 0a4.1 4.1 0 1 0 -8.2 0z"/>')
        parts.append(f'<circle cx="{cx - 0.5}" cy="11.5" r="2.7" fill="#FFFFFF"/>')
    return svg(24, ''.join(parts))


def render(size, bg=PAPER, mono=False, frame=512.0, offset=0.0, ss=4):
    """Raster the eyes. frame/offset place the 512 square inside a larger canvas
    (adaptive foreground: 512 square = the 72 dp of a 108 dp layer)."""
    S = size * ss
    k = S / frame
    im = Image.new('RGBA', (S, S), bg if bg else (0, 0, 0, 0))
    d = ImageDraw.Draw(im)
    o = offset
    circ = lambda x, y, r, **kw: d.ellipse([(x + o - r) * k, (y + o - r) * k, (x + o + r) * k, (y + o + r) * k], **kw)
    for cx in EYES:
        e = eye_parts(cx)
        circ(e['cx'], e['cy'], R + RING / 2, fill=INK)
        if mono:
            circ(e['cx'], e['cy'], R - RING / 2, fill=(0, 0, 0, 0))
        else:
            circ(e['cx'], e['cy'], R - RING / 2, fill=PAPER)
        circ(e['px'], e['py'], PUPIL, fill=INK)
        if not mono:
            circ(e['hx'], e['hy'], SHINE, fill=PAPER)
    return im.resize((size, size), Image.LANCZOS)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    fg_off = (768 - 512) / 2  # 108 dp layer = 768 units when 72 dp = 512
    files = {
        'rooko-paper-eyes.svg': svg(512, svg_eyes()),
        'rooko-paper-icon.svg': svg(512, svg_eyes(), PAPER),
        'rooko-paper-foreground.svg': svg(108, svg_eyes(scale=72 / 512, dx=18, dy=18)),
        'rooko-paper-monochrome.svg': svg(108, svg_eyes(mono=True, scale=72 / 512, dx=18, dy=18)),
        'rooko-paper-stat.svg': stat_svg(),
    }
    for name, text in files.items():
        (OUT / name).write_text(text, encoding='utf-8')
    render(512).convert('RGB').save(OUT / 'rooko-paper-play-512.png')          # Play Console, no alpha
    render(1024).convert('RGB').save(OUT / 'rooko-paper-icon-1024.png')        # in-app tile logo
    render(1024, bg=None).save(OUT / 'rooko-paper-eyes-1024.png')              # bare eyes, transparent
    render(432, bg=None, frame=768, offset=fg_off).save(OUT / 'rooko-paper-foreground-432.png')
    render(432, bg=None, mono=True, frame=768, offset=fg_off).save(OUT / 'rooko-paper-monochrome-432.png')
    for p in sorted(OUT.iterdir()):
        print(p.relative_to(OUT.parents[2]), p.stat().st_size)


if __name__ == '__main__':
    main()
