"""Export Rook's Paper eye states (approved 2026-12-13) as transparent SVG and PNG.

The count states tell one story: the feed slowly hypnotises Rook. The shine
fades (Bright, Locked in, Glazed), then a spiral grows (Drifting, Spiral).
Five more marks cover Recovering, Victorious, Not watching, Sleep routine and
Daily limit. Every mark is black and white with a transparent background.
A thin white outline sits outside each solid ring so the marks stay readable
on black backgrounds such as a dark feed or the dark pause card (2026-12-13).

Geometry matches tool/rook_art/export_paper_icon.py (same eyes as the app icon).

Run: python tool/rook_art/export_eye_states.py
Writes assets/brand/paper/eye-states/<name>.svg and <name>-<width>.png.
PNGs are rendered from the SVGs with headless Microsoft Edge on Windows
(transparent background), so the SVG stays the single source.
"""
import math
import subprocess
import tempfile
from pathlib import Path

from PIL import Image

OUT = Path(__file__).resolve().parents[2] / 'assets' / 'brand' / 'paper' / 'eye-states'
EDGE = Path(r'C:\Program Files (x86)\Microsoft\Edge\Application\msedge.exe')
PNG_WIDTHS = (1024, 512)

INK, WHITE, LID, FADE = '#000000', '#FFFFFF', '#E6E6E6', '#9E9E9E'
EX, EY, R = (166, 346), 190, 86
SW = R * 0.13
PR = R * 0.70
INNER = R - SW / 2
OUTLINE = SW * 0.5  # white edge outside the black ring
VIEW = (64, 92, 384, 196)  # x, y, w, h: tight frame around both eyes and their outline

_ids = iter(range(10_000))


def spiral(cx, cy, r0, r1, turns, w, color=INK, start=0.0):
    n = int(60 * turns) + 2
    pts = []
    for k in range(n):
        t = k / (n - 1)
        a = start + t * turns * 2 * math.pi
        rr = r0 + (r1 - r0) * t
        pts.append(f'{cx + rr * math.cos(a):.1f} {cy + rr * math.sin(a):.1f}')
    return (f'<path d="M{" L".join(pts)}" fill="none" stroke="{color}" stroke-width="{w:.2f}" '
            f'stroke-linecap="round" stroke-linejoin="round"/>')


def star4(x, y, r, fill):
    k = r * 0.3
    return (f'<path d="M{x:.1f} {y - r:.1f} L{x + k:.1f} {y - k:.1f} L{x + r:.1f} {y:.1f} L{x + k:.1f} {y + k:.1f} '
            f'L{x:.1f} {y + r:.1f} L{x - k:.1f} {y + k:.1f} L{x - r:.1f} {y:.1f} L{x - k:.1f} {y - k:.1f} Z" fill="{fill}"/>')


def eye(cx, look=(-2, -2), lid=None, pupil='dot', pscale=1.0, shine=1.0, swirl=0.0,
        ring='solid', tail=False, spin=0.0):
    """One Paper eye. shine: 0..1 highlight size. swirl: spiral turns growing out of the pupil.
    pupil: dot | spiral | star | moon | pause | none."""
    i = next(_ids)
    px, py = cx + look[0] * R * 0.1, EY + look[1] * R * 0.1
    pr = PR * pscale
    s = f'<defs><clipPath id="c{i}"><circle cx="{cx}" cy="{EY}" r="{INNER:.2f}"/></clipPath></defs>'
    s += f'<g clip-path="url(#c{i})"><circle cx="{cx}" cy="{EY}" r="{INNER:.2f}" fill="{WHITE}"/>'
    if swirl:
        s += spiral(px, py, pr * 0.9, INNER * 0.98, swirl, SW * 0.75, start=spin)
    if tail:
        s += spiral(px, py, pr * 1.05, INNER * 0.95, 0.7, SW * 0.75, FADE, start=spin)
    if pupil == 'dot':
        s += f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.2f}" fill="{INK}"/>'
        if shine:
            s += f'<circle cx="{px - 0.32 * pr:.1f}" cy="{py - 0.36 * pr:.1f}" r="{pr * 0.3 * shine:.2f}" fill="{WHITE}"/>'
    elif pupil == 'spiral':
        s += spiral(cx, EY, 3, INNER * 0.92, 3.4, SW * 0.85, start=spin)
        s += f'<circle cx="{cx}" cy="{EY}" r="{SW * 0.7:.2f}" fill="{INK}"/>'
    elif pupil == 'star':
        s += f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.2f}" fill="{INK}"/>'
        s += star4(px - 0.18 * pr, py - 0.22 * pr, pr * 0.62, WHITE) + star4(px + 0.42 * pr, py + 0.42 * pr, pr * 0.2, WHITE)
    elif pupil == 'moon':
        s += (f'<defs><mask id="m{i}"><rect x="{cx - R}" y="{EY - R}" width="{2 * R}" height="{2 * R}" fill="#FFFFFF"/>'
              f'<circle cx="{px + pr * 0.42:.1f}" cy="{py - pr * 0.3:.1f}" r="{pr * 0.82:.2f}" fill="#000000"/></mask></defs>'
              f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.2f}" fill="{INK}" mask="url(#m{i})"/>')
    elif pupil == 'pause':
        bw, bh = pr * 0.26, pr * 0.95
        s += (f'<circle cx="{px:.1f}" cy="{py:.1f}" r="{pr:.2f}" fill="{INK}"/>'
              f'<rect x="{px - bw * 1.35:.1f}" y="{py - bh / 2:.1f}" width="{bw:.1f}" height="{bh:.1f}" rx="{bw * 0.35:.1f}" fill="{WHITE}"/>'
              f'<rect x="{px + bw * 0.35:.1f}" y="{py - bh / 2:.1f}" width="{bw:.1f}" height="{bh:.1f}" rx="{bw * 0.35:.1f}" fill="{WHITE}"/>')
    if lid:
        ly = EY - R + 2 * R * lid
        k = R * 0.22
        s += (f'<path d="M{cx - R} {EY - R - 4} L{cx + R} {EY - R - 4} L{cx + R} {ly:.1f} '
              f'Q{cx} {ly + k:.1f} {cx - R} {ly:.1f} Z" fill="{LID}"/>')
        s += (f'<path d="M{cx - R} {ly:.1f} Q{cx} {ly + k:.1f} {cx + R} {ly:.1f}" fill="none" stroke="{INK}" '
              f'stroke-width="{SW:.2f}" stroke-linecap="round"/>')
    s += '</g>'
    if ring == 'dashed':
        dash = 2 * math.pi * R / 14
        da = f'{dash * 0.6:.2f} {dash * 0.4:.2f}'
        s += (f'<circle cx="{cx}" cy="{EY}" r="{R}" fill="none" stroke="{WHITE}" stroke-width="{SW * 2:.2f}" stroke-dasharray="{da}"/>'
              f'<circle cx="{cx}" cy="{EY}" r="{R}" fill="none" stroke="{INK}" stroke-width="{SW:.2f}" stroke-dasharray="{da}"/>')
    else:
        s += f'<circle cx="{cx}" cy="{EY}" r="{R}" fill="none" stroke="{INK}" stroke-width="{SW:.2f}"/>'
    return s


def outline(cx):
    """White disc behind one eye, reaching OUTLINE past the black ring."""
    return f'<circle cx="{cx}" cy="{EY}" r="{R + SW / 2 + OUTLINE:.2f}" fill="{WHITE}"/>'


def two(left=None, right=None, **kw):
    l, r = dict(kw, **(left or {})), dict(kw, **(right or {}))
    # Both outlines go first so neither covers the other eye where the rings touch.
    edge = ''.join(outline(cx) for cx, o in ((EX[0], l), (EX[1], r)) if o.get('ring', 'solid') == 'solid')
    return edge + eye(EX[0], **l) + eye(EX[1], **r)


# name, art. Count states first, in count order.
STATES = [
    ('bright', lambda: two()),                                                   # 0-49   (was Ready)
    ('locked-in', lambda: two(look=(0, 0), shine=0.5, lid=0.14)),                # 50-99  (was Strained)
    ('glazed', lambda: two(look=(0, 0.6), shine=0, lid=0.4, pscale=1.06)),       # 100-149 (was Injured)
    ('drifting', lambda: two(left=dict(look=(-2.2, 1.2), spin=0.4), right=dict(look=(2.2, -0.6), spin=2.4),
                             shine=0, lid=0.34, pscale=0.55, swirl=1.6)),        # 150-199 (was Queasy)
    ('spiral', lambda: two(left=dict(spin=0.0), right=dict(spin=math.pi), pupil='spiral')),  # 200+ (was Vomiting)
    ('recovering', lambda: two(look=(0, 0.4), shine=0.55, lid=0.3, tail=True, left=dict(spin=3.6), right=dict(spin=0.4))),
    ('victorious', lambda: two(pupil='star')),
    ('not-watching', lambda: two(pupil='none', ring='dashed')),
    ('sleep-routine', lambda: two(pupil='moon', look=(-1, -1))),
    ('daily-limit', lambda: two(pupil='pause', look=(0, 0))),
]


def svg(body):
    x, y, w, h = VIEW
    return (f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="{x} {y} {w} {h}" width="{w}" height="{h}">'
            f'{body}</svg>\n')


def render_png(svg_path: Path, png_path: Path, width: int):
    x, y, w, h = VIEW
    height = round(width * h / w)
    with tempfile.TemporaryDirectory() as tmp:
        page = Path(tmp) / 'page.html'
        page.write_text(f'<html><body style="margin:0;background:transparent">'
                        f'<img src="{svg_path.as_uri()}" width="{width}" height="{height}" style="display:block"></body></html>',
                        encoding='utf-8')
        shot = Path(tmp) / 'shot.png'
        args = [str(EDGE), '--headless=new', '--disable-gpu', '--hide-scrollbars', '--no-first-run',
                f'--user-data-dir={Path(tmp) / "profile"}', '--default-background-color=00000000',
                f'--screenshot={shot}', f'--window-size={width},{height}', page.as_uri()]
        for attempt in range(3):  # headless Edge occasionally hangs; a fresh run usually succeeds
            try:
                subprocess.run(args, check=True, capture_output=True, timeout=60)
                break
            except subprocess.TimeoutExpired:
                if attempt == 2:
                    raise
        im = Image.open(shot).convert('RGBA').crop((0, 0, width, height))
        im.save(png_path, optimize=True)


def main():
    OUT.mkdir(parents=True, exist_ok=True)
    for name, art in STATES:
        path = OUT / f'rook-eyes-{name}.svg'
        path.write_text(svg(art()), encoding='utf-8')
        for wpx in PNG_WIDTHS:
            render_png(path, OUT / f'rook-eyes-{name}-{wpx}.png', wpx)
        print(path.name)


if __name__ == '__main__':
    main()
