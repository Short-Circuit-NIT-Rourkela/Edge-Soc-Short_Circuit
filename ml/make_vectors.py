import argparse
import json
import numpy as np
import config as C
from export import write_bytes
from npu_golden import matmul


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=20)
    ap.add_argument("--seed", type=int, default=C.SEED)
    a = ap.parse_args()
    rng = np.random.default_rng(a.seed)
    corners = [(4, 4, 4), (1, 1, 1), (5, 1, 7), (1, 576, 32), (9, 13, 6), (8, 8, 8)]
    for t in range(a.count):
        m, k, n = corners[t] if t < len(corners) else map(int, rng.integers(1, 33, 3))
        am = rng.integers(-128, 128, (m, k)).astype(np.int8)
        bm = rng.integers(-128, 128, (k, n)).astype(np.int8)
        if t == 0:
            am[:], bm[:] = -128, -128
        bias = rng.integers(-5000, 5000, n).astype(np.int32)
        shift, relu = int(rng.integers(0, 13)), bool(rng.integers(0, 2))
        d = C.EXPORT / "npu_random" / f"case{t:03d}"
        d.mkdir(parents=True, exist_ok=True)
        write_bytes(d / "a.hex", am)
        write_bytes(d / "b.hex", bm)
        (d / "bias.hex").write_text("".join(f"{int(v) & 0xffffffff:08x}\n" for v in bias))
        write_bytes(d / "c.hex", matmul(am, bm, bias, shift, relu))
        (d / "cfg.json").write_text(json.dumps({"M": m, "K": k, "N": n, "shift": shift, "relu": relu}))
    print(f"{a.count} cases in {C.EXPORT / 'npu_random'}")


if __name__ == "__main__":
    main()
