import sys
from pathlib import Path

import cv2
import numpy as np
import pytest

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
import edge_compare  # noqa: E402


def _run(monkeypatch, *args):
    monkeypatch.setattr(sys, "argv", ["edge_compare.py", *map(str, args)])
    edge_compare.main()


def _folder_with_image(tmp_path):
    d = tmp_path / "in"
    d.mkdir()
    img = np.zeros((64, 64), np.uint8)
    img[16:48, 16:48] = 200
    cv2.imwrite(str(d / "kotak.png"), img)
    return d


def test_end_to_end_creates_outputs(tmp_path, monkeypatch):
    d = _folder_with_image(tmp_path)
    _run(monkeypatch, "--input", d, "--output", tmp_path / "out")
    assert (tmp_path / "out" / "metrics.csv").exists()
    assert (tmp_path / "out" / "summary.png").exists()
    assert (tmp_path / "out" / "kotak_compare.png").exists()


def test_corrupt_and_non_image_files_are_skipped(tmp_path):
    d = _folder_with_image(tmp_path)
    (d / "rusak.png").write_bytes(b"bukan gambar")
    (d / "catatan.txt").write_text("abaikan")
    rows = edge_compare.process_folder(d, tmp_path / "out", 5, False, None, None)
    assert [r["file"] for r in rows] == ["kotak.png"]


@pytest.mark.parametrize("extra", [
    ["--canny-low", "50"],                         # hanya satu ambang
    ["--canny-low", "150", "--canny-high", "50"],  # low >= high
    ["--canny-low", "-1", "--canny-high", "50"],   # di luar 0-255
    ["--blur", "100001"],                          # kernel terlalu besar
    ["--blur", "-3"],                              # negatif
])
def test_invalid_options_are_rejected(tmp_path, monkeypatch, extra):
    d = _folder_with_image(tmp_path)
    with pytest.raises(SystemExit) as exc:
        _run(monkeypatch, "--input", d, "--output", tmp_path / "out", *extra)
    assert exc.value.code != 0


def test_output_equal_to_input_is_rejected(tmp_path, monkeypatch):
    d = _folder_with_image(tmp_path)
    with pytest.raises(SystemExit) as exc:
        _run(monkeypatch, "--input", d, "--output", d)
    assert exc.value.code != 0
