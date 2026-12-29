import argparse
import math
import numpy as np
import torch
import config as C
import dataset
from model import Net
from npu_golden import run_network
from train import accuracy, fit, to_t

IN_EXP = 7   # input = int8 / 128


def exp_for(maxabs):
    return int(math.floor(math.log2(127.0 / max(float(maxabs), 1e-8))))


def calibrate(net, x):
    maxes = {}

    def record(i, a):
        maxes[i] = max(maxes.get(i, 0.0), float(a.abs().max()))
        return a

    net.eval()
    with torch.no_grad():
        net(to_t(x), act_q=record)
    ew = [exp_for(l.weight.detach().abs().max()) for l in net.layers]
    ea, ein = [], IN_EXP
    for i in range(len(net.layers)):
        e = min(exp_for(maxes[i]), ein + ew[i])   # keeps shift >= 0
        ea.append(e)
        ein = e
    return ew, ea


def ste(v, q):
    return v + (q - v).detach()


def fake_hooks(ew, ea):
    ein = [IN_EXP] + ea[:-1]

    def q(v, e, lo=-128, hi=127):
        s = 2.0 ** e
        return ste(v, torch.clamp(torch.floor(v * s + 0.5), lo, hi) / s)

    return dict(weight_q=lambda i, w: q(w, ew[i], -127, 127),
                bias_q=lambda i, b: q(b, ein[i] + ew[i], -2**31, 2**31 - 1),
                act_q=lambda i, a: q(a, ea[i]))


def to_int(net, ew, ea):
    """Builds the integer model, reordering torch CHW weights to the HWC contract."""
    out, ein, prev_channels = {}, IN_EXP, None
    n = len(net.layers)
    for i, l in enumerate(net.layers):
        w = l.weight.detach().numpy()
        if w.ndim == 4:                               # [O,I,kh,kw] -> [kh,kw,I,O] -> [K,O]
            kind = "conv"
            mat = w.transpose(2, 3, 1, 0).reshape(-1, w.shape[0])
            prev_channels = w.shape[0]
        else:
            kind = "dense"
            if i and prev_channels:                   # first dense after conv: CHW -> HWC
                side = int(round((w.shape[1] / prev_channels) ** 0.5))
                w = w.reshape(w.shape[0], prev_channels, side, side).transpose(0, 2, 3, 1)
                w = w.reshape(w.shape[0], -1)
                prev_channels = None
            mat = w.T
        out[f"type{i}"] = kind
        out[f"w{i}"] = np.clip(np.floor(mat * 2.0 ** ew[i] + 0.5), -127, 127).astype(np.int8)
        out[f"bias{i}"] = np.floor(l.bias.detach().numpy() * 2.0 ** (ein + ew[i]) + 0.5).astype(np.int32)
        out[f"shift{i}"] = ein + ew[i] - ea[i]
        out[f"relu{i}"] = i != n - 1
        out[f"ein{i}"], out[f"ew{i}"], out[f"eout{i}"] = ein, ew[i], ea[i]
        ein = ea[i]
    out["n_layers"] = n
    return out


def int_predict(layers, x):
    return np.array([run_network(img, layers)[0] for img in x])


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", choices=["cnn", "mlp"], default="cnn")
    ap.add_argument("--qat", action="store_true")
    ap.add_argument("--qat-epochs", type=int, default=20)
    a = ap.parse_args()
    torch.manual_seed(C.SEED)
    data = dataset.load()
    net = Net(a.model)
    net.load_state_dict(torch.load(C.BUILD / f"{a.model}_float.pt", weights_only=True))
    ew, ea = calibrate(net, data["train"][0].astype(np.float32) / 128)
    if a.qat:
        fit(net, data, a.qat_epochs, 3e-4, **fake_hooks(ew, ea))
        torch.save(net.state_dict(), C.BUILD / f"{a.model}_qat.pt")
    path = C.BUILD / f"{a.model}_int8.npz"
    np.savez(path, **to_int(net, ew, ea))
    from npu_golden import load_model
    vx, vy = data["val"][0], data["val"][1]
    int_acc = float((int_predict(load_model(path), vx) == vy).mean())
    print(f"val accuracy: float {accuracy(net, vx.astype(np.float32) / 128, vy):.3f}, int8 {int_acc:.3f}")
    if int_acc < C.TARGET_ACC:
        print("below 90%: check preprocessing, add data, then run with --qat")


if __name__ == "__main__":
    main()
