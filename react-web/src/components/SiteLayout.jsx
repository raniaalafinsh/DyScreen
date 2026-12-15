// Shared navigation and college identity for the research website.
import { useLanguage } from "../language.jsx";
import { LanguagePicker } from "../language.jsx";
const links = [
  ["home", "Home"],
  ["about", "About us"],
];
export default function SiteLayout({ page, children }) {
  const { t } = useLanguage();

  return (
    <div className={page === "home" ? "site-shell home-shell" : "site-shell"}>
      <a className="skip-link" href="#main-content">
        {t(" Skip to content ")}
      </a>
      <header className="site-header minimal-header">
        <a href="#/home" className="brand" aria-label={t("DyScreen home")}>
          <span className="brand-mark"><svg  viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.7" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true"><path d="m14 6 4 4M4 20l4.5-1 11-11a2.8 2.8 0 0 0-4-4l-11 11L4 20Z" /></svg></span>{t(" DyScreen ")}
        </a>
        <nav aria-label={t("Main navigation")}>
          {links.map(([key, label]) => (
            <a
              key={key}
              href={"#/" + key}
              aria-current={page === key ? "page" : undefined}
            >
              {t(label)}
            </a>
          ))}
        </nav>
        <LanguagePicker />
      </header>
      <main
        id="main-content"
        tabIndex="-1"
        key={page}
        className={"page page-" + page}
      >
        {children}
      </main>
      {(
        <footer className="minimal-footer">
          <a href="https://www.sce.ac.il/" target="_blank" rel="noreferrer">
            <img
              src="/assets/sce-logo.png"
              alt={t("SCE - Shamoon College of Engineering")}
            />
          </a>
          <p>
            {t(" SCE - Shamoon College of Engineering ")}
            <br />
            {t(" Department of Software Engineering ")}
          </p>
        </footer>
      )}
    </div>
  );
}
