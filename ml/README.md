# EdgeSoC-Mini ML

![Python](https://img.shields.io/badge/Python-3.9%2B-3776AB?style=for-the-badge&logo=python&logoColor=white)
![PyTorch](https://img.shields.io/badge/PyTorch-training-EE4C2C?style=for-the-badge&logo=pytorch&logoColor=white)
![NumPy](https://img.shields.io/badge/NumPy-golden%20model-013243?style=for-the-badge&logo=numpy&logoColor=white)
![OpenCV](https://img.shields.io/badge/OpenCV-capture-5C3EE8?style=for-the-badge&logo=opencv&logoColor=white)
![Pillow](https://img.shields.io/badge/Pillow-images-FFD43B?style=for-the-badge&logo=python&logoColor=black)
![Make](https://img.shields.io/badge/GNU-Make-A42E2B?style=for-the-badge&logo=gnu&logoColor=white)

Trains a small CNN to read direction cards (**STOP, LEFT, RIGHT, GO**), quantizes it to INT8,
and produces the golden reference that the NPU and firmware must match bit for bit.

## Pipeline

```mermaid
flowchart LR
    CAP[capture.py] --> PRE[preprocess.py]
    PRE --> TRAIN[train.py]
    TRAIN --> Q[quantize.py]
    Q --> EXP[export.py]
    Q --> EVAL[evaluate.py]
    GOLD[npu_golden.py] --- Q
    GOLD --- EXP
```

## Files

| File | Role |
|---|---|
| `config.py` | Classes, image sizes, paths, seed |
| `capture.py` | Webcam capture tool (keys 1 to 4 save a class, `q` quits) |
| `preprocess.py` | 320×240 gray, 128×128 centre crop, 4×4 average, INT8 |
| `dataset.py` | Session-based train/val/test split and augmentation |
| `synth_data.py` | Fake images for smoke testing |
| `model.py` | CNN and fallback MLP |
| `train.py` | Floating-point training |
| `quantize.py` | Power-of-two INT8 quantization, optional QAT |
| `npu_golden.py` | Integer reference for matmul, post-processing and inference |
| `export.py` | `weights.h`, `weights.hex`, `scales.json`, per-layer vectors |
| `make_vectors.py` | Random matmul cases for NPU RTL tests |
| `evaluate.py` | Test accuracy, confusion matrix, robustness, model card |
| `tests/test_golden.py` | Golden model against PyTorch fake-quantization |

## CNN

| Layer | Output | Parameters |
|---|---|---|
| Conv 3×3, 1→8, ReLU, maxpool 2 | 8×15×15 | 80 |
| Conv 3×3, 8→16, ReLU, maxpool 2 | 16×6×6 | 1,168 |
| Dense 576→32, ReLU | 32 | 18,464 |
| Dense 32→4 | 4 | 132 |

Total: 19,844 parameters.

## Setup

Run all commands from the `ml/` folder.

```bash
pip install torch numpy pillow opencv-python
```

## Collect data

```bash
python3 capture.py --member <name> --session <id>
make data
```

Use a new session id for each place or lighting, with no `_` in names. At least 3 sessions
are needed; the target is 200 images per class.

The split is saved in `data/split.json`. Sessions added later go to training. Delete the file to split again.

## Run

| Command | Does |
|---|---|
| `make test` | Golden model checks |
| `make smoke` | Full pipeline on synthetic data (no camera needed) |
| `make all` | Test, check data, train, quantize, export, evaluate |
| `make qat` | Quantization-aware training, if INT8 accuracy is below 90% |
| `make fallback` | Same flow for the MLP |
| `make npu` | 50 random NPU test cases |

After `make qat`, run `make export eval` again.

Outputs go to `build/` and `export/` (`build_synth/` and `export_synth/` for smoke runs).

## Contract for firmware and RTL

- Input is `pixel - 128`, with scale 1/128.
- Post-processing: add bias, rounding right shift, clamp to −128..127, optional ReLU.
- Feature maps are flattened in **HWC** order.
- Weight matrices are K×N, row-major.
- On a tied score, the lowest class index wins.

## Status

- [x] Training, quantization, export and golden model code
- [ ] Real dataset (`data/raw/` is empty in the shared zip)
- [ ] Measured accuracy (target: INT8 at least 90%)
- [ ] Preprocessing matched against the camera RTL
