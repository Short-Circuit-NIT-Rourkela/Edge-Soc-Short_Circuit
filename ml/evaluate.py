import argparse
import numpy as np
import config as C
import dataset
from npu_golden import load_model
from quantize import int_predict


def shift_img(x, dy, dx):
    p = np.pad(x, ((0, 0), (4, 4), (4, 4)), mode="edge")
    return p[:, 4 - dy:36 - dy, 4 - dx:36 - dx]


def clip8(v):
    return np.clip(np.round(v), -128, 127).astype(np.int8)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--model", choices=["cnn", "mlp"], default="cnn")
    a = ap.parse_args()
    layers = load_model(C.BUILD / f"{a.model}_int8.npz")
    x, y, paths = dataset.load()["test"]
    pred = int_predict(layers, x)
    n = len(C.CLASSES)
    cm = np.zeros((n, n), int)
    np.add.at(cm, (y, pred), 1)
    acc = float((pred == y).mean())

    rng = np.random.default_rng(C.SEED)
    tests = {f"noise sigma {s}": clip8(x + rng.normal(0, s, x.shape)) for s in (8, 16, 32)}
    tests |= {f"shift {d} px right/down": shift_img(x, d, d) for d in (2, 4)}
    tests |= {f"shift {d} px left/up": shift_img(x, -d, -d) for d in (2, 4)}
    tests |= {"darker (-40)": clip8(x.astype(float) - 40), "brighter (+40)": clip8(x.astype(float) + 40)}

    md = [f"# Model card: {a.model}", "",
          "Use: classify a hand-held direction card for the EdgeSoC-Mini simulation demo. "
          "Not validated for real-world safety use. The safety override must not depend on this model.", "",
          f"Test images: {len(y)} (sessions never seen in training). INT8 accuracy: {acc:.3f} (target {C.TARGET_ACC})", "",
          "## Confusion matrix (rows = true, columns = predicted)", "",
          "| | " + " | ".join(C.CLASSES) + " |", "|---" * (n + 1) + "|"]
    md += [f"| {c} | " + " | ".join(map(str, cm[i])) + " |" for i, c in enumerate(C.CLASSES)]
    md += ["", "## Robustness", "", "| Perturbation | Accuracy |", "|---|---|"]
    md += [f"| {k} | {(int_predict(layers, v) == y).mean():.3f} |" for k, v in tests.items()]
    md += ["", "## Misclassified", ""]
    md += [f"- {paths[i]}: predicted {C.CLASSES[pred[i]]}" for i in np.flatnonzero(pred != y)] or ["None"]
    out = C.BUILD / f"model_card_{a.model}.md"
    out.write_text("\n".join(md) + "\n")
    print("\n".join(md[:14]))
    print("written:", out)


if __name__ == "__main__":
    main()
