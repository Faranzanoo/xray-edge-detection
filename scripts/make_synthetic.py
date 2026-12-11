"""Membuat citra 'mirip rontgen dada' SINTETIS (bukan data pasien, bukan foto nyata).

Semua piksel dihasilkan oleh kode ini, jadi hak ciptanya sepenuhnya milik pembuat repo
dan aman dipublikasikan. Hanya untuk demo pipeline -- BUKAN data medis.
"""
from pathlib import Path

import cv2
import numpy as np

OUT = Path(__file__).resolve().parent.parent / "data" / "synthetic"
SIZE = 512


def make_phantom(seed: int) -> np.ndarray:
    rng = np.random.default_rng(seed)
    img = np.full((SIZE, SIZE), 60, np.float32)

    # badan
    cv2.ellipse(img, (256, 270), (215, 250), 0, 0, 360, 130, -1)
    # paru kiri/kanan (lebih gelap)
    lung = int(rng.integers(25, 45))
    cv2.ellipse(img, (175, 240), (75, 150), 0, 0, 360, lung, -1)
    cv2.ellipse(img, (337, 240), (75, 150), 0, 0, 360, lung, -1)
    # tulang belakang & jantung (lebih terang)
    cv2.rectangle(img, (244, 40), (268, 480), 190, -1)
    cv2.ellipse(img, (300, 330), (55, 70), 15, 0, 360, 165, -1)
    # tulang rusuk berupa busur
    for i in range(8):
        y = 90 + i * 38
        cv2.ellipse(img, (175, y + 40), (80, 30), 0, 200, 340, 150, 3)
        cv2.ellipse(img, (337, y + 40), (80, 30), 0, 200, 340, 150, 3)
    # "nodul" acak
    for _ in range(int(rng.integers(0, 4))):
        cx, cy = int(rng.integers(130, 380)), int(rng.integers(160, 330))
        cv2.circle(img, (cx, cy), int(rng.integers(6, 14)), 110, -1)

    img = cv2.GaussianBlur(img, (0, 0), 3)
    img += rng.normal(0, 6, img.shape).astype(np.float32)
    return np.clip(img, 0, 255).astype(np.uint8)


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for i in range(1, 7):
        cv2.imwrite(str(OUT / f"synthetic_{i:02d}.png"), make_phantom(seed=i))
    print(f"6 citra sintetis dibuat di {OUT}")


if __name__ == "__main__":
    main()
