"""Detects words, baselines, and spacing measurements using the reference algorithms."""

import cv2
import numpy as np

def calculate_word_spaces(word_boxes,line_tolerance =25):
    word_boxes = sorted(word_boxes, key=lambda b: (b[1], b[0]))

    lines = []

    for box in word_boxes:
        _, y, _, h = box
        center_y = y + h//2

        added =False
        for line in lines:
            line_center_y = np.mean([b[1] + b[3] // 2 for b in line]) #get the avg center

            if abs(center_y - line_center_y) < line_tolerance:
                line.append(box)
                added = True
                break
        if not added:
            lines.append([box])
    spaces = []

    for line in lines:
        line = sorted(line,key=lambda b: b[0]) 

        for i in range(len(line)-1):
            x1,y1,w1,h1 = line[i]
            x2,y2,w2,h2 = line[i+1]

            gap = x2 - (x1 + w1)  
            
            if gap >0:
                spaces.append({
                    "gap":gap,
                    "from_word": line[i],
                    "to_word": line[i+1],
                    "line_y":y1
                })
    return spaces

def merge_close_lines(lines, min_distance=20):
    if not lines:
        return []

    lines = sorted(lines)
    merged = [lines[0]]

    for y in lines[1:]:
        if abs(y - merged[-1]) <= min_distance:
            merged[-1] = int((merged[-1] + y) / 2)
        else:
            merged.append(y)

    return merged

def handwriting_mask(gray):
    """Remove long, nearly straight marks before measuring handwriting."""
    binary = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY_INV | cv2.THRESH_OTSU)[1]
    height, width = gray.shape
    horizontal = cv2.morphologyEx(binary, cv2.MORPH_OPEN, np.ones((1, max(12, width // 4)), np.uint8))
    vertical = cv2.morphologyEx(binary, cv2.MORPH_OPEN, np.ones((max(12, height // 4), 1), np.uint8))
    rules = cv2.dilate(horizontal | vertical, np.ones((3, 3), np.uint8))
    minimum = max(20, min(height, width) // 3)
    segments = cv2.HoughLinesP(
        binary, 1, np.pi / 180, max(20, minimum // 2),
        minLineLength=minimum, maxLineGap=3,
    )
    if segments is not None:
        for x0, y0, x1, y1 in segments[:, 0]:
            dx, dy = abs(x1 - x0), abs(y1 - y0)
            if min(dx, dy) <= .12 * max(dx, dy):
                cv2.line(rules, (x0, y0), (x1, y1), 255, max(3, round(minimum / 45)))
    return binary & ~rules


def detect_word_boxes(img, ink=None):
    ink = handwriting_mask(img) if ink is None else ink
    height, width = img.shape
    kernel = cv2.getStructuringElement(cv2.MORPH_RECT, (max(3, round(width * .010)), 3))
    contours, _ = cv2.findContours(cv2.dilate(ink, kernel), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    rough_boxes = [cv2.boundingRect(contour) for contour in contours]
    boxes = []
    for x, y, w, h in rough_boxes:
        if not (max(4, width // 100) <= w <= width * .75 and max(4, height // 90) <= h <= height * .24):
            continue
        ink_points = cv2.findNonZero(ink[y:y + h, x:x + w])
        if ink_points is not None:
            dx, dy, ink_width, ink_height = cv2.boundingRect(ink_points)
            left, top = x + dx, y + dy
            if ink_height < max(4, height // 90) or ink_width > 12 * ink_height:
                continue
            if left < width * .025 or left + ink_width > width * .975:
                continue
            if top < height * .025 or top + ink_height > height * .975:
                continue
            boxes.append((left, top, ink_width, ink_height))
    return sorted(boxes, key=lambda box: (box[1] + box[3] / 2, box[0]))


def get_horizontal_projection(image_path, output_path="line_check.jpg", *, gray=None, ink=None, feature_map_path=None):
    if gray is None:
        gray = cv2.imread(image_path, cv2.IMREAD_GRAYSCALE)
    if gray is None or gray.size == 0:
        raise ValueError("Could not read handwriting image")
    ink = handwriting_mask(gray) if ink is None else ink
    boxes = detect_word_boxes(gray, ink)
    result = cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR)
    stroke = max(2, round(max(gray.shape) / 400))
    feature_overlay = result.copy() if feature_map_path is not None else None

    typical_height = float(np.median([h for _, _, _, h in boxes])) if boxes else 0
    rows = []
    for box in boxes:
        _, y, _, h = box
        center = y + h / 2
        if not rows or abs(center - np.median([b[1] + b[3] / 2 for b in rows[-1]])) > typical_height * .65:
            rows.append([])
        rows[-1].append(box)

    baselines, gaps = [], []
    counted_words = 0
    above = below = 0
    for row in rows:
        anchors = [box for box in row if .55 * typical_height <= box[3] <= 1.8 * typical_height]
        if len(anchors) < 2:
            continue
        x0 = min(x for x, _, _, _ in anchors)
        x1 = max(x + w - 1 for x, _, w, _ in anchors)
        centers = np.array([(x + (w - 1) / 2, y + h - 1) for x, y, w, h in anchors], dtype=np.float32)
        origin = (x0 + x1) / 2
        slope = 0.0
        if len(anchors) >= 3 and x1 - x0 > typical_height * 3:
            vx, vy, _, _ = cv2.fitLine(centers, cv2.DIST_HUBER, 0, .01, .01).ravel()
            if abs(vy) <= .2 * abs(vx) and vx != 0:
                slope = float(vy / vx)
        baseline = float(np.median(centers[:, 1] - slope * (centers[:, 0] - origin)))
        residuals = centers[:, 1] - baseline - slope * (centers[:, 0] - origin)
        if np.count_nonzero(np.abs(residuals) <= typical_height * .45) < 2:
            continue
        counted_words += len(anchors)
        gaps.extend(calculate_word_spaces(anchors, line_tolerance=float("inf")))
        baselines.append(round(baseline))
        start_y = round(baseline + slope * (x0 - origin))
        end_y = round(baseline + slope * (x1 - origin))
        cv2.line(result, (x0, start_y), (x1, end_y), (0, 125, 0), stroke * 2, cv2.LINE_AA)
        tolerance = max(3, typical_height * .25)
        for x, y, w, h in anchors:
            local_baseline = baseline + slope * (x + (w - 1) / 2 - origin)
            offset = y + h - 1 - local_baseline
            if offset < -tolerance:
                above += 1
                color = (255, 0, 0)
            elif offset > tolerance:
                below += 1
                color = (0, 255, 255)
            else:
                color = (0, 0, 255)
            corner = (x + w - 1, y + h - 1)
            cv2.rectangle(result, (x, y), corner, color, stroke)
            if feature_overlay is not None and abs(offset) > tolerance:
                cv2.rectangle(feature_overlay, (x, y), corner, color, cv2.FILLED)

    average_gap = float(np.mean([gap["gap"] for gap in gaps])) if gaps else 0
    large_gaps = [gap for gap in gaps if gap["gap"] > average_gap * 1.3]
    for gap in large_gaps:
        x0, y0, w0, h0 = gap["from_word"]
        x1, y1, _, h1 = gap["to_word"]
        start, end = (x0 + w0, y0 + h0 // 2), (x1 - 1, y1 + h1 // 2)
        orange = (0, 120, 255)
        cv2.line(result, start, end, orange, stroke * 2, cv2.LINE_AA)
        if feature_overlay is not None:
            cv2.line(feature_overlay, start, end, orange, max(3, round(typical_height / 3)), cv2.LINE_AA)

    if feature_overlay is not None:
        feature_image = cv2.addWeighted(feature_overlay, .38, cv2.cvtColor(gray, cv2.COLOR_GRAY2BGR), .62, 0)
        if not cv2.imwrite(feature_map_path, feature_image):
            raise OSError("Could not save handwriting feature map")
    if not cv2.imwrite(output_path, result):
        raise OSError("Could not save handwriting annotations")
    return np.sum(ink, axis=1), baselines, below, above, len(gaps), len(large_gaps), counted_words, average_gap


def extractions(file_path, output_path="line_detection_check.jpg", *, gray=None, ink=None, feature_map_path=None):
    return get_horizontal_projection(file_path, output_path, gray=gray, ink=ink, feature_map_path=feature_map_path)
