import sys
from pathlib import Path
import numpy as np
import torch
sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from model import Net                                    # noqa: E402
from npu_golden import load_model, matmul, postprocess, run_network  # noqa: E402
from preprocess import frame_to_int8                     # noqa: E402
from quantize import calibrate, fake_hooks, to_int, to_t  # noqa: E402
import config as C                                       # noqa: E402

# rounding (add half, arithmetic shift), clamp, ReLU
assert postprocess([5, -5, 6, -6], None, 1, False).tolist() == [3, -2, 3, -3]
assert postprocess([1000, -1000], None, 0, False).tolist() == [127, -128]
assert postprocess([-9], None, 0, True).tolist() == [0]
a = np.full((1, 4), -128, np.int8)
assert matmul(a, a.T, shift=9)[0, 0] == 127

# preprocessing limits
for v, want in ((0, -128), (255, 127)):
    assert (frame_to_int8(np.full((C.FRAME_H, C.FRAME_W), v, np.uint8)) == want).all()

# integer model (HWC, matmul form) must equal torch fake-quant (CHW) bit for bit
torch.manual_seed(1)
rng = np.random.default_rng(1)
for kind in ("cnn", "mlp"):
    net = Net(kind).double()
    imgs = rng.integers(-128, 128, (8, C.IMG, C.IMG)).astype(np.int8)
    xf = to_t(imgs / 128).double()
    with torch.no_grad():
        ew, ea = [], []
        net.float()
        ew, ea = calibrate(net, imgs.astype(np.float32) / 128)
        net.double()
        ref = net(xf, **fake_hooks(ew, ea)).numpy() * 2.0 ** ea[-1]
    np.savez("/tmp/t.npz", **to_int(net, ew, ea))
    layers = load_model("/tmp/t.npz")
    got = np.stack([run_network(i, layers)[1] for i in imgs])
    assert np.array_equal(got, ref.astype(np.int64)), f"{kind}: mismatch"
print("TEST PASSED")
