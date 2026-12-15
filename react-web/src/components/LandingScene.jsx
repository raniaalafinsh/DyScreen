import { useLanguage } from "../language.jsx";

export default function LandingScene() {
  const { language, t } = useLanguage();

  return (
    <div className="soft-landing">
      <section className="soft-hero">
        <div className="soft-hero-copy">
          <h1>
            {language === "en" ? (
              <>Welcome to <em>DyScreen</em></>
            ) : (
              t("Welcome to DyScreen")
            )}
          </h1>
          <p>{t("Explore handwriting patterns through deep learning.")}</p>
          <div className="soft-actions">
            <a className="button" href="#/analyze">{t("Get Started")}</a>
            <a className="button soft-secondary" href="#/about">{t("About us")}</a>
          </div>
        </div>
      </section>
      <section className="soft-preview" aria-label={t("Visual analysis")}>
        <div className="soft-phones" aria-hidden="true">
          <div className="soft-phone soft-phone-paper">
            <div className="soft-note"><i /><i /><i /><i /></div>
          </div>
          <div className="soft-phone soft-phone-main">
            <div className="soft-preview-score"><span /></div>
            <div className="soft-preview-lines"><i /><i /><i /></div>
          </div>
          <div className="soft-phone soft-phone-map">
            <div className="soft-map-paper" />
          </div>
        </div>
        <ul className="soft-feature-list">
          {["Deep learning", "6 Metrics", "Heatmap", "Model score"].map((label) => (
            <li key={label}>{t(label)}</li>
          ))}
        </ul>
      </section>
    </div>
  );
}
