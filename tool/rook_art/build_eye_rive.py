"""Build Rook's animated Paper eyes as one Rive file (user decision 2026-12-13).

The pink brain is replaced in the app by the Paper eye states. This script
writes a Rive CLI project (RML) under tool/rook_art/eyes_rive/ from the same
geometry as tool/rook_art/export_eye_states.py, so the .riv and the static
SVG fallbacks match.

One artboard, "Eyes", holds eight pose groups. The "Rook" state machine has
one number input, "pose", which picks the group:

    0 Ready (Bright)        4 Vomiting (Spiral)
    1 Strained (Locked in)  5 Recovering
    2 Injured (Glazed)      6 Victorious
    3 Queasy (Drifting)     7 Sleeping (Not watching)

Each pose loops a small eye-only motion: blinks, a drooping lid, turning
spirals, pulsing stars or slowly turning dashed rings.

Run:
    python tool/rook_art/build_eye_rive.py            # write the RML project
    rive tool/rook_art/eyes_rive --verify             # compile check
    rive tool/rook_art/eyes_rive --screenshot=x.png   # render one frame
    rive tool/rook_art/eyes_rive --publish            # write assets/rook/rook-eyes.riv
"""
import math
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
PROJECT = ROOT / 'tool' / 'rook_art' / 'eyes_rive'

# Geometry shared with export_eye_states.py (SVG user units).
INK, WHITE, LID, FADE = 'FF000000', 'FFFFFFFF', 'FFE6E6E6', 'FF9E9E9E'
SVG_EX, SVG_EY, R = (166, 346), 190, 86
SW = R * 0.13
PR = R * 0.70
INNER = R - SW / 2
OUTLINE = SW * 0.5
VIEW = (64, 92, 384, 196)

EX = tuple(x - VIEW[0] for x in SVG_EX)
EY = SVG_EY - VIEW[1]
FPS = 60
# Preview only: ROOK_EYES_PREVIEW_POSE=3 starts the machine on pose 3 for --screenshot.
PREVIEW_POSE = int(os.environ.get('ROOK_EYES_PREVIEW_POSE', '0'))

POSES = ['Ready', 'Strained', 'Injured', 'Queasy', 'Vomiting', 'Recovering', 'Victorious', 'Sleeping']

_next = iter(range(100, 100_000))


def new_id():
    return f'0:{next(_next)}'


def f(v):
    return f'{v:.3f}'.rstrip('0').rstrip('.')


class Scene:
    def __init__(self):
        self.keys = {}  # pose index -> list of (object id, property key, [(frame, value)])

    def key(self, pose, obj, prop, frames):
        self.keys.setdefault(pose, []).append((obj, prop, frames))


# ---------- shapes ----------

def ellipse_shape(name, x, y, r, fill=None, stroke=None, thickness=0.0, sid=None, extra=''):
    sid = sid or new_id()
    paints = ''
    if fill:
        paints += f'<Fill name="Fill"><SolidColor colorValue="{fill}" name="Color"/></Fill>'
    if stroke:
        paints += (f'<Stroke thickness="{f(thickness)}" name="Stroke">'
                   f'<SolidColor colorValue="{stroke}" name="Color"/>{extra}</Stroke>')
    return (f'<Shape x="{f(x)}" y="{f(y)}" name="{name}" id="{sid}">'
            f'<Ellipse width="{f(2 * r)}" height="{f(2 * r)}" originX="0.5" originY="0.5" name="Path"/>'
            f'{paints}</Shape>'), sid


def polyline_shape(name, x, y, pts, color, width, rotation=0.0, sid=None):
    sid = sid or new_id()
    verts = ''.join(f'<StraightVertex x="{f(px)}" y="{f(py)}"/>' for px, py in pts)
    return (f'<Shape x="{f(x)}" y="{f(y)}" rotation="{f(rotation)}" name="{name}" id="{sid}">'
            f'<PointsPath isClosed="false" name="Path">{verts}</PointsPath>'
            f'<Stroke thickness="{f(width)}" cap="round" join="round" name="Stroke">'
            f'<SolidColor colorValue="{color}" name="Color"/></Stroke></Shape>'), sid


def spiral_points(r0, r1, turns):
    n = int(48 * turns) + 2
    out = []
    for k in range(n):
        t = k / (n - 1)
        a = t * turns * 2 * math.pi
        rr = r0 + (r1 - r0) * t
        out.append((rr * math.cos(a), rr * math.sin(a)))
    return out


def lid_shapes(lid):
    """Upper lid: grey fill above a curved black edge. Coordinates relative to the eye centre."""
    ly = -R + 2 * R * lid
    k = R * 0.22
    cy = ly + 2 * k / 3
    out_rot = math.atan2(cy - ly, -R / 3 - R)        # from (R, ly) toward (R/3, cy)
    out_dist = math.hypot(R - R / 3, cy - ly)
    in_rot = math.atan2(cy - ly, R / 3 - (-R) - 0)   # from (-R, ly) toward (-R/3, cy)
    in_rot = math.atan2(cy - ly, (-R / 3) - (-R))
    fill = (f'<Shape name="Lid Fill" id="{new_id()}"><PointsPath isClosed="true" isClockwise="true" name="Path">'
            f'<StraightVertex x="{f(-R)}" y="{f(-R - 4)}"/>'
            f'<StraightVertex x="{f(R)}" y="{f(-R - 4)}"/>'
            f'<CubicDetachedVertex x="{f(R)}" y="{f(ly)}" inRotation="{f(-math.pi / 2)}" inDistance="0" '
            f'outRotation="{f(out_rot)}" outDistance="{f(out_dist)}"/>'
            f'<CubicDetachedVertex x="{f(-R)}" y="{f(ly)}" inRotation="{f(in_rot)}" inDistance="{f(out_dist)}" '
            f'outRotation="{f(-math.pi / 2)}" outDistance="0"/>'
            f'</PointsPath><Fill name="Fill"><SolidColor colorValue="{LID}" name="Color"/></Fill></Shape>')
    edge = (f'<Shape name="Lid Edge" id="{new_id()}"><PointsPath isClosed="false" name="Path">'
            f'<CubicDetachedVertex x="{f(-R)}" y="{f(ly)}" inRotation="{f(math.pi)}" inDistance="0" '
            f'outRotation="{f(in_rot)}" outDistance="{f(out_dist)}"/>'
            f'<CubicDetachedVertex x="{f(R)}" y="{f(ly)}" inRotation="{f(out_rot)}" inDistance="{f(out_dist)}" '
            f'outRotation="0" outDistance="0"/>'
            f'</PointsPath><Stroke thickness="{f(SW)}" cap="round" name="Stroke">'
            f'<SolidColor colorValue="{INK}" name="Color"/></Stroke></Shape>')
    return edge + fill  # edge first = drawn on top


def star_shape(x, y, r, color):
    sid = new_id()
    return (f'<Shape x="{f(x)}" y="{f(y)}" name="Star" id="{sid}">'
            f'<Star width="{f(2 * r)}" height="{f(2 * r)}" points="4" innerRadius="0.42" originX="0.5" originY="0.5" name="Path"/>'
            f'<Fill name="Fill"><SolidColor colorValue="{color}" name="Color"/></Fill></Shape>'), sid


def rect_shape(x, y, w, h, radius, color):
    return (f'<Shape x="{f(x)}" y="{f(y)}" name="Bar" id="{new_id()}">'
            f'<Rectangle width="{f(w)}" height="{f(h)}" originX="0.5" originY="0.5" cornerRadiusTL="{f(radius)}" name="Path"/>'
            f'<Fill name="Fill"><SolidColor colorValue="{color}" name="Color"/></Fill></Shape>')


# ---------- one eye ----------

def eye(scene, pose, cx, look=(-2, -2), lid=None, pupil='dot', pscale=1.0, shine=1.0, swirl=0.0,
        ring='solid', tail=False, spin=0.0, blink=None):
    """Returns RML for one eye centred at (cx, EY) plus ids worth animating."""
    ids = {}
    px, py = look[0] * R * 0.1, look[1] * R * 0.1
    pr = PR * pscale

    # Interior, top first.
    inner = ''
    if blink:
        bid = new_id()
        ids['blink'] = bid
        inner += (f'<Shape x="0" y="{f(-R - 2)}" scaleY="0" name="Blink Lid" id="{bid}">'
                  f'<Rectangle width="{f(2 * R + 4)}" height="{f(2 * R + 4)}" originX="0.5" originY="0" name="Path"/>'
                  f'<Fill name="Fill"><SolidColor colorValue="{LID}" name="Color"/></Fill></Shape>')
    if lid:
        lid_id = new_id()
        ids['lid'] = lid_id
        inner += f'<Node name="Lid" id="{lid_id}">{lid_shapes(lid)}</Node>'

    look_id = new_id()
    ids['look'] = look_id
    look_body = ''
    if pupil == 'dot':
        if shine:
            s, _ = ellipse_shape('Shine', -0.32 * pr, -0.36 * pr, pr * 0.3 * shine, fill=WHITE)
            look_body += s
        s, _ = ellipse_shape('Pupil', 0, 0, pr, fill=INK)
        look_body += s
    elif pupil == 'star':
        big, ids['star'] = star_shape(-0.18 * pr, -0.22 * pr, pr * 0.62, WHITE)
        small, ids['star2'] = star_shape(0.42 * pr, 0.42 * pr, pr * 0.2, WHITE)
        look_body += small + big + ellipse_shape('Pupil', 0, 0, pr, fill=INK)[0]
    elif pupil == 'moon':
        look_body += ellipse_shape('Moon Cut', pr * 0.42, -pr * 0.3, pr * 0.82, fill=WHITE)[0]
        look_body += ellipse_shape('Pupil', 0, 0, pr, fill=INK)[0]
    elif pupil == 'pause':
        bw, bh = pr * 0.26, pr * 0.95
        look_body += rect_shape(-bw * 0.85, 0, bw, bh, bw * 0.35, WHITE)
        look_body += rect_shape(bw * 0.85, 0, bw, bh, bw * 0.35, WHITE)
        look_body += ellipse_shape('Pupil', 0, 0, pr, fill=INK)[0]
    if swirl:
        s, ids['swirl'] = polyline_shape('Swirl', 0, 0, spiral_points(pr * 0.9, INNER * 0.98, swirl),
                                         INK, SW * 0.75, rotation=spin)
        look_body += s
    if tail:
        s, ids['tail'] = polyline_shape('Tail', 0, 0, spiral_points(pr * 1.05, INNER * 0.95, 0.7),
                                        FADE, SW * 0.75, rotation=spin)
        look_body += s
    inner += f'<Node x="{f(px)}" y="{f(py)}" name="Look" id="{look_id}">{look_body}</Node>'

    if pupil == 'spiral':
        dot, _ = ellipse_shape('Spiral Centre', 0, 0, SW * 0.7, fill=INK)
        s, ids['spiral'] = polyline_shape('Spiral', 0, 0, spiral_points(3, INNER * 0.92, 3.4),
                                          INK, SW * 0.85, rotation=spin)
        inner += dot + s

    inner += ellipse_shape('Eye White', 0, 0, INNER, fill=WHITE)[0]

    clip_id = new_id()
    clip = (f'<Shape name="Eye Clip" id="{clip_id}">'
            f'<Ellipse width="{f(2 * INNER)}" height="{f(2 * INNER)}" originX="0.5" originY="0.5" name="Path"/></Shape>')

    if ring == 'dashed':
        dash = 2 * math.pi * R / 14
        dashes = (f'<DashPath name="Dashes"><Dash length="{f(dash * 0.6)}" name="On"/>'
                  f'<Dash length="{f(dash * 0.4)}" name="Off"/></DashPath>')
        rid = new_id()
        ids['ring'] = rid
        ring_rml = (f'<Shape name="Ring" id="{rid}">'
                    f'<Ellipse width="{f(2 * R)}" height="{f(2 * R)}" originX="0.5" originY="0.5" name="Path"/>'
                    f'<Stroke thickness="{f(SW * 2)}" name="Halo"><SolidColor colorValue="{WHITE}" name="Color"/>{dashes}</Stroke>'
                    f'<Stroke thickness="{f(SW)}" name="Stroke"><SolidColor colorValue="{INK}" name="Color"/>'
                    f'{dashes.replace("Dashes", "Dashes Ink")}</Stroke></Shape>')
    else:
        ring_rml = ellipse_shape('Ring', 0, 0, R, stroke=INK, thickness=SW)[0]

    body = (f'<Node x="{f(cx)}" y="{f(EY)}" name="Eye" id="{new_id()}">'
            f'{ring_rml}'
            f'<Node name="Inside" id="{new_id()}">{inner}<ClippingShape sourceId="{clip_id}" name="Clip"/></Node>'
            f'{clip}</Node>')
    return body, ids


def outline(cx):
    return ellipse_shape('Outline', cx, EY, R + SW / 2 + OUTLINE, fill=WHITE)[0]


def pose_group(scene, index, left=None, right=None, **kw):
    l, r = dict(kw, **(left or {})), dict(kw, **(right or {}))
    lb, lids = eye(scene, index, EX[0], **l)
    rb, rids = eye(scene, index, EX[1], **r)
    edges = ''.join(outline(cx) for cx, o in ((EX[0], l), (EX[1], r)) if o.get('ring', 'solid') == 'solid')
    gid = new_id()
    rml = (f'<Node opacity="{1 if index == 0 else 0}" name="{POSES[index]}" id="{gid}">'
           f'{lb}{rb}{edges}</Node>')
    return rml, gid, (lids, rids)


# ---------- motion ----------

def blink_keys(scene, pose, ids, at, length):
    for eye_ids in ids:
        scene.key(pose, eye_ids['blink'], 17, [(0, 0), (at, 0), (at + 5, 1), (at + 8, 1), (at + 13, 0), (length, 0)])


def build():
    scene = Scene()
    groups = []
    lengths = {}

    # 0 Ready: blink every 4 s, glance left at 1.3 s.
    rml, gid, ids = pose_group(scene, 0, blink=True)
    groups.append((rml, gid)); lengths[0] = 240
    blink_keys(scene, 0, ids, 200, 240)
    for e in ids:
        base_x = -2 * R * 0.1
        scene.key(0, e['look'], 13, [(0, base_x), (70, base_x), (84, base_x - 6), (140, base_x - 6), (154, base_x), (240, base_x)])

    # 1 Strained: steady stare, slow blink every 5 s.
    rml, gid, ids = pose_group(scene, 1, look=(0, 0), shine=0.5, lid=0.14, blink=True)
    groups.append((rml, gid)); lengths[1] = 300
    blink_keys(scene, 1, ids, 250, 300)

    # 2 Injured: heavy lid sinks and lifts, one long blink.
    rml, gid, ids = pose_group(scene, 2, look=(0, 0.6), shine=0, lid=0.4, pscale=1.06, blink=True)
    groups.append((rml, gid)); lengths[2] = 360
    for e in ids:
        scene.key(2, e['lid'], 14, [(0, 0), (150, 9), (300, 0), (360, 0)])
    blink_keys(scene, 2, ids, 320, 360)

    # 3 Queasy: swirls turn slowly, pupils drift.
    rml, gid, ids = pose_group(scene, 3, left=dict(look=(-2.2, 1.2), spin=0.4), right=dict(look=(2.2, -0.6), spin=2.4),
                               shine=0, lid=0.34, pscale=0.55, swirl=1.6)
    groups.append((rml, gid)); lengths[3] = 360
    for e, spin in zip(ids, (0.4, 2.4)):
        scene.key(3, e['swirl'], 15, [(0, spin), (360, spin + 2 * math.pi)])
    for e, (lx, ly) in zip(ids, ((-2.2, 1.2), (2.2, -0.6))):
        bx, by = lx * R * 0.1, ly * R * 0.1
        scene.key(3, e['look'], 13, [(0, bx), (90, bx + 5), (180, bx), (270, bx - 5), (360, bx)])
        scene.key(3, e['look'], 14, [(0, by), (90, by - 4), (180, by), (270, by + 4), (360, by)])

    # 4 Vomiting: spirals spin.
    rml, gid, ids = pose_group(scene, 4, left=dict(spin=0.0), right=dict(spin=math.pi), pupil='spiral')
    groups.append((rml, gid)); lengths[4] = 180
    for e, spin in zip(ids, (0.0, math.pi)):
        scene.key(4, e['spiral'], 15, [(0, spin), (180, spin + 2 * math.pi)])

    # 5 Recovering: the grey tail unwinds and fades, then the eyes blink.
    rml, gid, ids = pose_group(scene, 5, look=(0, 0.4), shine=0.55, lid=0.3, tail=True,
                               left=dict(spin=3.6), right=dict(spin=0.4), blink=True)
    groups.append((rml, gid)); lengths[5] = 240
    for e, spin in zip(ids, (3.6, 0.4)):
        scene.key(5, e['tail'], 15, [(0, spin), (240, spin - math.pi)])
        scene.key(5, e['tail'], 18, [(0, 1), (120, 0.35), (240, 1)])
    blink_keys(scene, 5, ids, 200, 240)

    # 6 Victorious: star shines pulse and twinkle.
    rml, gid, ids = pose_group(scene, 6, pupil='star')
    groups.append((rml, gid)); lengths[6] = 120
    for e in ids:
        for prop in (16, 17):
            scene.key(6, e['star'], prop, [(0, 1), (60, 1.18), (120, 1)])
            scene.key(6, e['star2'], prop, [(0, 1.2), (60, 0.7), (120, 1.2)])
        scene.key(6, e['star'], 15, [(0, 0), (60, 0.25), (120, 0)])

    # 7 Sleeping: no pupils, dashed rings turn slowly.
    rml, gid, ids = pose_group(scene, 7, pupil='none', ring='dashed')
    groups.append((rml, gid)); lengths[7] = 600
    for e, d in zip(ids, (1, -1)):
        scene.key(7, e['ring'], 15, [(0, 0), (600, d * 2 * math.pi / 7)])

    return scene, groups, lengths


def write():
    scene, groups, lengths = build()
    machine_id, layer_id, input_id, style_id = new_id(), new_id(), new_id(), new_id()
    anim_ids = [new_id() for _ in POSES]
    state_ids = [new_id() for _ in POSES]

    states = ''
    for i, sid in enumerate(state_ids):
        trans = ''.join(
            f'<StateTransition stateToId="{state_ids[j]}" duration="150" enableEarlyExit="true">'
            f'<TransitionNumberCondition inputId="{input_id}" opValue="equal" value="{j}"/></StateTransition>'
            for j in range(len(POSES)) if j != i)
        states += f'<AnimationState x="{160 + 200 * i}" y="0" animationId="{anim_ids[i]}" id="{sid}">{trans}</AnimationState>'

    machine = (f'<StateMachine name="Rook" id="{machine_id}">'
               f'<StateMachineNumber name="pose" value="{PREVIEW_POSE}" id="{input_id}"/>'
               f'<StateMachineLayer name="Pose" id="{layer_id}">'
               f'<AnyState x="160" y="-150"/><ExitState x="360" y="-150"/>'
               f'<EntryState x="-40" y="0"><StateTransition stateToId="{state_ids[0]}"/></EntryState>'
               f'{states}</StateMachineLayer></StateMachine>')

    anims = ''
    for i, aid in enumerate(anim_ids):
        body = ''
        for _, gid in groups:
            pass
        # Show only this pose's group.
        for j, (_, gid) in enumerate(groups):
            body += (f'<KeyedObject objectId="{gid}"><KeyedProperty propertyKey="18">'
                     f'<KeyFrameDouble value="{1 if i == j else 0}" interpolationType="hold"/>'
                     f'</KeyedProperty></KeyedObject>')
        by_obj = {}
        for obj, prop, frames in scene.keys.get(i, []):
            by_obj.setdefault(obj, []).append((prop, frames))
        for obj, props in by_obj.items():
            body += f'<KeyedObject objectId="{obj}">'
            for prop, frames in props:
                body += f'<KeyedProperty propertyKey="{prop}">'
                for fr, val in frames:
                    attr = '' if fr == 0 else f' frame="{fr}"'
                    body += f'<KeyFrameDouble value="{f(val)}" interpolationType="linear"{attr}/>'
                body += '</KeyedProperty>'
            body += '</KeyedObject>'
        anims += (f'<LinearAnimation loopValue="loop" duration="{lengths[i]}" fps="{FPS}" '
                  f'name="{POSES[i]}" id="{aid}">{body}</LinearAnimation>')

    # Draw order: first declared is on top, so later poses go first does not matter (only one is visible).
    art = ''.join(rml for rml, _ in groups)
    rml = (f'<Rive version="1" kind="fragment">\n'
           f'<Artboard defaultStateMachineId="{machine_id}" styleId="{style_id}" width="{VIEW[2]}" height="{VIEW[3]}" '
           f'name="Eyes" id="0:2">\n'
           f'{machine}\n<LayoutComponentStyle name="Artboard Style" id="{style_id}"/>\n{anims}\n{art}\n'
           f'</Artboard>\n</Rive>\n')
    PROJECT.mkdir(parents=True, exist_ok=True)
    (PROJECT / 'scene.rml').write_text(rml, encoding='utf-8')
    (PROJECT / 'rive.yaml').write_text(
        'name: rook-eyes\nmain: Eyes\n\noutput:\n  dir: ../../../assets/rook\n', encoding='utf-8')
    print(PROJECT / 'scene.rml')


if __name__ == '__main__':
    write()
