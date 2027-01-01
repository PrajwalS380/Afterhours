#!/usr/bin/env python3
"""Steps of real people out of recorded movements (chapter 72, M-4; sources in docs/kaalvansh/sources.md).
     python -I tools/kv/moves/gaits.py <dir with .bvh> [--list]
   Cuts each recording into whole steps, from the left foot touching the ground until it does so again, and keeps for 32 moments
   how hips, chest, head, arms and feet are held. All in the frame in which the person looks forward: +z ahead, +x to their
   left, y up. Lengths are shares of the leg's length, so they fit every body."""
import os, re, sys
import numpy as np

UNIT = 0.056444            # m in one unit of the CMU recordings
MOMENTS = 32


def rot(axis, deg):
    a = np.radians(deg); c, s = np.cos(a), np.sin(a); o, l = np.zeros_like(a), np.ones_like(a)
    m = {"X": [l, o, o, o, c, -s, o, s, c], "Y": [c, o, s, o, l, o, -s, o, c], "Z": [c, -s, o, s, c, o, o, o, l]}[axis]
    return np.stack(m, -1).reshape(-1, 3, 3)


HALF = ("139", "141", "143")              # filmed 60 times a second, and their files say 120: a stride would take half a second


def read(path):
    """Joint → [rotation in the world, place in the world in m], for each picture; and the pictures a second."""
    text = open(path, errors="replace").read()
    head, body = text.split("MOTION", 1)
    joints, stack, now, end = [], [], None, False
    for line in head.split("\n"):
        w = line.split()
        if not w:
            continue
        if w[0] in ("ROOT", "JOINT"):
            now = {"name": w[1], "up": stack[-1] if stack else None, "order": []}
            joints.append(now)
        elif w[0] == "End":
            end = True
        elif w[0] == "{":
            stack.append(None if end else len(joints) - 1)
        elif w[0] == "}":
            if stack.pop() is None:
                end = False
        elif w[0] == "OFFSET" and not end:
            now["off"] = np.array([float(v) for v in w[1:4]]) * UNIT
        elif w[0] == "CHANNELS" and not end:
            now["order"] = [c for c in w[2:]]
    rate = 1.0 / float(re.search(r"Frame Time:\s*([\d.]+)", body).group(1))
    if os.path.basename(path).split("_")[0] in HALF:
        rate /= 2
    rows = [r for r in body.split("Frame Time", 1)[1].split("\n")[1:] if r.strip()]
    a = np.array([[float(v) for v in r.split()] for r in rows])[1:]          # the first one is a pose with the arms out
    out, i = {}, 0
    for j in joints:
        r = np.repeat(np.eye(3)[None], len(a), 0); at = np.repeat(j["off"][None], len(a), 0).copy()
        for c in j["order"]:
            if c.endswith("position"):
                at[:, "XYZ".index(c[0])] = a[:, i] * UNIT
            else:
                r = r @ rot(c[0], a[:, i])
            i += 1
        if j["up"] is not None:
            R, P = out[joints[j["up"]]["name"]]
            at = P + np.einsum("nij,nj->ni", R, at); r = R @ r
        out[j["name"]] = (r, at)
    return out, rate


def soft(v, rate, s):
    n = max(int(rate * s) | 1, 3); k = np.hanning(n + 2)[1:-1]; k /= k.sum(); half = n // 2
    p = np.concatenate([np.repeat(v[:1], half, 0), v, np.repeat(v[-1:], half, 0)])
    return np.stack([np.convolve(p[:, c], k, "valid") for c in range(v.shape[1])], 1)


def down(j, toe, rate):
    """When this foot stands: low, and hardly moving."""
    p = np.minimum(j["LeftFoot" if toe[0] == "L" else "RightFoot"][1][:, 1] - 0.03, j[toe][1][:, 1])
    v = np.linalg.norm(np.gradient(j[toe][1], axis=0) * rate, axis=1)
    floor = np.percentile(p, 4)
    d = (p < floor + 0.05) & (v < max(0.5, 0.35 * np.percentile(v, 95)))
    n = int(rate * 0.05)                                                    # what is shorter than this is noise
    for want in (True, False):
        e = np.flatnonzero(np.diff(np.concatenate([[not want], d == want, [not want]]).astype(int)))
        for s, t in zip(e[0::2], e[1::2]) if len(e) % 2 == 0 else []:
            if t - s < n and s > 0 and t < len(d):
                d[s:t] = not want
    return d


def steps(path):
    j, rate = read(path)
    leg = np.median(np.linalg.norm(j["LeftUpLeg"][1] - j["LeftLeg"][1], axis=1) + np.linalg.norm(j["LeftLeg"][1] - j["LeftFoot"][1], axis=1))
    root = (j["LeftUpLeg"][1] + j["RightUpLeg"][1]) / 2
    across = j["LeftUpLeg"][1] - j["RightUpLeg"][1] + 0.6 * (j["LeftArm"][1] - j["RightArm"][1])
    face = soft(np.stack([-across[:, 2], np.zeros(len(across)), across[:, 0]], 1), rate, 0.9)
    yaw = np.unwrap(np.arctan2(face[:, 0], face[:, 2]))
    L, R = down(j, "LeftToeBase", rate), down(j, "RightToeBase", rate)
    lands = np.flatnonzero(~L[:-1] & L[1:]) + 1
    found = []
    for a, b in zip(lands[:-1], lands[1:]):
        long = (b - a) / rate
        if not 0.4 < long < 2.2 or b >= len(root):
            continue
        if abs(yaw[b] - yaw[a]) > 0.30:                                     # turning is another set
            continue
        y = yaw[a] + (yaw[b] - yaw[a]) * np.linspace(0, 1, b - a + 1)
        c, s = np.cos(-y), np.sin(-y)
        to = np.zeros((len(y), 3, 3)); to[:, 0, 0] = c; to[:, 0, 2] = s; to[:, 1, 1] = 1; to[:, 2, 0] = -s; to[:, 2, 2] = c
        go = (root[b] - root[a]) / long
        v = to[0] @ go
        r = slice(a, b + 1); t = np.linspace(0, 1, b - a + 1)
        line = root[a] + (root[b] - root[a]) * t[:, None]                   # an even way: what differs from it is the sway
        ground = min(np.percentile(j["LeftToeBase"][1][r, 1], 5), np.percentile(j["RightToeBase"][1][r, 1], 5))
        q = {"speed": float(np.hypot(v[0], v[2])), "way": float(np.degrees(np.arctan2(v[0], v[2]))), "long": long, "leg": float(leg),
             "duty": float((L[a:b].mean() + R[a:b].mean()) / 2), "from": path.split("/")[-1][:-4]}
        right = np.flatnonzero(~R[a:b] & R[a + 1:b + 1])
        q["right"] = float((right[0] + 1) / (b - a)) if len(right) else -1.0
        cols = {}
        def turn(name): return to @ j[name][0][r]
        def point(name): return np.einsum("nij,nj->ni", to, j[name][1][r] - line)
        hip = np.einsum("nij,nj->ni", to, root[r] - line)
        cols["hips"] = np.stack([hip[:, 0], root[r][:, 1] - ground, hip[:, 2]], 1) / leg
        for part in ("Hips", "Spine1", "Head"):
            cols[part] = turn(part)
        for e, side in (("L", "Left"), ("R", "Right")):
            up = j[side + "ForeArm"][1][r] - j[side + "Arm"][1][r]; fore = j[side + "Hand"][1][r] - j[side + "ForeArm"][1][r]
            chest = np.transpose(turn("Spine1"), (0, 2, 1)) @ to
            for n, w in (("arm", up), ("fore", fore)):
                w = np.einsum("nij,nj->ni", chest, w); cols[n + e] = w / np.linalg.norm(w, axis=1, keepdims=True)
            foot = point(side + "Foot"); foot[:, 1] = j[side + "Foot"][1][r, 1] - ground
            toe = point(side + "ToeBase"); toe[:, 1] = j[side + "ToeBase"][1][r, 1] - ground
            knee = point(side + "Leg"); knee[:, 1] = j[side + "Leg"][1][r, 1] - ground
            cols["foot" + e], cols["toe" + e], cols["knee" + e] = foot / leg, toe / leg, knee / leg
        at = np.linspace(0, 1, MOMENTS + 1)[:-1]
        q["cols"] = {}
        for n, m in cols.items():
            f = m.reshape(len(m), -1)
            q["cols"][n] = np.stack([np.interp(at, t, f[:, c]) for c in range(f.shape[1])], 1)
        q["gap"] = float(np.linalg.norm(cols["hips"][-1] - cols["hips"][0]) + np.linalg.norm(cols["armL"][-1] - cols["armL"][0]) + np.linalg.norm(cols["Hips"][-1] - cols["Hips"][0]))
        found.append(q)
    return found


if __name__ == "__main__":
    import glob
    for f in sorted(glob.glob(sys.argv[1] + "/*.bvh")):
        for q in steps(f):
            print("%-6s way %5.0f  %.2f m/s  %.2f s  stride %.2f m  down %.2f  right %.2f  gap %.2f  leg %.2f" % (q["from"], q["way"], q["speed"], q["long"], q["speed"] * q["long"], q["duty"], q["right"], q["gap"], q["leg"]))
