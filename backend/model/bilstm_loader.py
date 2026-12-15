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
