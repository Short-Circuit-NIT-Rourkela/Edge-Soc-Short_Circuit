import torch.nn as nn
import config as C

N = len(C.CLASSES)


class Net(nn.Module):
    def __init__(self, kind="cnn"):
        super().__init__()
        self.kind = kind
        if kind == "cnn":
            self.layers = nn.ModuleList([
                nn.Conv2d(1, 8, 3), nn.Conv2d(8, 16, 3),
                nn.Linear(576, 32), nn.Linear(32, N)])
        else:
            self.layers = nn.ModuleList([
                nn.Linear(C.IMG * C.IMG, C.MLP_HIDDEN), nn.Linear(C.MLP_HIDDEN, N)])

    def forward(self, x, weight_q=lambda i, w: w, bias_q=lambda i, b: b, act_q=lambda i, a: a):
        """x: [n,1,32,32]. The hooks are used for quantization-aware training."""
        F = nn.functional
        last = len(self.layers) - 1
        for i, l in enumerate(self.layers):
            w, b = weight_q(i, l.weight), bias_q(i, l.bias)
            if isinstance(l, nn.Conv2d):
                x = F.conv2d(x, w, b)
            else:
                x = F.linear(x.flatten(1), w, b)
            if i != last:
                x = F.relu(x)
            x = act_q(i, x)
            if isinstance(l, nn.Conv2d):
                x = F.max_pool2d(x, 2)
        return x
