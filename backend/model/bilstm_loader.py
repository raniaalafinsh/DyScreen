"""Load the Hebrew CNN-BiLSTM and expose its pre-sigmoid score."""
from functools import lru_cache
from pathlib import Path

CLASSIFICATION_CUTOFF = 0.6621028780937195


@lru_cache(maxsize=1)
def load_model():
    from tensorflow import keras

    model = keras.models.load_model(
        Path(__file__).with_name("cnn_bilstm_B_hebrew_only.keras"),
        compile=False,
    )
    logits = model.get_layer("dysgraphia_score").input
    return keras.Model(model.inputs, [model.output, logits])


@lru_cache(maxsize=1)
def load_gradcam_models():
    """Explain the classifier from the encoder's 14-by-14 feature tensor."""
    from tensorflow import keras

    model = load_model()
    backbone = model.get_layer("spatial_encoder")
    finer_features = backbone.get_layer("block_12_add").output
    encoder = keras.Model(backbone.input, finer_features)
    encoder_tail = keras.Model(finer_features, backbone.output)
    # Keras exposes the width reduction in operations, rather than in layers.
    spatial = next(operation.input for operation in model.operations if operation.name == "mean")
    classifier = keras.Model(spatial, model.outputs)
    features = keras.Input(shape=tuple(finer_features.shape[1:]))
    head = keras.Model(features, classifier(encoder_tail(features, training=False), training=False))
    return encoder, head
