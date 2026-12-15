// Displays the model score, annotated image, heatmap, and handwriting metrics.
import { useLanguage } from "../language.jsx";
import { useState } from "react";

const metricLabels = {
  lines: "Detected lines",
  words: "Total words",
  above_baseline: "Words above baseline",
  below_baseline: "Words below baseline",
  word_gaps: "Word gaps",
  large_gaps: "Large word gaps",
};

export default function Results({ result, onNew }) {
  const { t } = useLanguage();

  const [heatmap, setHeatmap] = useState(false);
  const percent = result.model_score * 100;
  const aboveCutoff = result.model_score >= (result.classification_cutoff ?? 0.5);
  return (
    <section aria-label={t("Analysis results")}>
      <p className="result-notice">
        <svg  viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 11v5m0-8h.01M22 12a10 10 0 1 1-20 0 10 10 0 0 1 20 0Z" /></svg>
        {t(
          " Research output only. This model score is not a clinical probability or diagnosis. ",
        )}
      </p>
      <div className="panel summary result-summary">
        <div className="score-gauge">
          <svg
            viewBox="0 0 160 100"
            role="img"
            aria-label={t("Model score") + " " + percent.toFixed(1) + "%"}
          >
            <path
              d="M15 82 A65 65 0 0 1 145 82"
              fill="none"
              stroke="var(--soft)"
              strokeWidth="16"
            />
            <path
              d="M15 82 A65 65 0 0 1 145 82"
              fill="none"
              stroke="var(--accent)"
              strokeWidth="16"
              pathLength="100"
              strokeDasharray={percent + " 100"}
            />
            <g transform={"rotate(" + (percent * 1.8 - 90) + " 80 82)"}>
              <path d="M80 82 V29" stroke="var(--ink)" strokeWidth="3" />
              <circle cx="80" cy="82" r="4" fill="var(--ink)" />
            </g>
          </svg>
          <span>{t("Model score")}</span>
        </div>
        <div>
          <p className="eyebrow">{t("ANALYSIS RESULTS")}</p>
          <h2 className={aboveCutoff ? "result-status needs-attention" : "result-status"}>
            {t(
              aboveCutoff
                ? "Above the model classification cutoff"
                : "Below the model classification cutoff",
            )}
          </h2>
          <p className="muted">
            {t(
              " A low score cannot rule out dysgraphia. Interpret this sample alongside the model's limitations. ",
            )}
          </p>
          <div className="result-stats">
            <div>
              <strong>{t(percent.toFixed(1))}%</strong>
              <span>{t("Model output")}</span>
            </div>
            <div>
              <strong>6</strong>
              <span>{t("Metrics analyzed")}</span>
            </div>
          </div>
        </div>
      </div>
      <div className="panel">
        <div className="section-head">
          <h2>{t("Visual analysis")}</h2>
          <div className="tabs">
            <button aria-pressed={!heatmap} onClick={() => setHeatmap(false)}>
              {t(" Annotated sample ")}
            </button>
            <button aria-pressed={heatmap} onClick={() => setHeatmap(true)}>
              {t(" Heatmap ")}
            </button>
          </div>
        </div>
        <div className="analysis-comparison">
          <figure className={!heatmap ? "analysis-frame selected" : "analysis-frame"}>
            <img
              className="analysis-image"
              alt="Detected words and baselines"
              src={"data:image/png;base64," + result.annotated_image}
            />
            <figcaption>{t(" Annotated sample ")}</figcaption>
          </figure>
          <figure className={heatmap ? "analysis-frame selected" : "analysis-frame"}>
            <img
              className="analysis-image"
              alt="Grad-CAM heatmap"
              src={"data:image/png;base64," + result.heatmap_image}
            />
            <figcaption>{t(" Heatmap ")}</figcaption>
          </figure>
        </div>
        {heatmap ? (
          <>
            <p className="muted">
              {t(
                " Warmer colors show writing regions that raised the model score in a masking test. ",
              )}
            </p>
            <div className="heat-scale" />
            <div className="section-head muted">
              <span>{t("Lower contribution")}</span>
              <span>{t("Higher contribution")}</span>
            </div>
          </>
        ) : (
          <p className="muted">
            {t(
              " Blue boxes mark words above the baseline, yellow boxes mark words below it, and red boxes mark other detected words. Green lines mark detected baselines. ",
            )}
          </p>
        )}
      </div>
      <div className="panel">
        <h2>{t("Handwriting metrics")}</h2>
        <div className="metrics">
          {Object.entries(metricLabels).map(([key, label]) => (
            <div className="metric" key={key}>
              <span>{t(label)}</span>
              <strong>{t(result.metrics[key])}</strong>
            </div>
          ))}
        </div>
      </div>
      {onNew && (
        <button className="new-analysis" onClick={onNew}>
          {t(" New analysis ")}
        </button>
      )}
    </section>
  );
}
