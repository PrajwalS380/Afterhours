"""No place where somebody ends up inside the stone (K-42, the Lead's rule for K-43 too). Works on a Field of carve.py:
whoever steps or falls off a way must come to a way again or into the open sea. Pits without a way out are filled."""
from collections import deque
import numpy as np

HEAD = 3                                          # cells of air one needs to stand
UP = 1                                            # cells one can step up (one could pull oneself up 2: the mesh is rounder than the cells)


def landing(air):
    """For each cell of air: the row one lands in when falling from it (0: nothing below)."""
    land = np.zeros(air.shape, np.int32)
    for j in range(1, air.shape[1]):
        land[:, j] = np.where(air[:, j] & air[:, j - 1], land[:, j - 1], j)
    return land


def moves(air, land, at):
    """Where one gets with one step from a cell one stands in."""
    i, j, k = at
    for di, dk in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        a, b = i + di, k + dk
        if not (0 <= a < air.shape[0] and 0 <= b < air.shape[2]):
            continue
        for u in range(UP, -1, -1):
            q = j + u
            if q + HEAD <= air.shape[1] and air[a, q:q + HEAD, b].all() and (u == 0 or air[i, j:j + u + HEAD, k].all()):
                yield (a, int(land[a, q, b]), b)
                break


def find(stone, way):
    """stone, way: cells. → [cells one can get to from a way but never leave again]."""
    air = ~stone
    land = landing(air)
    start = [tuple(q) for q in np.argwhere(way & air) if land[tuple(q)] == q[1]]
    seen = set(start)
    back = {}
    todo = deque(start)
    while todo:
        at = todo.popleft()
        for to in moves(air, land, at):
            back.setdefault(to, []).append(at)
            if to not in seen:
                seen.add(to)
                todo.append(to)
    e = (air.shape[0] - 1, air.shape[2] - 1)
    good = set(start) | {q for q in seen if q[0] in (0, e[0]) or q[2] in (0, e[1])}
    todo = deque(good)
    while todo:
        for at in back.get(todo.popleft(), ()):
            if at not in good:
                good.add(at)
                todo.append(at)
    return seen - good


def fill(f, way, most=60):
    """Raises the floor of every pit until one can walk out. → how many cells became stone."""
    many = 0
    for _ in range(most):
        bad = find(f.d < 0, way)
        if not bad:
            return many, 0
        for i, j, k in bad:
            f.d[i, j, k] = -0.4 * f.cell
            f.d[i, j + 1, k] = min(f.d[i, j + 1, k], 0.6 * f.cell)
            many += 1
    return many, len(find(f.d < 0, way))


def under_water(f, y):
    """Below the height y nothing hangs over: no hollow is left where nobody would ever look."""
    roofed = np.flip(np.maximum.accumulate(np.flip(f.d < 0, 1), 1), 1)
    f.d = np.where(roofed, np.minimum(f.d, f.y - y), f.d)


def corners(f, most=30):
    """Stones that touch only corner to corner grow together: the net can't draw such a place without folding over itself."""
    many = 0
    for _ in range(most):
        s = f.d < 0
        add = np.zeros_like(s)
        for a, b in ((0, 1), (0, 2), (1, 2)):
            def at(i, j):
                q = [slice(None)] * 3
                q[a] = slice(1, None) if i else slice(None, -1)
                q[b] = slice(1, None) if j else slice(None, -1)
                return tuple(q)
            one = s[at(0, 0)] & s[at(1, 1)] & ~s[at(0, 1)] & ~s[at(1, 0)]
            two = ~s[at(0, 0)] & ~s[at(1, 1)] & s[at(0, 1)] & s[at(1, 0)]
            # of the two holes the one that is nearly stone already
            for m, p, q in ((one, at(0, 1), at(1, 0)), (two, at(0, 0), at(1, 1))):
                first = f.d[p] <= f.d[q]
                add[p] |= m & first
                add[q] |= m & ~first
        # and corner to corner through the middle of a cell
        for sx in (0, 1):
            for sz in (0, 1):
                def at3(i, j, k):
                    return tuple(slice(1, None) if v else slice(None, -1) for v in (i ^ sx, j, k ^ sz))
                rest = [(i, j, k) for i in (0, 1) for j in (0, 1) for k in (0, 1) if (i, j, k) not in ((0, 0, 0), (1, 1, 1))]
                for sign in (True, False):
                    m = (s[at3(0, 0, 0)] == sign) & (s[at3(1, 1, 1)] == sign)
                    for q in rest:
                        m &= s[at3(*q)] != sign
                    if sign:
                        add[at3(1, 0, 0)] |= m
                        add[at3(1, 1, 0)] |= m
                    else:
                        add[at3(0, 0, 0)] |= m
        if not add.any():
            break
        many += int(add.sum())
        f.d[add] = -0.25 * f.cell
    return many
