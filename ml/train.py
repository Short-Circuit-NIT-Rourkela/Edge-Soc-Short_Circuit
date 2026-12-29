import argparse
import numpy as np
import torch
import config as C
import dataset
from model import Net


def to_t(x):
    return torch.from_numpy(np.asarray(x, np.float32)).unsqueeze(1)


def accuracy(net, x, y, **hooks):
    net.eval()
    with torch.no_grad():
        return float((net(to_t(x), **hooks).argmax(1).numpy() == y).mean())


def fit(net, data, epochs, lr, **hooks):
    rng = np.random.default_rng(C.SEED)
    x = data["train"][0].astype(np.float32) / 128
    y = data["train"][1]
    vx, vy = data["val"][0].astype(np.float32) / 128, data["val"][1]
    w = len(y) / (len(C.CLASSES) * np.maximum(np.bincount(y, minlength=len(C.CLASSES)), 1))
    loss_fn = torch.nn.CrossEntropyLoss(weight=torch.tensor(w, dtype=torch.float32))
    opt = torch.optim.AdamW(net.parameters(), lr=lr, weight_decay=1e-3)
    sch = torch.optim.lr_scheduler.CosineAnnealingLR(opt, epochs)
    best, state = (-1.0, 0.0), None
    for ep in range(epochs):
        net.train()
        order, total = rng.permutation(len(y)), 0.0
        for k in range(0, len(y), 32):
            idx = order[k:k + 32]
            opt.zero_grad()
            loss = loss_fn(net(to_t(dataset.augment(x[idx], rng)), **hooks), torch.from_numpy(y[idx]).long())
            loss.backward()
            opt.step()
            total += loss.item() * len(idx)
        sch.step()
        acc = accuracy(net, vx, vy, **hooks)
        score = (acc, -total / len(y))
        if score > best:
            best, state = score, {k: v.clone() for k, v in net.state_dict().items()}
        if ep % 5 == 0 or ep == epochs - 1:
            print(f"epoch {ep:3d} loss {total / len(y):.4f} val {acc:.3f}")
    net.load_state_dict(state)
    return best[0]


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", choices=["cnn", "mlp"], default="cnn")
    ap.add_argument("--epochs", type=int, default=60)
    a = ap.parse_args()
    torch.manual_seed(C.SEED)
    data = dataset.load()
    net = Net(a.model)
    print("parameters:", sum(p.numel() for p in net.parameters()))
    val = fit(net, data, a.epochs, 2e-3)
    C.BUILD.mkdir(exist_ok=True)
    torch.save(net.state_dict(), C.BUILD / f"{a.model}_float.pt")
    print(f"{a.model}: best val accuracy {val:.3f} (test set is only used in evaluate.py)")


if __name__ == "__main__":
    main()
