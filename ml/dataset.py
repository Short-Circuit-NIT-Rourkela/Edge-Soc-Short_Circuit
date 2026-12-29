import json
import random
from collections import Counter, defaultdict
import numpy as np
import config as C
from preprocess import preprocess

EXTS = {".png", ".jpg", ".jpeg", ".bmp"}


def scan():
    items = []
    for label, name in enumerate(C.CLASSES):
        for p in sorted((C.RAW_DIR / name).glob("*")):
            if p.suffix.lower() in EXTS:
                parts = p.stem.split("_")
                if len(parts) < 3:
                    raise SystemExit(f"bad file name {p}: use <member>_<session>_<nnn>")
                items.append((p, label, "_".join(parts[:2])))
    if not items:
        raise SystemExit(f"no images under {C.RAW_DIR}")
    return items


def make_split(items):
    if C.SPLIT_FILE.exists():
        return json.loads(C.SPLIT_FILE.read_text())
    per = defaultdict(Counter)
    for _, y, s in items:
        per[s][y] += 1
    sessions = sorted(per)
    if len(sessions) < 3:
        raise SystemExit("need at least 3 sessions for a session-based split")
    random.Random(C.SEED).shuffle(sessions)
    total = sum(sum(c.values()) for c in per.values())
    split = {s: "train" for s in sessions}
    pool = list(sessions)
    for part in ("test", "val"):
        have = Counter()
        while pool and len(pool) > (1 if part == "val" else 2):
            if sum(have.values()) >= 0.15 * total and len(have) == len(C.CLASSES):
                break
            s = pool.pop(0)
            split[s] = part
            have += per[s]
    C.SPLIT_FILE.parent.mkdir(parents=True, exist_ok=True)
    C.SPLIT_FILE.write_text(json.dumps(split, indent=2, sort_keys=True))
    return split


def load():
    """Returns {part: (x int8 [n,32,32], y [n], paths)}."""
    items = scan()
    split = make_split(items)
    out = {}
    for part in ("train", "val", "test"):
        sel = [(p, y) for p, y, s in items if split.get(s, "train") == part]
        if not sel:
            raise SystemExit(f"split '{part}' is empty")
        missing = set(range(len(C.CLASSES))) - {y for _, y in sel}
        if missing:
            print(f"WARNING: {part} has no images of {[C.CLASSES[i] for i in missing]}")
        out[part] = (np.stack([preprocess(p) for p, _ in sel]),
                     np.array([y for _, y in sel]), [str(p) for p, _ in sel])
    return out


def augment(x, rng):
    """x: float32 [n,32,32] in [-1,1). Shift, brightness, contrast, noise.
    No flips: a flip turns LEFT into RIGHT."""
    n = len(x)
    pad = np.pad(x, ((0, 0), (3, 3), (3, 3)), mode="edge")
    out = np.empty_like(x)
    for i, (dy, dx) in enumerate(rng.integers(0, 7, size=(n, 2))):
        out[i] = pad[i, dy:dy + C.IMG, dx:dx + C.IMG]
    out = out * rng.uniform(0.7, 1.3, (n, 1, 1)) + rng.uniform(-0.2, 0.2, (n, 1, 1))
    out = out + rng.normal(0, 0.03, out.shape)
    return np.clip(out, -1, 127 / 128).astype(np.float32)


if __name__ == "__main__":
    items = scan()
    counts = Counter(y for _, y, _ in items)
    for i, c in enumerate(C.CLASSES):
        flag = "" if counts[i] >= C.MIN_PER_CLASS else f"  <-- below {C.MIN_PER_CLASS}"
        print(f"{c:6s} {counts[i]}{flag}")
    print("sessions per split:", Counter(make_split(items).values()))
