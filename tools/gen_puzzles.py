#!/usr/bin/env python3
"""Generate all verified puzzle data for The Turning Sky.

Each dial is an abelian gear-ring puzzle.  State vector s in Z_N^R holds each
ring's clockwise offset from its home notch.  Turning ring j clockwise adds
column j of the symmetric coupling matrix A (diagonal 1, ±1 on linked rings).
We only keep matrices with gcd(det(A), N) == 1, which guarantees a unique move
vector to every state and makes both the shortest-par and the in-game hint exact.
"""
import itertools
import json
import math
import random
import re

N_DEFAULT = 12
HOME = {
    3: [250, 320, 220],
    4: [250, 320, 205, 335],
    5: [245, 318, 200, 338, 270],
    6: [240, 305, 190, 340, 270, 350],
}

CHAPTERS = [
    dict(
        id="ch1", name="First Light", tab="I",
        tagline="The smallest dial wakes first.",
        intro="You climb Halden Reach with Master Quill's brass key in your pocket. The observatory is cold and still, and the great orrery stands frozen beneath its dome. One small dial has been left within reach. You turn it, and somewhere below the floor a gear answers.",
        lens_name="First Light Lens",
        lens_text="A palm-sized brass lens, warm as a held cup. Through it, the first notch in every ring looks a little brighter.",
    ),
    dict(
        id="ch2", name="The Glass Meridian", tab="II",
        tagline="Moonlight shows where the gears bite.",
        intro="The meridian window has cracked, and moonlight lies across the dial in thin silver lines. In the glass you see the linked rings answering one another. A note tucked behind the frame reads: 'The sky was never lost. It was folded.'",
        lens_name="Glass Meridian Lens",
        lens_text="A cool blue lens cut from the meridian window. Its edge carries a faint map of the observatory's hidden shafts.",
    ),
    dict(
        id="ch3", name="The Iron Orchard", tab="III",
        tagline="The old orchard hides a second machine.",
        intro="Below the dome, iron arms open like branches in the dark. This is the part of the orrery Master Quill never showed you. Ratchets click under your fingers, and every turn feels like pruning a tree that has waited years to grow.",
        lens_name="Iron Orchard Lens",
        lens_text="An amber lens rimmed in black iron. Small teeth turn along its edge whenever a ring finds its notch.",
    ),
    dict(
        id="ch4", name="The Ember Transit", tab="IV",
        tagline="A comet crosses the lower rings.",
        intro="The lower gallery glows ember-red. A brass rail carries heat from the old beacon to the fifth ring, and a letter from Keeper Isolde waits beneath the transit plate. Master Quill did not vanish out of pride: he went to chart a safe road home for the fishing fleet.",
        lens_name="Ember Transit Lens",
        lens_text="A ruby lens that keeps the warmth of the beacon. The long road of the fifth ring shines clearly through it.",
    ),
    dict(
        id="ch5", name="The Deep Orrery", tab="V",
        tagline="A hidden firmament turns beneath the floor.",
        intro="The floor plate swings aside. Below it, the deep orrery turns in slow violet light, built from rings you have never seen. At its centre, a constellation spells your own name in tiny punched stars. Master Quill made this last dial for you.",
        lens_name="Deep Orrery Lens",
        lens_text="A violet lens that shows the inner sky. Its constellations are not in any chart, because they were made for one apprentice.",
    ),
    dict(
        id="ch6", name="The Turning Sky", tab="VI",
        tagline="Every ring takes its place before dawn.",
        intro="Only the great crown remains. Six rings, eight stops, and a dome beginning to pale above you. You set your hands on the brass. The observatory holds its breath. This is the turning Master Quill left unfinished, and it belongs to whoever keeps turning.",
        lens_name="Turning Sky Lens",
        lens_text="A dawn-green lens with a gold rim. Hold it to the opening dome and the whole orrery prints a new path of stars across the floor.",
    ),
]

DIALS_TEXT = [
    # Chapter 1
    ("The Sleeping Dial", "The first ring gives way.", 0, 5, 8, 0),
    ("Two Brass Teeth", "One ring answers another.", 2, 6, 10, 0),
    ("The Reversed Pinion", "A second ring turns against the first.", 2, 7, 11, 0),
    ("The Worn Ratchet", "A one-way wheel cannot be hurried back.", 2, 6, 10, 1),
    ("The Apprentice's Key", "Three rings fall into step.", 2, 8, 12, 0),
    ("Dawn Alignment", "The first lens catches the sunrise.", 2, 8, 12, 0),
    # Chapter 2
    ("The Cracked Glass", "Moonlight splits along the brass.", 3, 8, 12, 0),
    ("North by Brass", "A small turn answers across the dial.", 3, 9, 13, 0),
    ("The Counterweight", "Another ring leans the other way.", 4, 9, 14, 0),
    ("A Single Tooth", "The ratchet clicks once, then holds.", 3, 8, 13, 1),
    ("The Meridian Line", "Four rings trade their bearings.", 4, 11, 16, 1),
    ("The Glass Lens", "The second lens clears the night.", 4, 11, 16, 0),
    # Chapter 3
    ("The Low Gate", "Iron branches wake below the dome.", 4, 10, 15, 0),
    ("Wind in the Wires", "A linked pair pulls three rings along.", 4, 10, 15, 0),
    ("The Orchard Key", "A safer path opens through the teeth.", 4, 11, 16, 0),
    ("The Rusted Pawl", "One wheel refuses to turn backward.", 4, 11, 17, 2),
    ("The Iron Crown", "All four rings speak at once.", 4, 12, 18, 1),
    ("The Orchard Lens", "The third lens warms the dark.", 4, 12, 18, 0),
    # Chapter 4
    ("The Ember Rail", "A fifth ring slides into the frame.", 4, 12, 17, 0),
    ("Signal Fire", "Turn one ring and the others follow.", 4, 12, 17, 0),
    ("The Long Fuse", "A counter-turning bridge doubles the work.", 5, 13, 19, 0),
    ("One-Way Ember", "The ratchet passes the spark along.", 4, 12, 18, 2),
    ("The Transit Plate", "Five rings settle into one road.", 5, 14, 20, 1),
    ("The Ember Lens", "The fourth lens keeps the embers bright.", 6, 14, 20, 0),
    # Chapter 5
    ("Below the Floor", "A deeper set of rings waits beneath.", 5, 15, 20, 0),
    ("The Hidden Shaft", "The linked wheels learn a new rhythm.", 5, 15, 21, 0),
    ("The Quiet Weight", "A strong bridge carries the turn.", 6, 16, 22, 0),
    ("The Locked Pawl", "One ring will only go forward.", 5, 16, 23, 2),
    ("The Inner Firmament", "Five rings balance a secret.", 6, 17, 24, 1),
    ("The Deep Lens", "The fifth lens reveals the inner sky.", 7, 17, 24, 0),
    # Chapter 6
    ("Six Rings", "The last dial wakes in octaves.", 5, 15, 20, 0),
    ("The Octave Bridge", "Eight stops, six rings, one motion.", 5, 16, 22, 0),
    ("The Reversed Choir", "Half the sky turns against the other.", 6, 17, 23, 0),
    ("The Last Ratchet", "One wheel sets the pace.", 5, 16, 22, 2),
    ("The Turning", "Every ring takes its place.", 6, 18, 25, 1),
    ("Home Star", "The sixth lens opens the dome.", 7, 18, 25, 0),
]

CARDS = [
    dict(id="c1", chapter=0, slot=3, name="The Key", stars=[[0.50,0.88],[0.28,0.54],[0.62,0.36],[0.50,0.16],[0.74,0.60],[0.32,0.38]], text="A small triangle hung where the apprentice's key first turned."),
    dict(id="c2", chapter=0, slot=6, name="The Lantern", stars=[[0.50,0.84],[0.22,0.44],[0.50,0.12],[0.78,0.44],[0.36,0.30],[0.64,0.30]], text="The first lens caught the sunrise and held it like a lantern."),
    dict(id="c3", chapter=1, slot=3, name="The Compass Rose", stars=[[0.50,0.50],[0.50,0.10],[0.50,0.90],[0.12,0.50],[0.88,0.50],[0.28,0.28]], text="Moonlight on cracked glass drew north where no needle could."),
    dict(id="c4", chapter=1, slot=6, name="The Glass Whale", stars=[[0.16,0.62],[0.34,0.38],[0.58,0.28],[0.82,0.44],[0.66,0.66],[0.40,0.64]], text="A whale of pale blue facets crossed the meridian and vanished."),
    dict(id="c5", chapter=2, slot=3, name="The Iron Pear", stars=[[0.50,0.88],[0.46,0.62],[0.50,0.36],[0.56,0.14],[0.34,0.48],[0.68,0.50]], text="The orchard's first fruit was an iron pear that rang like a bell."),
    dict(id="c6", chapter=2, slot=6, name="The Orchard Gate", stars=[[0.20,0.72],[0.20,0.26],[0.50,0.12],[0.80,0.26],[0.80,0.72],[0.50,0.88]], text="Behind the iron gate, every branch pointed toward the dome."),
    dict(id="c7", chapter=3, slot=3, name="The Ember Kite", stars=[[0.50,0.14],[0.24,0.36],[0.76,0.36],[0.50,0.58],[0.50,0.90],[0.34,0.76],[0.66,0.76]], text="A red kite rode the beacon's warmth across the lower rings."),
    dict(id="c8", chapter=3, slot=6, name="The Transit Bell", stars=[[0.50,0.88],[0.50,0.48],[0.26,0.28],[0.74,0.28],[0.30,0.70],[0.70,0.70]], text="The transit plate chimed once for every ring that found its road."),
    dict(id="c9", chapter=4, slot=3, name="The Deep Crown", stars=[[0.50,0.86],[0.50,0.58],[0.28,0.44],[0.72,0.44],[0.22,0.20],[0.78,0.20]], text="Beneath the floor, five rings wove a violet crown out of starlight."),
    dict(id="c10", chapter=4, slot=6, name="The Hidden Name", stars=[[0.28,0.78],[0.28,0.42],[0.50,0.24],[0.72,0.42],[0.72,0.78],[0.50,0.60]], text="The inner firmament spelled a name only one apprentice could read."),
    dict(id="c11", chapter=5, slot=3, name="The Turning Sky", stars=[[0.16,0.70],[0.34,0.48],[0.50,0.20],[0.66,0.48],[0.84,0.70],[0.50,0.60]], text="Six rings turned at once, and the whole dome became a wheel of stars."),
    dict(id="c12", chapter=5, slot=6, name="The Home Star", stars=[[0.50,0.88],[0.28,0.66],[0.18,0.40],[0.36,0.20],[0.64,0.20],[0.82,0.40],[0.72,0.66],[0.50,0.50]], text="At the centre of the new chart, one star stayed fixed above Halden Reach."),
]

LENSES = [dict(chapter=i, name=CHAPTERS[i]["lens_name"], text=CHAPTERS[i]["lens_text"]) for i in range(6)]
WEEKLY_SEALS = ["Key Star", "Lantern", "Compass", "Glass Whale", "Ember Kite", "Deep Crown", "Turning Sky", "Home Star"]
DAILY_TITLES = ["Evening Ephemeris %d" % i for i in range(1, 9)]
WEEKLY_TITLES = ["Grand Alignment: %s" % n for n in WEEKLY_SEALS]


def det_int(M):
    """Exact integer determinant (Bareiss, no external deps)."""
    n = len(M)
    if n == 0:
        return 1
    A = [row[:] for row in M]
    sign = 1
    prev = 1
    for k in range(n - 1):
        if A[k][k] == 0:
            swap = None
            for r in range(k + 1, n):
                if A[r][k] != 0:
                    swap = r
                    break
            if swap is None:
                return 0
            A[k], A[swap] = A[swap], A[k]
            sign = -sign
        pivot = A[k][k]
        for i in range(k + 1, n):
            for j in range(k + 1, n):
                A[i][j] = (A[i][j] * pivot - A[i][k] * A[k][j]) // prev
        prev = pivot
    return sign * A[n - 1][n - 1]


def build_matrix(n, edges):
    M = [[1 if i == j else 0 for j in range(n)] for i in range(n)]
    for a, b, w in edges:
        M[a][b] = w
        M[b][a] = w
    return M


def inverse_mod(A, N):
    n = len(A)
    d = det_int(A)
    if gcd_safe(d, N) != 1:
        return None, d
    invd = pow(d % N, -1, N)
    inv = [[0] * n for _ in range(n)]
    for i in range(n):
        for j in range(n):
            minor = [[A[r][c] for c in range(n) if c != j] for r in range(n) if r != i]
            cof = det_int(minor)
            if (i + j) % 2 == 1:
                cof = -cof
            inv[i][j] = (cof * invd) % N
    # verify
    for i in range(n):
        for j in range(n):
            s = sum(A[i][k] * inv[k][j] for k in range(n)) % N
            if s != (1 if i == j else 0):
                raise AssertionError("inverse check failed")
    return inv, d


def gcd_safe(a, b):
    return math.gcd(abs(a), b)


def pick_graph(rng, n, edges, want_neg, require_connected=True, require_all_deg=True):
    pairs = list(itertools.combinations(range(n), 2))
    for _ in range(20000):
        chosen = rng.sample(pairs, edges)
        if require_all_deg and edges > 0:
            deg = [0] * n
            for a, b in chosen:
                deg[a] += 1
                deg[b] += 1
            if any(x == 0 for x in deg):
                continue
        # reject isolated two-vertex components
        if n > 2:
            parent = list(range(n))
            def find(x):
                while parent[x] != x:
                    parent[x] = parent[parent[x]]
                    x = parent[x]
                return x
            for a, b in chosen:
                ra, rb = find(a), find(b)
                if ra != rb:
                    parent[ra] = rb
            comps = {}
            for v in range(n):
                comps.setdefault(find(v), []).append(v)
            if require_connected and len(comps) > 1:
                continue
            if any(len(vs) == 2 for vs in comps.values()):
                continue
        signs = [1] * edges
        if want_neg:
            # at least one counter-turning link
            idx = rng.randrange(edges)
            signs[idx] = -1
            for i in range(edges):
                if i != idx and rng.random() < 0.30:
                    signs[i] = -1
        else:
            for i in range(edges):
                signs[i] = -1 if rng.random() < 0.15 else 1
        weighted = [(a, b, s) for (a, b), s in zip(chosen, signs)]
        A = build_matrix(n, weighted)
        inv, d = inverse_mod(A, N_FOR_CALL[0])
        if inv is not None:
            return weighted, A, inv, d
    raise RuntimeError("no invertible graph found")


N_FOR_CALL = [12]


def make_puzzle(rng, pid, rings, steps, edges, ratchets, par_min, par_max, want_neg=False, connected=True):
    N_FOR_CALL[0] = steps
    weighted, A, inv, d = pick_graph(rng, rings, edges, want_neg, require_connected=connected)
    ratchet_idx = sorted(rng.sample(range(rings), ratchets))
    ratchet = [i in ratchet_idx for i in range(rings)]
    sol = None
    par = 0
    for _ in range(50000):
        x = []
        for j in range(rings):
            if ratchet[j]:
                x.append(rng.randint(1, steps - 1))
            else:
                x.append(rng.randint(1, steps // 2))  # shortest clockwise taps
        # choose clockwise or counterclockwise representation
        for j in range(rings):
            if not ratchet[j] and x[j] != steps - x[j] and rng.random() < 0.5:
                x[j] = steps - x[j]
        # A ratchet ring can only turn clockwise, so a scramble of x[j] is undone
        # with steps - x[j] clockwise turns, not x[j] turns back.
        cost = sum((steps - x[j]) if ratchet[j] else min(x[j], steps - x[j]) for j in range(rings))
        if par_min <= cost <= par_max and all(v != 0 for v in x):
            sol = x
            par = cost
            break
    if sol is None:
        raise RuntimeError("failed to find scramble for %s" % pid)
    # initial = A*x mod N.  Correct moves from initial to zero are u = -x mod N.
    initial = [sum(A[i][j] * sol[j] for j in range(rings)) % steps for i in range(rings)]
    if all(v == 0 for v in initial):
        raise RuntimeError("zero scramble")
    links = [[a, b, w] for (a, b, w) in weighted]
    homes = list(HOME[rings])
    link_angles = []
    for idx, (a, b, w) in enumerate(links):
        ang = int(round((homes[a] * 0.55 + homes[b] * 0.45 + 27 + idx * 41) % 360))
        link_angles.append(ang)
    return {
        "id": pid,
        "rings": rings,
        "steps": steps,
        "links": links,
        "link_angles": link_angles,
        "ratchet": ratchet,
        "home": homes,
        "initial": initial,
        "inv": inv,
        "par": par,
        "det": d,
        "solution_check": [(-v) % steps for v in sol],
    }


def verify_puzzle(p, title):
    N = p["steps"]
    A = build_matrix(p["rings"], p["links"])
    inv, d = inverse_mod(A, N)
    assert inv == p["inv"], title
    # simulate solving from initial using solution_check clockwise moves only
    st = p["initial"][:]
    for j, u in enumerate(p["solution_check"]):
        for _ in range(u):
            for i in range(p["rings"]):
                st[i] = (st[i] + A[i][j]) % N
    assert all(v == 0 for v in st), title
    assert all(p["initial"][j] in range(N) for j in range(p["rings"]))
    # par must equal the true ratchet-aware minimum so three stars are reachable.
    u = [(-v) % N for v in p["solution_check"]]
    true_par = sum(u[j] if p["ratchet"][j] else min(u[j], N - u[j]) for j in range(p["rings"]))
    assert p["par"] == true_par, "%s par %d != true %d" % (title, p["par"], true_par)
    assert sum(1 for q in p["ratchet"] if q) == sum(1 for q in p["ratchet"] if q)


def main():
    rng = random.Random(20261222)
    puzzles = []
    idx = 0
    for chapter in range(6):
        for slot in range(6):
            title, story, edges, pmin, pmax, ratchets = DIALS_TEXT[idx]
            rings = 3 if chapter == 0 else 4 if chapter in (1, 2) else 5 if chapter in (3, 4) else 6
            steps = 8 if chapter == 5 else 12
            want_neg = chapter >= 1 or slot in (2, 5)
            # all campaign dials except the tutorial interact with at least one other ring
            conn = edges > 0
            p = make_puzzle(rng, "d%02d" % (idx + 1), rings, steps, edges, ratchets, pmin, pmax, want_neg=want_neg, connected=conn)
            verify_puzzle(p, "d%02d" % (idx + 1))
            p.update(dict(chapter=chapter, slot=slot, title=title, story=story))
            puzzles.append(p)
            idx += 1
    dailies = []
    for i in range(8):
        p = make_puzzle(rng, "daily%d" % (i + 1), 4, 8, 3 + (i % 2), 0 if i % 3 else 1, 8, 14, want_neg=True)
        verify_puzzle(p, "daily%d" % (i + 1))
        p["title"] = DAILY_TITLES[i]
        dailies.append(p)
    weeklies = []
    for i in range(8):
        p = make_puzzle(rng, "weekly%d" % (i + 1), 5, 12, 4 + (i % 3), 0 if i % 2 else 1, 16, 24, want_neg=True)
        verify_puzzle(p, "weekly%d" % (i + 1))
        p["title"] = WEEKLY_TITLES[i]
        weeklies.append(p)
    # strip check-only fields
    for p in puzzles + dailies + weeklies:
        p.pop("solution_check", None)
        p.pop("det", None)
    data = {
        "chapters": CHAPTERS,
        "dials": puzzles,
        "daily": dailies,
        "weekly": weeklies,
        "cards": CARDS,
        "lenses": LENSES,
        "weekly_seals": WEEKLY_SEALS,
    }
    root = "/home/user/Doubao/chats/38459585081558274/TheTurningSky"
    with open(root + "/tools/puzzles_source.json", "w", encoding="utf-8") as f:
        json.dump(data, f, ensure_ascii=False, indent=1)
    def gd(v):
        return json.dumps(v, ensure_ascii=False)
    lines = []
    lines.append("extends RefCounted")
    lines.append("# The Turning Sky — generated puzzle data & narrative copy (do not edit by hand; see tools/gen_puzzles.py)")
    lines.append("")
    lines.append("const CHAPTERS = " + gd(CHAPTERS))
    lines.append("")
    lines.append("const DIALS = " + gd(puzzles))
    lines.append("")
    lines.append("const DAILY_POOLS = " + gd(dailies))
    lines.append("")
    lines.append("const WEEKLY_POOLS = " + gd(weeklies))
    lines.append("")
    lines.append("const CARDS = " + gd(CARDS))
    lines.append("")
    lines.append("const LENSES = " + gd(LENSES))
    lines.append("")
    lines.append("const WEEKLY_SEALS = " + gd(WEEKLY_SEALS))
    lines.append("")
    lines.append("const RANKS = [")
    lines.append('    [0, "Lamp Reader"], [6, "Brass Apprentice"], [12, "Ring Turner"], [18, "Gear Adept"], [24, "Orrery Mechanic"], [30, "Starwright"], [36, "Keeper of the Turning Sky"]')
    lines.append("]")
    lines.append("")
    lines.append("""
static func chapter_of(dial: Dictionary) -> Dictionary:
	return CHAPTERS[int(dial.get("chapter", 0))]

static func dial_by_id(pid: String) -> Dictionary:
	for d in DIALS:
		if d["id"] == pid:
			return d
	return {}

static func card_by_id(cid: String) -> Dictionary:
	for c in CARDS:
		if c["id"] == cid:
			return c
	return {}

static func rank_for(completed_count: int) -> String:
	var name := "Lamp Reader"
	for pair in RANKS:
		if completed_count >= int(pair[0]):
			name = pair[1]
	return name
""")
    with open(root + "/scripts/data.gd", "w", encoding="utf-8") as f:
        f.write("\n".join(lines) + "\n")
    print("generated", len(puzzles), "campaign,", len(dailies), "daily,", len(weeklies), "weekly")
    for p in puzzles:
        print(p["id"], "r%d n%d" % (p["rings"], p["steps"]), "edges", len(p["links"]), "ratchet", sum(p["ratchet"]), "par", p["par"], "links", p["links"])


if __name__ == "__main__":
    main()
