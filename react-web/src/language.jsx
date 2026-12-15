// Shares interface language, remembered preferences, and text translation across React pages.
import { createContext, useContext, useEffect, useMemo, useState } from "react";
import catalog from "../../shared/translations.json";
const normalize = (text) =>
  text
    .replace(/[‘’]/g, "'")
    .replace(/[–—]/g, "-")
    .replace(/\s+/g, " ")
    .trim()
    .toLowerCase();
const lookup = new Map(
  Object.entries(catalog).map(([key, value]) => [normalize(key), value]),
);
const LanguageContext = createContext(null);
export const interfaceLanguages = [
  ["en", "English"],
  ["he", "עברית"],
  ["ar", "العربية"],
];
export function translate(text, language) {
  if (typeof text !== "string" || language === "en") return text;
  const translated = lookup.get(normalize(text))?.[language];
  if (!translated) return text; // Proper names and handwriting content stay as supplied.
  return (
    (text.startsWith(" ") ? " " : "") +
    translated +
    (text.endsWith(" ") ? " " : "")
  );
}
export function LanguageProvider({ children }) {
  const [language, setLanguage] = useState(() => {
    try {
      const saved = localStorage.getItem("dyscreen-ui-language");
      return ["en", "he", "ar"].includes(saved) ? saved : "en";
    } catch {
      return "en";
    }
  });
  useEffect(() => {
    document.documentElement.lang = language;
    document.documentElement.dir = language === "en" ? "ltr" : "rtl";
    try {
      localStorage.setItem("dyscreen-ui-language", language);
    } catch {
      /* Private mode may block storage. */
    }
  }, [language]);
  const value = useMemo(
    () => ({ language, setLanguage, t: (text) => translate(text, language) }),
    [language],
  );
  return (
    <LanguageContext.Provider value={value}>
      {children}
    </LanguageContext.Provider>
  );
}
export function useLanguage() {
  return useContext(LanguageContext);
}
export function LanguagePicker() {
  const { language, setLanguage, t } = useLanguage();
  return (
    <label className="interface-language">
      <span className="sr-only">{t("Interface language")}</span>
      <select
        aria-label={t("Interface language")}
        value={language}
        onChange={(e) => setLanguage(e.target.value)}
      >
        {interfaceLanguages.map(([code, name]) => (
          <option key={code} value={code} lang={code}>
            {name}
          </option>
        ))}
      </select>
    </label>
  );
}
