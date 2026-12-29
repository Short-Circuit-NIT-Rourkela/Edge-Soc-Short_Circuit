import numpy as np


def postprocess(acc, bias, shift, relu):
    v = np.asarray(acc, np.int64) + (0 if bias is None else np.asarray(bias, np.int64))
    if not 0 <= shift <= 31:
        raise ValueError(f"shift {shift} out of range")
    if v.size and (v.max() >= 2**31 or v.min() < -2**31):
        raise OverflowError("32-bit accumulator overflow")
    if shift:
        v = (v + (1 << (shift - 1))) >> shift
    v = np.clip(v, -128, 127)
    if relu:
        v = np.maximum(v, 0)
    return v.astype(np.int8)


def matmul(a, b, bias=None, shift=0, relu=False):
    assert a.dtype == np.int8 and b.dtype == np.int8 and a.shape[1] == b.shape[0]
    return postprocess(a.astype(np.int64) @ b.astype(np.int64), bias, shift, relu)


def im2col(x, k=3):
    """x [H,W,C] int8 -> [(H-k+1)*(W-k+1), k*k*C], no padding, stride 1."""
    h, w, _ = x.shape
    return np.stack([x[r:r + k, c:c + k, :].reshape(-1)
                     for r in range(h - k + 1) for c in range(w - k + 1)])


def maxpool2(x):
    h, w, c = x.shape
    x = x[:h // 2 * 2, :w // 2 * 2]
    return x.reshape(h // 2, 2, w // 2, 2, c).max(axis=(1, 3))


def run_network(img, layers, trace=False):
    """img int8 [32,32]; layers from load_model(). Returns (class, logits[, dumps])."""
    x = img[:, :, None]
    dumps = []
    for l in layers:
        if l["type"] == "conv":
            h, w = x.shape[0] - 2, x.shape[1] - 2
            a = im2col(x)
            out = matmul(a, l["w"], l["bias"], l["shift"], l["relu"]).reshape(h, w, -1)
            d = {"input": x, "output": out}
            x = maxpool2(out)
            d["pooled"] = x
        else:
            a = x.reshape(1, -1)
            out = matmul(a, l["w"], l["bias"], l["shift"], l["relu"])
            d = {"input": a, "output": out}
            x = out
        dumps.append(d)
    logits = x.reshape(-1)
    cls = int(np.argmax(logits))   # tie -> lowest index; firmware must do the same
    return (cls, logits, dumps) if trace else (cls, logits)


def load_model(path):
    z = np.load(path)
    return [{"type": str(z[f"type{i}"]), "w": z[f"w{i}"], "bias": z[f"bias{i}"],
             "shift": int(z[f"shift{i}"]), "relu": bool(z[f"relu{i}"])}
            for i in range(int(z["n_layers"]))]
