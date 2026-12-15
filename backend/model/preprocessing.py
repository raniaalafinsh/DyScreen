"""
DyScreen – shared image preprocessing pipeline.

The SAME code is used for Hebrew, English (Kaggle) and later by Django at
inference time, so a page is always transformed identically.

Pipeline (per page):
    1. Grayscale                      (single channel)
    2. Resize to a fixed working size (long side = work_long_side) so that
       kernel sizes mean the same thing for scans and phone photos
    3. CLAHE  – local contrast enhancement           (on the gray image)
    4. Otsu threshold + inversion  -> ink = white (255), background = black (0)
    4b. Ruled-line removal: long horizontal / vertical lines of lined paper
       (and page margins) are detected with a morphological opening using a
       long thin kernel and subtracted. Kernels are far longer than any letter
       stroke, so letters are kept. Without this, the paper type (lined school
       paper vs. blank tablet notes) leaks into the label.
    5. Morphological closing (dilation -> erosion, small kernel) – also
       re-joins the tiny gaps left where letters crossed a ruled line
    6. Crop to the ink bounding box (+ margin)
    7. Resize with padding to target_size x target_size (aspect kept)
    8. 3 channels (gray copied to R,G,B) – MobileNetV2 expects 3 channels
    9. MobileNetV2 normalisation: x / 127.5 - 1  ->  [-1, 1]

NOTE on the order of CLAHE (step 3):
    The original project plan put CLAHE *after* Otsu. CLAHE on an
    already-binary image cannot add information (there are only 2 grey
    levels) and, with tiling, it lifts the black background to grey, so the
    page no longer has a clean ink/background split. CLAHE is therefore
    applied to the grayscale image BEFORE Otsu, where it helps Otsu separate
    faint strokes from an unevenly lit background. Set
    ``clahe_before_otsu=False`` to reproduce the original order for
    comparison.
"""
from __future__ import annotations

from dataclasses import dataclass, asdict, field
from pathlib import Path
from typing import Dict, Optional, Union

import cv2
import numpy as np
from PIL import Image, ImageOps

ArrayOrPath = Union[str, Path, np.ndarray]


@dataclass
class PreprocConfig:
    target_size: int = 224          # MobileNetV2 input size
    work_long_side: int = 1600      # working resolution before processing
    clahe_clip_limit: float = 2.0
    clahe_tile_grid: int = 8
    clahe_before_otsu: bool = True  # see module docstring
    remove_ruled_lines: bool = True
    hline_kernel_frac: float = 0.08  # horizontal line kernel length, fraction of image width
    vline_kernel_frac: float = 0.15  # vertical line kernel length, fraction of image height
    hough_lines: bool = True         # also detect tilted / broken ruled lines with HoughLinesP
    hough_min_len_frac: float = 0.25 # min straight-line length, fraction of image width
    hough_max_gap: int = 15          # px gap allowed inside one ruled line
    hough_max_angle: float = 8.0     # degrees from horizontal / vertical
    hough_thickness: int = 3
    close_kernel: int = 3           # structuring element size (pixels at work res)
    close_iterations: int = 1
    crop_margin_frac: float = 0.02  # margin around ink bbox, fraction of long side
    bbox_min_component_frac: float = 2e-5   # ignore specks smaller than this (area / image area) when finding the bbox
    bbox_ignore_border_components: bool = True  # ignore blobs touching the image edge (shadows, page edges) when finding the bbox
    pad_value: int = 0              # background after inversion is black

    def to_dict(self) -> dict:
        return asdict(self)

    @classmethod
    def from_dict(cls, d: dict) -> "PreprocConfig":
        known = {k: v for k, v in d.items() if k in cls.__dataclass_fields__}
        return cls(**known)


# --------------------------------------------------------------------------
# Loading
# --------------------------------------------------------------------------
def load_gray(src: ArrayOrPath) -> np.ndarray:
    """Load an image as uint8 grayscale.

    Uses PIL so that the EXIF orientation of phone photos is respected
    (otherwise portrait photos can come in rotated) and so that PNG/JPEG
    with alpha or palette all work the same way.
    """
    if isinstance(src, np.ndarray):
        img = src
        if img.ndim == 3:
            if img.shape[2] == 4:
                img = cv2.cvtColor(img, cv2.COLOR_BGRA2GRAY)
            else:
                img = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
        return img.astype(np.uint8)

    with Image.open(src) as im:
        im = ImageOps.exif_transpose(im)
        if im.mode in ("RGBA", "LA", "P"):
            # transparent areas -> white paper
            im = im.convert("RGBA")
            bg = Image.new("RGBA", im.size, (255, 255, 255, 255))
            im = Image.alpha_composite(bg, im)
        return np.array(im.convert("L"), dtype=np.uint8)


# --------------------------------------------------------------------------
# Individual steps
# --------------------------------------------------------------------------
def resize_long_side(gray: np.ndarray, long_side: int) -> np.ndarray:
    h, w = gray.shape[:2]
    scale = long_side / max(h, w)
    if abs(scale - 1.0) < 1e-3:
        return gray
    interp = cv2.INTER_AREA if scale < 1 else cv2.INTER_CUBIC
    return cv2.resize(gray, (max(1, round(w * scale)), max(1, round(h * scale))), interpolation=interp)


def apply_clahe(gray: np.ndarray, cfg: PreprocConfig) -> np.ndarray:
    clahe = cv2.createCLAHE(clipLimit=cfg.clahe_clip_limit,
                            tileGridSize=(cfg.clahe_tile_grid, cfg.clahe_tile_grid))
    return clahe.apply(gray)


def otsu_inverted(gray: np.ndarray) -> np.ndarray:
    """Otsu threshold, inverted: ink -> 255, background -> 0."""
    _, binary = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY_INV + cv2.THRESH_OTSU)
    return binary


def remove_ruled_lines(binary: np.ndarray, cfg: PreprocConfig) -> np.ndarray:
    """Remove long straight horizontal/vertical lines (ruled paper, margins)."""
    h, w = binary.shape
    hk = max(15, int(cfg.hline_kernel_frac * w))
    vk = max(15, int(cfg.vline_kernel_frac * h))
    horiz = cv2.morphologyEx(binary, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_RECT, (hk, 1)))
    vert = cv2.morphologyEx(binary, cv2.MORPH_OPEN, cv2.getStructuringElement(cv2.MORPH_RECT, (1, vk)))
    lines = cv2.bitwise_or(horiz, vert)
    if cfg.hough_lines:
        # tilted or faint (broken) ruled lines that a 1-px kernel misses
        segs = cv2.HoughLinesP(binary, 1, np.pi / 360, threshold=int(cfg.hough_min_len_frac * w * 0.5),
                               minLineLength=int(cfg.hough_min_len_frac * w), maxLineGap=cfg.hough_max_gap)
        if segs is not None:
            for x1, y1, x2, y2 in np.asarray(segs).reshape(-1, 4):
                ang = abs(np.degrees(np.arctan2(y2 - y1, x2 - x1))) % 180
                if min(ang, 180 - ang) <= cfg.hough_max_angle or abs(ang - 90) <= cfg.hough_max_angle:
                    cv2.line(lines, (int(x1), int(y1)), (int(x2), int(y2)), 255, cfg.hough_thickness)
    lines = cv2.dilate(lines, np.ones((3, 3), np.uint8))  # also remove the lines' soft edges
    return cv2.bitwise_and(binary, cv2.bitwise_not(lines))


def morphological_closing(binary: np.ndarray, cfg: PreprocConfig) -> np.ndarray:
    if cfg.close_kernel <= 1:
        return binary
    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (cfg.close_kernel, cfg.close_kernel))
    return cv2.morphologyEx(binary, cv2.MORPH_CLOSE, kernel, iterations=cfg.close_iterations)


def ink_bbox(binary: np.ndarray, cfg: PreprocConfig):
    """Bounding box (x0, y0, x1, y1) of the writing.

    Small specks and blobs touching the image border (shadows, page edges,
    table edges in phone photos) are ignored *only for computing the box*;
    nothing is erased from the image itself.
    Returns None if no ink is found.
    """
    h, w = binary.shape
    n, labels, stats, _ = cv2.connectedComponentsWithStats((binary > 0).astype(np.uint8), connectivity=8)
    if n <= 1:
        return None
    min_area = cfg.bbox_min_component_frac * h * w
    keep = []
    for i in range(1, n):
        x, y, bw, bh, area = stats[i]
        if area < min_area:
            continue
        if cfg.bbox_ignore_border_components and (x == 0 or y == 0 or x + bw >= w or y + bh >= h):
            continue
        keep.append(i)
    if not keep:  # fall back: everything except specks
        keep = [i for i in range(1, n) if stats[i][4] >= min_area] or list(range(1, n))
    s = stats[keep]
    x0, y0 = s[:, 0].min(), s[:, 1].min()
    x1, y1 = (s[:, 0] + s[:, 2]).max(), (s[:, 1] + s[:, 3]).max()
    m = int(round(cfg.crop_margin_frac * max(h, w)))
    return max(0, x0 - m), max(0, y0 - m), min(w, x1 + m), min(h, y1 + m)


def crop_to_ink(binary: np.ndarray, cfg: PreprocConfig) -> np.ndarray:
    box = ink_bbox(binary, cfg)
    if box is None:
        return binary
    x0, y0, x1, y1 = box
    return binary[y0:y1, x0:x1]


def padded_bounds(shape, size: int):
    """Return the content rectangle within the square model input."""
    h, w = shape[:2]
    scale = size / max(h, w)
    nh, nw = max(1, round(h * scale)), max(1, round(w * scale))
    top, left = (size - nh) // 2, (size - nw) // 2
    return left, top, left + nw, top + nh


def resize_with_padding(img: np.ndarray, size: int, pad_value: int = 0) -> np.ndarray:
    """Resize keeping the aspect ratio, then pad to a size x size square.

    INTER_AREA averages pixels, so a thin stroke that becomes thinner than
    one pixel is kept as a grey pixel instead of disappearing.
    """
    left, top, right, bottom = padded_bounds(img.shape, size)
    resized = cv2.resize(img, (right - left, bottom - top), interpolation=cv2.INTER_AREA)
    out = np.full((size, size), pad_value, dtype=np.uint8)
    out[top:bottom, left:right] = resized
    return out


def to_model_input(img_u8: np.ndarray) -> np.ndarray:
    """uint8 (H, W) -> float32 (H, W, 3) in [-1, 1] (MobileNetV2 preprocess_input)."""
    if img_u8.ndim == 2:
        img_u8 = np.repeat(img_u8[..., None], 3, axis=-1)
    return img_u8.astype(np.float32) / 127.5 - 1.0


# --------------------------------------------------------------------------
# Full pipeline
# --------------------------------------------------------------------------
def preprocess_steps(src: ArrayOrPath, cfg: Optional[PreprocConfig] = None) -> Dict[str, np.ndarray]:
    """Run the pipeline and return every intermediate stage (for visual checks)."""
    cfg = cfg or PreprocConfig()
    steps: Dict[str, np.ndarray] = {}
    gray = load_gray(src)
    steps["original_gray"] = gray
    work = resize_long_side(gray, cfg.work_long_side)
    steps["gray"] = work

    if cfg.clahe_before_otsu:
        clahe = apply_clahe(work, cfg)
        steps["clahe"] = clahe
        binary = otsu_inverted(clahe)
        steps["otsu_inv"] = binary
        if cfg.remove_ruled_lines:
            binary = remove_ruled_lines(binary, cfg)
            steps["lines_removed"] = binary
        closed = morphological_closing(binary, cfg)
        steps["closing"] = closed
        final_full = closed
    else:  # original plan order: Otsu -> closing -> CLAHE
        binary = otsu_inverted(work)
        steps["otsu_inv"] = binary
        if cfg.remove_ruled_lines:
            binary = remove_ruled_lines(binary, cfg)
            steps["lines_removed"] = binary
        closed = morphological_closing(binary, cfg)
        steps["closing"] = closed
        clahe = apply_clahe(closed, cfg)
        steps["clahe"] = clahe
        final_full = clahe

    cropped = crop_to_ink(final_full, cfg) if cfg.clahe_before_otsu else _crop_like(final_full, closed, cfg)
    steps["cropped"] = cropped
    steps["final_u8"] = resize_with_padding(cropped, cfg.target_size, cfg.pad_value)
    return steps


def _crop_like(img: np.ndarray, binary: np.ndarray, cfg: PreprocConfig) -> np.ndarray:
    box = ink_bbox(binary, cfg)
    if box is None:
        return img
    x0, y0, x1, y1 = box
    return img[y0:y1, x0:x1]


def preprocess_image(src: ArrayOrPath, cfg: Optional[PreprocConfig] = None) -> np.ndarray:
    """Path/array -> model-ready float32 (target_size, target_size, 3) in [-1, 1].

    This is the single function Django will call at inference time.
    """
    return to_model_input(preprocess_steps(src, cfg)["final_u8"])
