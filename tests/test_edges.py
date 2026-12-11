import sys
from pathlib import Path

import numpy as np

sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "src"))
from edge_compare import canny_edges, edge_density, preprocess, sobel_edges  # noqa: E402


def _square():
    img = np.zeros((64, 64), np.uint8)
    img[16:48, 16:48] = 200
    return img


def test_edges_found_on_square():
    img = preprocess(_square(), blur=3)
    assert edge_density(sobel_edges(img)) > 0
    assert edge_density(canny_edges(img, 50, 150)) > 0


def test_flat_image_has_no_sobel_edges():
    flat = np.full((32, 32), 100, np.uint8)
    assert edge_density(sobel_edges(flat)) == 0


def test_auto_canny_does_not_crash_on_blank():
    blank = np.zeros((32, 32), np.uint8)
    assert canny_edges(blank).shape == blank.shape


def test_even_blur_kernel_is_accepted():
    assert preprocess(_square(), blur=4).shape == (64, 64)
