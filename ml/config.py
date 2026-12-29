import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent
# EDGE_SYNTH=1 keeps fake smoke-test files apart from real data, splits and models.
_S = "_synth" if os.environ.get("EDGE_SYNTH") else ""
# data/raw/<LABEL>/<member>_<session>_<nnn>.png
RAW_DIR = ROOT / "data" / ("synth" if _S else "raw")
SPLIT_FILE = ROOT / "data" / f"split{_S}.json"
BUILD = ROOT / f"build{_S}"
EXPORT = ROOT / f"export{_S}"

# Add "NONE" at the end to enable the optional fifth class (last layer becomes 32->5).
CLASSES = ["STOP", "LEFT", "RIGHT", "GO"]
MIN_PER_CLASS = 200

# Preprocessing (must match periph/ DVP RTL; agree with Swetha)
FRAME_W, FRAME_H = 320, 240   # camera frame, 8-bit grayscale
BLOCK = 4                     # block average, 4x4 = 16 pixels
IMG = 32
CROP = IMG * BLOCK            # 128x128 centre crop

# Fallback MLP hidden size
MLP_HIDDEN = 16

SEED = 2026
TARGET_ACC = 0.90
