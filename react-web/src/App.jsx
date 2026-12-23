// Manages the selected sample, saved theme, and analysis request state.
import { useEffect, useRef, useState } from "react";
import AnalysisLoading from "./components/AnalysisLoading.jsx";
import Results from "./components/Results.jsx";
import SampleUpload from "./components/SampleUpload.jsx";
import LandingScene from "./components/LandingScene.jsx";
import SiteLayout from "./components/SiteLayout.jsx";
import { ResearchPage, AboutPage } from "./components/ResearchPages.jsx";
function currentPage() {
  const route = window.location.hash.slice(2);
  return ["home", "research", "about", "analyze"].includes(route)
    ? route
    : "home";
}

export default function App() {
  const [page, setPage] = useState(currentPage);
  useEffect(() => {
    const navigate = () => {
      if (window.location.hash === "#main-content") return;
      setPage(currentPage());
      window.scrollTo(0, 0);
    };
    window.addEventListener("hashchange", navigate);
    return () => window.removeEventListener("hashchange", navigate);
  }, []);
  const [dark, setDark] = useState(() => {
    try {
      return localStorage.getItem("dyscreen-dark") !== "false";
    } catch {
      return true;
    }
  });
  const [language, setLanguage] = useState("");
  const [sample, setSample] = useState(null);
  const [preview, setPreview] = useState("");
  const [result, setResult] = useState(null);
  const [busy, setBusy] = useState(false);
  const [error, setError] = useState("");
  const abort = useRef(null);
  useEffect(() => {
    document.documentElement.dataset.theme = dark ? "dark" : "light";
    try {
      localStorage.setItem("dyscreen-dark", String(dark));
    } catch {
      /* Storage may be unavailable in private browsing. */
    }
  }, [dark]);
  useEffect(() => {
    if (!sample) {
      setPreview("");
      return;
    }
    const url = URL.createObjectURL(sample);
    setPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [sample]);
  useEffect(() => () => abort.current?.abort(), []);

  function select(file) {
    if (!file || !language || busy) return;
    if (
      !["image/jpeg", "image/png"].includes(file.type) ||
      !file.size ||
      file.size > 10 * 1024 * 1024
    ) {
      setError("Choose a JPG or PNG image under 10 MB.");
      return;
    }
    setSample(file);
    setResult(null);
    setError("");
  }
  async function analyze() {
    if (!sample || busy || language !== "he") return;
    setBusy(true);
    setError("");
    setResult(null);
    const controller = new AbortController();
    abort.current = controller;
    const timeout = setTimeout(() => controller.abort(), 120000);
    try {
      const data = new FormData();
      data.append("photo", sample);
      data.append("language", language);
      const response = await fetch("/api/analyze/", {
        method: "POST",
        body: data,
        signal: controller.signal,
      });
      if (response.status === 422) {
        const { error } = await response.json();
        if (error === "insufficient_handwriting") {
          throw new Error("Not enough handwriting detected. Upload a clear photo of a handwritten paragraph.");
        }
        if (error === "arabic_model_not_available") {
          throw new Error(
            "Arabic analysis is not available yet. Please select a Hebrew sample for the current model.",
          );
        }
      }
      if (response.status === 502)
        throw new Error(
          "Django is unavailable. Start the analysis server on your PC, then try again.",
        );
      if (response.status === 400 || response.status === 413)
        throw new Error(
          "The server could not read this image. Choose a JPG or PNG under 10 MB.",
        );
      if (!response.ok)
        throw new Error(
          "The analysis failed on the server. Check the Django terminal for details.",
        );
      const value = await response.json();
      if (
        !Number.isFinite(value.model_score) ||
        value.model_score < 0 ||
        value.model_score > 1 ||
        !value.metrics ||
        !value.annotated_image ||
        !value.heatmap_image
      ) {
        throw new Error(
          "The server returned an incomplete result. Please try again.",
        );
      }
      setResult(value);
    } catch (failure) {
      setError(
        failure.name === "AbortError"
          ? "The analysis timed out. Please try again."
          : failure instanceof TypeError
            ? "Cannot reach the analysis server. Keep both DyScreen server windows open and try again."
            : failure.message,
      );
    } finally {
      clearTimeout(timeout);
      abort.current = null;
      setBusy(false);
    }
  }
  return (
    <SiteLayout page={page} dark={dark} setDark={setDark}>
      {page === "research" && <ResearchPage />}
      {page === "about" && <AboutPage />}
      {page === "home" && <LandingScene />}
      {page === "analyze" && (
        <div className="try-page">
          {busy ? (
            <AnalysisLoading />
          ) : result ? (
            <div className="analysis-shell results-shell">
              <Results
                result={result}
                onNew={() => {
                  setSample(null);
                  setResult(null);
                  setError("");
                  window.scrollTo(0, 0);
                }}
              />
            </div>
          ) : (
            <SampleUpload
              language={language}
              onLanguage={(value) => {
                setLanguage(value);
                setSample(null);
                setResult(null);
                setError("");
              }}
              onSelect={select}
              preview={preview}
              busy={busy}
              error={error}
              onAnalyze={analyze}
              onRemove={() => {
                setSample(null);
                setResult(null);
                setError("");
              }}
            />
          )}
        </div>
      )}
    </SiteLayout>
  );
}
