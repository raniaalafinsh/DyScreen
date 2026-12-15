// Shows an honest indeterminate loading state while the API processes the sample.
import { useLanguage } from "../language.jsx";
export default function AnalysisLoading() {
  const { t } = useLanguage();

  return (
    <section className="analysis-loading" role="status" aria-live="polite">
      <div className="loading-emblem" aria-hidden="true">
        <svg  viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="m14 6 4 4M4 20l4.5-1 11-11a2.8 2.8 0 0 0-4-4l-11 11L4 20Zm9 0h7" /></svg>
      </div>
      <h1>{t("Analyzing handwriting")}</h1>
      <p>{t("Our model is processing your sample...")}</p>
      <progress aria-label={t("Analysis in progress")} />
      <ul>
        <li>{t("Image submitted")}</li>
        <li>{t("Waiting for model analysis and visual explanations")}</li>
        <li>{t("Results will appear when processing is complete")}</li>
      </ul>
      <small>
        {t(
          " Research use only. The model output does not replace professional evaluation. ",
        )}
      </small>
    </section>
  );
}
