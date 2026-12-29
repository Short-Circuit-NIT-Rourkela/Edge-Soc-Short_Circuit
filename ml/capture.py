import argparse
import cv2
import config as C


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--member", required=True)
    ap.add_argument("--session", required=True, help="new id for each place/lighting")
    ap.add_argument("--camera", type=int, default=0)
    a = ap.parse_args()
    if "_" in a.member + a.session:
        ap.error("do not use '_' in member or session")
    cap = cv2.VideoCapture(a.camera)
    if not cap.isOpened():
        raise SystemExit("camera not found")
    while True:
        ok, f = cap.read()
        if not ok:
            break
        h, w = f.shape[:2]
        tw, th = min(w, h * 4 // 3), min(h, w * 3 // 4)
        f = f[(h - th) // 2:(h + th) // 2, (w - tw) // 2:(w + tw) // 2]
        gray = cv2.cvtColor(cv2.resize(f, (C.FRAME_W, C.FRAME_H), interpolation=cv2.INTER_AREA),
                            cv2.COLOR_BGR2GRAY)
        view = cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)
        x0, y0 = (C.FRAME_W - C.CROP) // 2, (C.FRAME_H - C.CROP) // 2
        cv2.rectangle(view, (x0 - 1, y0 - 1), (x0 + C.CROP, y0 + C.CROP), (0, 255, 0), 1)
        view = cv2.resize(view, (960, 720), interpolation=cv2.INTER_NEAREST)
        counts = []
        for i, c in enumerate(C.CLASSES):
            n = len(list((C.RAW_DIR / c).glob(f"{a.member}_{a.session}_*.png")))
            counts.append(f"{i + 1}:{c}={n}")
        cv2.putText(view, "  ".join(counts), (10, 30), cv2.FONT_HERSHEY_SIMPLEX, 0.8, (0, 255, 0), 2)
        cv2.imshow("capture", view)
        k = cv2.waitKey(1) & 0xFF
        if k == ord("q"):
            break
        i = k - ord("1")
        if 0 <= i < len(C.CLASSES):
            d = C.RAW_DIR / C.CLASSES[i]
            d.mkdir(parents=True, exist_ok=True)
            n = 0
            while (p := d / f"{a.member}_{a.session}_{n:03d}.png").exists():
                n += 1
            cv2.imwrite(str(p), gray)
    cap.release()
    cv2.destroyAllWindows()


if __name__ == "__main__":
    main()
