// Language selection and image upload; Arabic previews never use the Hebrew model.
import { useLanguage } from "../language.jsx";
import { useEffect, useRef } from "react";
import { paragraph } from "../sample.js";

export default function SampleUpload({
  language,
  onLanguage,
  onSelect,
  preview,
  busy,
  error,
  onAnalyze,
  onRemove,
}) {
  const { t } = useLanguage();

  const input = useRef(null);
  const alert = useRef(null);

  useEffect(() => {
    if (error) alert.current?.scrollIntoView({ block: "nearest" });
  }, [error]);
  return (
    <>
      <div className="try-intro">
        <span className="research-pill">
          {t(" Explore your handwriting difficulties ")}
        </span>
        <h1>
          {t(" Welcome to ")}
          <span>{t("DyScreen")}</span>
        </h1>
        <p>
          {t(" Explore handwriting patterns through deep learning. ")}
          <br />
          {t(" Choose the language of your sample to get started. ")}
        </p>
        <div className="feature-pills">
          <span>{t("Deep learning")}</span>
          <span>{t("6 Metrics")}</span>
          <span>{t("Heatmap")}</span>
          <span>{t("Model score")}</span>
        </div>
      </div>
      <div className="upload-workspace">
        <fieldset className="language-picker" disabled={busy}>
          <legend>{t("What language is the handwriting?")}</legend>
          <div className="language-options">
            <label className={language === "he" ? "chosen" : ""}>
              <input
                type="radio"
                name="handwriting-language"
                value="he"
                required
                checked={language === "he"}
                onChange={() => onLanguage("he")}
              />
              <span>
                <strong>{t("Hebrew")}</strong>
                <small lang="he" dir="rtl">
                  {t("\u05e2\u05d1\u05e8\u05d9\u05ea")}
                </small>
              </span>
            </label>
            <label className={language === "ar" ? "chosen" : ""}>
              <input
                type="radio"
                name="handwriting-language"
                value="ar"
                required
                checked={language === "ar"}
                onChange={() => onLanguage("ar")}
              />
              <span>
                <strong>{t("Arabic")}</strong>
                <small lang="ar" dir="rtl">
                  {t("\u0627\u0644\u0639\u0631\u0628\u064a\u0629")}
                </small>
              </span>
            </label>
          </div>
        </fieldset>
        {language === "ar" && (
          <p className="language-note" role="status">
            {t(
              " Arabic analysis is not available yet. You can preview your sample here; it will not be sent to the Hebrew model. ",
            )}
          </p>
        )}
        {error && (
          <p className="sample-requirement sample-error" role="alert" ref={alert}>
            {t(error)}
          </p>
        )}
        <input
          ref={input}
          type="file"
          accept="image/png,image/jpeg"
          disabled={!language || busy}
          hidden
          onChange={(event) => {
            onSelect(event.target.files?.[0]);
            event.target.value = "";
          }}
        />
        {!preview ? (
          <button
            className="upload-card"
            disabled={!language || busy}
            onClick={() => input.current.click()}
            onDragOver={(event) => event.preventDefault()}
            onDrop={(event) => {
              event.preventDefault();
              if (language && !busy) onSelect(event.dataTransfer.files?.[0]);
            }}
          >
            <span className="upload-symbol" aria-hidden="true">
              <svg  viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="M12 16V4m-5 5 5-5 5 5M4 16v3a1 1 0 0 0 1 1h14a1 1 0 0 0 1-1v-3" /></svg>
            </span>
            <strong>{t("Upload image")}</strong>
            <span>
              {t(
                language
                  ? "Choose a photo, scan, or drag and drop a handwriting sample"
                  : "Choose Hebrew or Arabic above to continue",
              )}
            </span>
            <small>
              {t("JPG or PNG, up to 10 MB. No identifying details.")}
            </small>
          </button>
        ) : (
          <div className="upload-preview">
            <div className="section-head">
              <span>
                {t(language === "he" ? "Hebrew" : "Arabic")}
                {t(" handwriting sample ")}
              </span>
              <button className="quiet" disabled={busy} onClick={onRemove}>
                {t(" Change image ")}
              </button>
            </div>
            <img src={preview} alt={t("Selected handwriting sample")} />
            <button
              className="analyze-button"
              disabled={busy || language !== "he"}
              onClick={onAnalyze}
            >
              {t(
                busy
                  ? "Analyzing sample..."
                  : language === "ar"
                    ? "Arabic analysis coming later"
                    : "Analyze sample",
              )}
            </button>
          </div>
        )}
        {language === "he" && !preview && (
          <>
            <details className="copy-instructions">
              <summary>{t("Need a handwriting sample?")}</summary>
              <p>
                {t(
                  " Copy this reference paragraph on blank white paper, then upload a clear photo. ",
                )}
              </p>
              <p className="paragraph" lang="he" dir="rtl">
                {t(paragraph)}
              </p>
            </details>
          </>
        )}
        {busy && (
          <p role="status" className="muted">
            {t(" Generating the model score, measurements, and heatmap. ")}
          </p>
        )}
      </div>
    </>
  );
}
