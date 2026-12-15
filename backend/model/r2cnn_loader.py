"""Load the R2CNN-TRPN checkpoint with its pre-sigmoid score for explanations."""
from functools import lru_cache
from pathlib import Path


@lru_cache(maxsize=1)
def load_model():
    from tensorflow import keras

    model = keras.models.load_model(
        Path(__file__).with_name("r2cnn_trpn_B_hebrew_only.keras"),
        compile=False,
    )
    classifier = model.get_layer("dysgraphia_score")
    # Use the unchanged classifier weights before sigmoid for explanations.
    # This keeps the comparison useful even when the returned score saturates.
    linear_head = keras.layers.Dense(1, name="explanation_logit", trainable=False)
    logit = linear_head(classifier.input)
    linear_head.set_weights(classifier.get_weights())
    return keras.Model(model.inputs, [model.output, logit])
