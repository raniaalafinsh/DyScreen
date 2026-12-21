"""Generates Grad-CAM explanations and saves the heatmap overlay."""

import cv2
import numpy as np
import matplotlib
matplotlib.use("Agg")   # non-interactive backend for server use
import matplotlib.pyplot as plt
import tensorflow as tf

from .Model_V3 import INPUT_H, INPUT_W, gentle_preprocessing


def gradcam_for_checkpoint(batch, encoder, head):
    """Explain the dysgraphia logit using the checkpoint's spatial encoder."""
    spatial = encoder(batch, training=False)
    with tf.GradientTape() as tape:
        tape.watch(spatial)
        scores, logits = head(spatial, training=False)
        target = logits[0, 0]
    gradients = tape.gradient(target, spatial)
    if gradients is None:
        raise RuntimeError("Grad-CAM target is disconnected from the spatial encoder")
    weights = tf.reduce_mean(gradients[0], axis=(0, 1))
    attention = tf.nn.relu(tf.reduce_sum(spatial[0] * weights, axis=-1))
    attention = tf.math.divide_no_nan(attention, tf.reduce_max(attention))
    return float(scores[0, 0]), attention.numpy()


def prepare_image_for_gradcam(image_path):
    """Load image from disk and preprocess for the model."""
    img_raw = cv2.imread(image_path)
    if img_raw is None:
        raise FileNotFoundError(f"Could not read image: {image_path}")
    img_raw = cv2.cvtColor(img_raw, cv2.COLOR_BGR2RGB)
    img_processed = gentle_preprocessing(img_raw)
    return np.expand_dims(img_processed, axis=0)

def get_gradcam_heatmap(img_array, model, last_conv_layer_name=None):
    """
    Grad-CAM that finds the last conv layer dynamically.

    Robust to layer-name shifts across Keras versions and save/load cycles.
    """
    base_model = None
    for layer in model.layers:
        if isinstance(layer, tf.keras.Model):
            base_model = layer
            break
    if base_model is None:
        raise ValueError("Could not find any nested model.")

    while True:
        inner_models = [l for l in base_model.layers if isinstance(l, tf.keras.Model)]
        has_conv = any(isinstance(l, tf.keras.layers.Conv2D) for l in base_model.layers)
        if has_conv or not inner_models:
            break
        base_model = inner_models[0]

    target_layer = None
    if last_conv_layer_name:
        try:
            target_layer = base_model.get_layer(last_conv_layer_name)
        except ValueError:
            pass
    if target_layer is None:
        for layer in reversed(base_model.layers):
            if isinstance(layer, tf.keras.layers.Conv2D):
                target_layer = layer
                break
    if target_layer is None:
        raise ValueError(
            f"Could not find any Conv2D layer in nested model '{base_model.name}'."
        )
    print(f"  [Grad-CAM] Using layer '{target_layer.name}' "
          f"in nested model '{base_model.name}'.")

    grad_model = tf.keras.models.Model(
        inputs=base_model.input,
        outputs=[target_layer.output, base_model.output],
    )

    with tf.GradientTape() as tape:
        conv_output, base_output = grad_model(img_array)
        x = base_output

        passed_base = False
        for layer in model.layers:
            if layer.name == base_model.name:
                passed_base = True
                continue
            if not passed_base:
                continue
            if "MultiHeadAttention" in layer.__class__.__name__:
                x = layer(query=x, value=x, key=x)
            else:
                x = layer(x)

        class_channel = x[:, 0]

    grads = tape.gradient(class_channel, conv_output)
    if grads is None:
        raise RuntimeError(
            "Grad-CAM gradients are None. The gradient path between the "
            "target conv layer and the output is broken."
        )
    pooled_grads = tf.reduce_mean(grads, axis=(0, 1, 2))

    conv_output = conv_output[0]
    heatmap = conv_output @ pooled_grads[..., tf.newaxis]
    positive = tf.maximum(tf.squeeze(heatmap), 0)
    return tf.math.divide_no_nan(positive, tf.reduce_max(positive)).numpy()

def overlay_heatmap(display_img_01, heatmap, alpha=0.4):
    """
    Simple uniform-opacity overlay.
    display_img_01: image in [0, 1] range, HxWx3.
    """
    display = (display_img_01 * 255).astype(np.uint8)
    jet_colors = plt.colormaps.get_cmap("jet")(np.uint8(255 * heatmap))
    jet_heatmap = (jet_colors[:, :, :3] * 255).astype(np.uint8)
    jet_heatmap = cv2.resize(jet_heatmap, (display.shape[1], display.shape[0]))
    superimposed = jet_heatmap.astype(np.float32) * alpha + display.astype(np.float32)
    return np.clip(superimposed, 0, 255).astype(np.uint8)

def save_heatmap_only(img_path, heatmap, save_path,
                       max_alpha=0.6, fade_exponent=1.3, display_size=None,
                       opacity_mask=None):
    """
    Save just the heatmap overlay as a PNG. No matplotlib figure, no legend,
    no titles — just the image with the heatmap blended on top.

    Uses attention-proportional opacity so hot spots are colored and cold
    regions stay clear.
    """
    img = cv2.imread(img_path)
    if img is None:
        raise FileNotFoundError(f"Could not read image: {img_path}")
    img = cv2.cvtColor(img, cv2.COLOR_BGR2RGB)
    display_size = display_size or (INPUT_W * 2, INPUT_H * 2)
    img_display = cv2.resize(img, display_size)

    heatmap_resized = cv2.resize(heatmap, display_size, interpolation=cv2.INTER_CUBIC)
    heatmap_resized = np.clip(heatmap_resized, 0, 1)

    jet = matplotlib.colormaps["jet"]
    jet_colored = jet(heatmap_resized)[..., :3]
    jet_colored = (jet_colored * 255).astype(np.float32)

    alpha_map = (heatmap_resized ** fade_exponent) * max_alpha
    if opacity_mask is not None:
        alpha_map *= cv2.resize(opacity_mask, display_size, interpolation=cv2.INTER_LINEAR)
    alpha_3ch = np.stack([alpha_map, alpha_map, alpha_map], axis=-1)

    img_float = img_display.astype(np.float32)
    overlay = jet_colored * alpha_3ch + img_float * (1.0 - alpha_3ch)
    overlay = np.clip(overlay, 0, 255).astype(np.uint8)

    overlay_bgr = cv2.cvtColor(overlay, cv2.COLOR_RGB2BGR)
    cv2.imwrite(save_path, overlay_bgr)
    print(f"Saved: {save_path}")


def save_handwriting_heatmap(img_path, attention, steps, cfg, save_path):
    """Undo model padding and crop, then blend broad regions over the photo."""
    from .preprocessing import ink_bbox, padded_bounds

    ink = steps["closing"]
    height, width = ink.shape
    x0, y0, x1, y1 = ink_bbox(ink, cfg) or (0, 0, width, height)
    size = cfg.target_size
    model_map = cv2.resize(attention, (size, size), interpolation=cv2.INTER_LINEAR)
    left, top, right, bottom = padded_bounds((y1 - y0, x1 - x0), size)
    aligned = np.zeros(ink.shape, dtype=np.float32)
    aligned[y0:y1, x0:x1] = cv2.resize(
        model_map[top:bottom, left:right], (x1 - x0, y1 - y0),
        interpolation=cv2.INTER_LINEAR,
    )

    save_heatmap_only(
        img_path, aligned, save_path, display_size=(width, height),
    )

