"""Bramble's skeleton and in-place performances, in Y-up metres with +Z forward.

The hoof trajectory is authored in floor space. Solving the leg back from the
hoof lets a contact remain still in the room as the character advances.
"""

from math import atan2, cos, hypot, pi, sin, sqrt, tau


BONES = [
    ("Root", None, (0.0, 0.0, 0.0)),
    ("Body", "Root", (0.0, 1.0, 0.0)),
    ("Neck", "Body", (0.0, 1.19, 0.46)),
    ("Head", "Neck", (0.0, 1.67, 0.88)),
    ("EarL", "Head", (0.105, 1.88, 0.89)),
    ("EarR", "Head", (-0.105, 1.88, 0.89)),
    ("LidL", "Head", (0.199, 1.69, 1.046)),
    ("LidR", "Head", (-0.199, 1.69, 1.046)),
    ("Tail", "Body", (0.0, 1.20, -0.79)),
    ("TailTip", "Tail", (0.0, 0.82, -1.04)),
]
for side, sign in (("L", 1), ("R", -1)):
    front, hind = side + "F", side + "H"
    BONES.extend([
        (front + "Upper", "Body", (sign * 0.220, 1.080, 0.505)),
        (front + "Lower", front + "Upper", (sign * 0.245, 0.565, 0.505)),
        (front + "Pastern", front + "Lower", (sign * 0.245, 0.205, 0.520)),
        (hind + "Upper", "Body", (sign * 0.220, 1.090, -0.520)),
        (hind + "Stifle", hind + "Upper", (sign * 0.247, 0.770, -0.330)),
        (hind + "Lower", hind + "Stifle", (sign * 0.248, 0.490, -0.730)),
        (hind + "Pastern", hind + "Lower", (sign * 0.249, 0.195, -0.640)),
    ])

REST = {name: position for name, _, position in BONES}
PARENT = {name: parent for name, parent, _ in BONES}
LEG_NAMES = ("LF", "RH", "RF", "LH")
SOLE_Z = {"F": 0.560, "H": -0.600}

# Period in the imported clip, distance per complete stride, stance fraction, hoof lift.
GAITS = {
    "Walk": (0.96, 1.12, 0.62, 0.119),
    "Trot": (0.68, 1.94, 0.42, 0.195),
}
# At a walk each landing is a distinct beat: LH, LF, RH, RF.
# At a trot LF and RH share a beat, followed by RF and LH.
PHASES = {
    "Walk": {"LH": 0.0, "LF": 0.75, "RH": 0.50, "RF": 0.25},
    "Trot": {"LH": 0.512, "LF": 0.0, "RH": 0.012, "RF": 0.5},
}


def rotation(x=0.0, y=0.0, z=0.0):
    """Quaternion for local roll first, then pitch and yaw (Y * X * Z)."""
    sx, cx = sin(x / 2), cos(x / 2)
    sy, cy = sin(y / 2), cos(y / 2)
    sz, cz = sin(z / 2), cos(z / 2)
    return (cy * sx * cz + sy * cx * sz, sy * cx * cz - cy * sx * sz,
            cy * cx * sz - sy * sx * cz, cy * cx * cz + sy * sx * sz)


def local_rest(name):
    origin = REST[name]
    parent = REST[PARENT[name]]
    return tuple(a - b for a, b in zip(origin, parent))


def yz_rotate(point, angle):
    y, z = point
    return (cos(angle) * y - sin(angle) * z, sin(angle) * y + cos(angle) * z)


def sub(a, b):
    return (a[0] - b[0], a[1] - b[1])


def add(a, b):
    return (a[0] + b[0], a[1] + b[1])


def smooth(t):
    t = max(0.0, min(1.0, t))
    return t * t * (3.0 - 2.0 * t)


def pulse(t, start, peak, end):
    if not start < t < end:
        return 0.0
    if t < peak:
        return smooth((t - start) / (peak - start))
    return smooth((end - t) / (end - peak))


def footfall(gait, phase):
    """Relative forward travel, floor clearance and toe roll for one hoof."""
    _, stride, stance, lift = GAITS[gait]
    sweep = stride * stance
    if phase <= stance:
        u = phase / stance
        forward = sweep * (0.5 - u)
        roll = 0.32 * smooth((u - 0.72) / 0.28)
        return forward, 0.083 * sin(roll), roll
    u = (phase - stance) / (1.0 - stance)
    # Hermite end tangents continue the body's forward velocity through takeoff
    # and landing, removing the visible hesitation of a sinusoidal foot cycle.
    reverse_tangent = u * (u - 1.0) * (2.0 * u - 1.0)
    forward = sweep * (smooth(u) - 0.5) - stride * (1.0 - stance) * reverse_tangent
    arc = sin(pi * u) ** 1.65
    roll = 0.32 * (1.0 - smooth(u)) + (0.25 if gait == "Walk" else 0.47) * arc
    return forward, lift * arc + 0.083 * sin(roll), roll


def knee_between(hip, end, thigh, shin):
    """Forward-bending carpus or stifle, using two fixed anatomical lengths."""
    axis = sub(end, hip)
    distance = max(hypot(*axis), 1e-7)
    unit = (axis[0] / distance, axis[1] / distance)
    at_joint = (thigh * thigh - shin * shin + distance * distance) / (2 * distance)
    height = sqrt(max(0.0, thigh * thigh - at_joint * at_joint))
    return (hip[0] + unit[0] * at_joint + unit[1] * height,
            hip[1] + unit[1] * at_joint - unit[0] * height)


def angle_between(rest, posed):
    return atan2(rest[1], -rest[0]) - atan2(posed[1], -posed[0])


def solve_leg(pose, limb, phase, gait, body_y, body_z, pitch):
    is_front = limb[1] == "F"
    parts = ["Upper", "Lower", "Pastern"] if is_front else ["Upper", "Stifle", "Lower", "Pastern"]
    names = [limb + suffix for suffix in parts]
    rests = [REST[name][1:] for name in names]
    sole = (0.0, SOLE_Z[limb[1]])
    forward, height, hoof_roll = (0.0, 0.0, 0.0) if gait == "Idle" else footfall(gait, phase)

    # Bring the fixed floor target into the moving body's coordinate frame.
    body_origin = (body_y, body_z)
    contact = add(yz_rotate(sub((height, sole[1] + forward), body_origin), -pitch), (1.0, 0.0))
    hoof_local_pitch = hoof_roll - pitch
    pastern = sub(contact, yz_rotate(sub(sole, rests[-1]), hoof_local_pitch))

    start = rests[0]
    if is_front:
        # A horse's scapula glides along its rib cage as its foreleg reaches.
        shoulder_glide = 0.36 * forward
        end = pastern
    else:
        shoulder_glide = 0.055 * forward
        # Let the cannon come under the stifle during recovery, while the
        # hock remains behind it. The foreleg solves the analogous joint freely.
        cannon_pitch = -0.44 * forward - 1.62 * height - pitch
        end = sub(pastern, yz_rotate(sub(rests[3], rests[2]), cannon_pitch))
    thigh = hypot(*sub(rests[1], rests[0]))
    shin = hypot(*sub(rests[2], rests[1]))
    hip_z = start[1] + shoulder_glide
    reach = thigh + shin - 0.002
    # A small scapular drop keeps a reaching forefoot in contact without
    # hyperextending the knee. The sphere intersection then has a real solution.
    reachable_y = end[0] + sqrt(max(0.0, reach * reach - (end[1] - hip_z) ** 2))
    hip = (min(start[0], reachable_y), hip_z)
    middle = knee_between(hip, end, thigh, shin)
    points = [hip, middle, end] if is_front else [hip, middle, end, pastern]

    lx, ly, lz = local_rest(names[0])
    pose[(names[0], "translation")] = (lx, ly + hip[0] - start[0], lz + shoulder_glide)
    parent_angle = 0.0
    for i in range(len(names) - 1):
        global_angle = angle_between(sub(rests[i + 1], rests[i]), sub(points[i + 1], points[i]))
        pose[(names[i], "rotation")] = rotation(global_angle - parent_angle)
        parent_angle = global_angle
    pose[(names[-1], "rotation")] = rotation(hoof_local_pitch - parent_angle)


def sample(gait, phase):
    # Use exactly the first pose at both ends of the loop.
    phase %= 1.0
    turn = tau * phase
    if gait == "Idle":
        body_y = 0.993 + 0.0030 * sin(2 * turn) + 0.0012 * sin(3 * turn)
        body_z = 0.0038 * sin(turn)
        pitch = 0.0028 * sin(2 * turn - 0.3)
        ear_listen = pulse(phase, 0.24, 0.31, 0.46)
        ear_return = pulse(phase, 0.59, 0.64, 0.74)
        tail_sweep = pulse(phase, 0.39, 0.47, 0.57) - 0.55 * pulse(phase, 0.52, 0.60, 0.73)
        tail_follow = pulse(phase, 0.41, 0.50, 0.61) - 0.52 * pulse(phase, 0.56, 0.64, 0.76)
        neck = (0.016 * sin(2 * turn - 0.18), 0.051 * sin(turn) + 0.031 * ear_listen, 0.012 * sin(turn))
        head = (0.020 * sin(2 * turn - 0.35), 0.036 * sin(turn - 0.28), -0.011 * sin(turn))
        ear_l = (-0.13 * ear_listen, 0.45 * ear_listen, -0.30 * ear_listen)
        ear_r = (-0.11 * ear_return, -0.36 * ear_return, 0.27 * ear_return)
        tail = (-0.026 * sin(2 * turn), 0.31 * tail_sweep + 0.052 * sin(turn), 0.10 * tail_sweep)
        tail_tip = (0.036 * sin(2 * turn - 0.51), 0.18 * tail_follow, 0.18 * tail_follow)
        blink = max(pulse(phase, 0.181, 0.192, 0.212), pulse(phase, 0.795, 0.806, 0.828))
    else:
        trot = gait == "Trot"
        beat = 2 * turn
        body_y = (0.952 if trot else 0.977) - (0.034 if trot else 0.015) * cos(beat - 2.2)
        body_z = (0.013 if trot else 0.009) * sin(beat - 0.35)
        pitch = (0.020 if trot else 0.019) * sin(beat - 0.6)
        amplitude = 0.036 if trot else 0.048
        neck = (amplitude * sin(beat - 0.74), 0.020 * sin(turn), 0.009 * sin(turn))
        head = (-0.65 * amplitude * sin(beat - 0.98), -0.010 * sin(turn), 0.006 * cos(turn))
        ear_l = (0.043 * sin(beat - 1.1), 0.029 * sin(turn), -0.038)
        ear_r = (0.040 * sin(beat - 1.25), -0.025 * sin(turn + 0.4), 0.028)
        tail = (0.055 * sin(beat - 1.1), 0.11 * sin(turn - 0.35), 0.07 * sin(turn - 0.55))
        tail_tip = (0.065 * sin(beat - 1.55), 0.12 * sin(turn - 0.95), 0.07 * sin(turn - 1.05))
        blink = 0.0

    pose = {
        ("Body", "translation"): (0.0, body_y, body_z),
        ("Body", "rotation"): rotation(pitch),
        ("Neck", "rotation"): rotation(*neck),
        ("Head", "rotation"): rotation(*head),
        ("EarL", "rotation"): rotation(*ear_l),
        ("EarR", "rotation"): rotation(*ear_r),
        ("Tail", "rotation"): rotation(*tail),
        ("TailTip", "rotation"): rotation(*tail_tip),
    }
    for lid in ("LidL", "LidR"):
        x, y, z = local_rest(lid)
        pose[(lid, "translation")] = (x, y - 0.032 * blink, z)
    for limb in LEG_NAMES:
        leg_phase = (phase + PHASES.get(gait, {}).get(limb, 0.0)) % 1.0
        solve_leg(pose, limb, leg_phase, gait, body_y, body_z, pitch)
    return pose


def clips():
    """glTF channels as (bone, path, times, values), including a closed final key."""
    result = {}
    for name, duration, count in (("Idle", 6.2, 186), ("Walk", GAITS["Walk"][0], 48), ("Trot", GAITS["Trot"][0], 48)):
        times = [round(duration * i / count, 7) for i in range(count + 1)]
        frames = [sample(name, i / count) for i in range(count + 1)]
        result[name] = [(bone, path, times, [frame[(bone, path)] for frame in frames])
                        for bone, path in frames[0]]
    return result
