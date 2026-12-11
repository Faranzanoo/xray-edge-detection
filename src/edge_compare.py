"""Perbandingan deteksi tepi Sobel vs Canny pada citra X-ray (atau citra grayscale lain).

Contoh:
    python src/edge_compare.py --input data/synthetic --output results
"""
from __future__ import annotations

import argparse
import csv
from pathlib import Path

import cv2
import numpy as np

EXTENSIONS = {".png", ".jpg", ".jpeg"}
MAX_BLUR = 99  # kernel lebih besar membuat program sangat lambat tanpa manfaat


def blur_arg(value: str) -> int:
    n = int(value)
    if not 0 <= n <= MAX_BLUR:
        raise argparse.ArgumentTypeError(f"harus antara 0 dan {MAX_BLUR}")
    return n


def threshold_arg(value: str) -> int:
    n = int(value)
    if not 0 <= n <= 255:
        raise argparse.ArgumentTypeError("harus antara 0 dan 255")
    return n


def load_gray(path: Path) -> np.ndarray | None:
    """Baca citra sebagai grayscale uint8. Mengembalikan None bila gagal dibaca."""
    return cv2.imread(str(path), cv2.IMREAD_GRAYSCALE)


def preprocess(img: np.ndarray, blur: int = 5, clahe: bool = False) -> np.ndarray:
    """Opsional: CLAHE (kontras lokal) lalu Gaussian blur untuk menekan noise."""
    if clahe:
        img = cv2.createCLAHE(clipLimit=2.0, tileGridSize=(8, 8)).apply(img)
    if blur and blur > 1:
        k = blur if blur % 2 == 1 else blur + 1  # kernel harus ganjil
        img = cv2.GaussianBlur(img, (k, k), 0)
    return img


def sobel_edges(img: np.ndarray) -> np.ndarray:
    """Magnitudo gradien Sobel, lalu di-threshold otomatis (Otsu) -> peta tepi biner 0/255."""
    gx = cv2.Sobel(img, cv2.CV_64F, 1, 0, ksize=3)
    gy = cv2.Sobel(img, cv2.CV_64F, 0, 1, ksize=3)
    mag = cv2.magnitude(gx, gy)
    peak = float(mag.max())
    if peak == 0:  # citra datar, tidak ada tepi
        return np.zeros_like(img, dtype=np.uint8)
    mag8 = np.uint8(mag / peak * 255)
    _, binary = cv2.threshold(mag8, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
    return binary


def canny_edges(img: np.ndarray, low: int | None = None, high: int | None = None,
                sigma: float = 0.33) -> np.ndarray:
    """Canny. Jika low/high tidak diberikan, ambang dihitung dari median intensitas."""
    if low is None or high is None:
        med = float(np.median(img))
        low = int(max(0, (1.0 - sigma) * med))
        high = int(min(255, (1.0 + sigma) * med))
        if high <= low:
            high = low + 1
    return cv2.Canny(img, low, high)


def edge_density(mask: np.ndarray) -> float:
    """Persentase piksel tepi terhadap seluruh piksel (0-100)."""
    return 100.0 * float(np.count_nonzero(mask)) / mask.size


def list_images(folder: Path) -> list[Path]:
    return sorted(p for p in folder.iterdir() if p.suffix.lower() in EXTENSIONS)


def process_folder(input_dir: Path, output_dir: Path, blur: int, clahe: bool,
                   canny_low: int | None, canny_high: int | None) -> list[dict]:
    output_dir.mkdir(parents=True, exist_ok=True)
    rows: list[dict] = []
    for path in list_images(input_dir):
        img = load_gray(path)
        if img is None:
            print(f"[SKIP] tidak bisa dibaca: {path.name}")
            continue
        work = preprocess(img, blur=blur, clahe=clahe)
        sobel = sobel_edges(work)
        canny = canny_edges(work, canny_low, canny_high)

        panel = np.hstack((img, sobel, canny))
        cv2.imwrite(str(output_dir / f"{path.stem}_compare.png"), panel)

        rows.append({
            "file": path.name,
            "width": img.shape[1],
            "height": img.shape[0],
            "sobel_density_pct": round(edge_density(sobel), 3),
            "canny_density_pct": round(edge_density(canny), 3),
        })
    return rows


def save_metrics(rows: list[dict], output_dir: Path) -> None:
    if not rows:
        return
    with open(output_dir / "metrics.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=list(rows[0].keys()))
        writer.writeheader()
        writer.writerows(rows)


def save_summary_plot(rows: list[dict], output_dir: Path, show: bool = False) -> None:
    import matplotlib
    if not show:
        matplotlib.use("Agg")
    import matplotlib.pyplot as plt

    names = [r["file"] for r in rows]
    x = np.arange(len(names))
    w = 0.38
    fig, ax = plt.subplots(figsize=(max(6, len(names) * 0.8), 5))
    ax.bar(x - w / 2, [r["sobel_density_pct"] for r in rows], w, label="Sobel (Otsu)")
    ax.bar(x + w / 2, [r["canny_density_pct"] for r in rows], w, label="Canny")
    ax.set_xticks(x, names, rotation=90)
    ax.set_ylabel("Kepadatan tepi (% piksel)")
    ax.set_title("Sobel vs Canny: kepadatan tepi per citra")
    top = max(max(r["sobel_density_pct"], r["canny_density_pct"]) for r in rows)
    ax.set_ylim(0, top * 1.25 if top > 0 else 1)  # ruang di atas agar legenda tidak menutupi batang
    ax.legend(loc="upper right")
    fig.tight_layout()
    # metadata={"Software": None}: jangan menanam teks versi Matplotlib ke dalam PNG
    fig.savefig(output_dir / "summary.png", dpi=150, metadata={"Software": None})
    if show:
        plt.show()
    plt.close(fig)


def main() -> None:
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("--input", type=Path, default=Path("data/synthetic"), help="folder citra masukan")
    ap.add_argument("--output", type=Path, default=Path("results"), help="folder keluaran")
    ap.add_argument("--blur", type=blur_arg, default=5,
                    help=f"ukuran kernel Gaussian blur, 0-{MAX_BLUR} (0 = nonaktif)")
    ap.add_argument("--clahe", action="store_true", help="aktifkan CLAHE sebelum deteksi tepi")
    ap.add_argument("--canny-low", type=threshold_arg, default=None, help="ambang bawah Canny 0-255 (default: otomatis)")
    ap.add_argument("--canny-high", type=threshold_arg, default=None, help="ambang atas Canny 0-255 (default: otomatis)")
    ap.add_argument("--show", action="store_true", help="tampilkan grafik di layar")
    args = ap.parse_args()

    if (args.canny_low is None) != (args.canny_high is None):
        ap.error("--canny-low dan --canny-high harus diisi bersamaan (atau dua-duanya dikosongkan)")
    if args.canny_low is not None and args.canny_low >= args.canny_high:
        ap.error("--canny-low harus lebih kecil dari --canny-high")
    if not args.input.is_dir():
        raise SystemExit(f"Folder input tidak ditemukan: {args.input}")
    if args.output.resolve() == args.input.resolve():
        raise SystemExit("Folder output tidak boleh sama dengan folder input.")

    rows = process_folder(args.input, args.output, args.blur, args.clahe,
                          args.canny_low, args.canny_high)
    if not rows:
        raise SystemExit("Tidak ada citra valid (.png/.jpg/.jpeg) di folder input.")
    save_metrics(rows, args.output)
    save_summary_plot(rows, args.output, show=args.show)
    print(f"Selesai: {len(rows)} citra diproses -> {args.output}/")


if __name__ == "__main__":
    main()
