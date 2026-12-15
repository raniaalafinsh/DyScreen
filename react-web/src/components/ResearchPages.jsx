// Research pages; the opening scene lives in its own small component.
import { useLanguage } from "../language.jsx";
import LandingScene from "./LandingScene.jsx";

export function HomePage() {
  const { t } = useLanguage();

  return <LandingScene />;
}

export function ResearchPage() {
  const { t } = useLanguage();

  return (
    <div className="section-shell content-page">
      <p className="eyebrow">{t("THE RESEARCH")}</p>
      <h1>
        {t(" Understanding writing. ")}
        <br />
        <em>{t("Exploring possibilities.")}</em>
      </h1>
      <p className="page-lead">
        {t(
          " A study of visual handwriting patterns associated with dysgraphia in Hebrew and Arabic. ",
        )}
      </p>
      <div className="detail-grid">
        <article className="panel">
          <h2>{t("Our research direction")}</h2>
          <p>
            {t(
              " We investigate whether deep learning can identify useful visual patterns in handwriting across two right-to-left languages. Planned data collection includes school pupils and college students. ",
            )}
          </p>
          <p>
            {t(
              " The collection methodology uses two passages per language: a shared passage and an age-adapted passage. The current demonstration uses a single Hebrew reference paragraph. ",
            )}
          </p>
        </article>
        <article className="panel">
          <p className="eyebrow">{t("CURRENT STAGE")}</p>
          <h2>{t("Hebrew prototype")}</h2>
          <p>
            {t(
              " The application integrates an existing trained Hebrew handwriting model. It returns a model score, visual annotations, a Grad-CAM heatmap, and handwriting measurements. ",
            )}
          </p>
        </article>
      </div>
      <section className="wide-detail">
        <p className="eyebrow">{t("WHAT COMES NEXT")}</p>
        <h2>{t("Building an Arabic research dataset.")}</h2>
        <p>
          {t(
            " After collecting and reviewing labeled Arabic handwriting, we plan to evaluate the existing model, fine-tune it, and compare performance. Training, validation, and test sets will be separated by writer. We will also examine how adaptation affects Hebrew performance. ",
          )}
        </p>
      </section>
      <section className="scope-panel">
        <h2>{t("How to interpret the prototype")}</h2>
        <p>
          {t(
            " The displayed percentage is the model’s score for a particular image. Its accuracy on new samples requires evaluation. A low score can occur for a positive sample, and visual annotations may contain detection errors. ",
          )}
        </p>
        <p>
          {t(
            " Grad-CAM highlights regions that contribute to the model output. It does not establish why a person has a writing difficulty. This prototype supports research exploration and should be interpreted within that scope. ",
          )}
        </p>
        <p>
          {t(
            " Uploaded images are processed in temporary files. Please use samples without names or identifying details. Selecting a photo only previews it; choosing Analyze sample sends it to the configured research server. ",
          )}
        </p>
      </section>
      <a href="#/analyze" className="button">
        {t(" Explore the prototype ")}
      </a>
    </div>
  );
}

export function AboutPage() {
  const { t } = useLanguage();

  return (
    <div className="section-shell content-page about-modern">
      <p className="eyebrow">{t("ABOUT DYSCREEN")}</p>
      <h1>
        {t(" Every line has a story. ")}
        <br />
        <em>{t("We look a little closer.")}</em>
      </h1>
      <p className="page-lead">
        {t(
          " DyScreen lets you explore handwriting patterns through image analysis and deep learning. Upload a sample to view visual measurements, a heatmap, and a research model score. Hebrew analysis is available; Arabic support is in development. ",
        )}
      </p>
      <section className="about-education">
        <p className="eyebrow">{t("01 / UNDERSTANDING DYSGRAPHIA")}</p>
        <div className="about-definition-grid">
          <article>
            <h2>{t("What are learning disabilities?")}</h2>
            <p>
              {t(
                "Learning disabilities involve persistent difficulties with specific learning skills, such as reading, writing, or mathematics. Each person has a different combination of strengths and support needs.",
              )}
            </p>
          </article>
          <article>
            <h2>{t("What is dysgraphia?")}</h2>
            <p>
              {t(
                "Dysgraphia describes difficulties with handwriting and written expression. Forming letters, arranging writing on a page, or putting thoughts into words can require considerable effort. It is more than a question of neat handwriting.",
              )}
            </p>
          </article>
        </div>
        <h2>{t("What can writing difficulties look like?")}</h2>
        <div className="about-pattern-grid">
          <article>
            <span>01</span>
            <h3>{t("Letter formation")}</h3>
            <p>
              {t("Letters may be difficult to form or vary in size and shape.")}
            </p>
          </article>
          <article>
            <span>02</span>
            <h3>{t("Spacing & alignment")}</h3>
            <p>
              {t(
                "Word spacing and alignment to the baseline are visual patterns we study. The baseline is the reference line along which writing sits.",
              )}
            </p>
          </article>
          <article>
            <span>03</span>
            <h3>{t("Writing effort")}</h3>
            <p>
              {t(
                "Writing can be slow or tiring. A still image cannot measure speed, discomfort, or effort.",
              )}
            </p>
          </article>
          <article>
            <span>04</span>
            <h3>{t("Written expression")}</h3>
            <p>
              {t(
                "Organizing and recording thoughts may be difficult. This extends beyond what our image model examines.",
              )}
            </p>
          </article>
        </div>
        <p className="about-source">
          {t("Educational background: ")}
          <a
            href="https://www.nichd.nih.gov/health/topics/factsheets/learningdisabilities"
            target="_blank"
            rel="noreferrer"
          >
            {t("NICHD: learning disabilities")}
          </a>
          {t(
            ". Handwriting varies with age, language, and experience. These characteristics alone do not establish dysgraphia.",
          )}
        </p>
      </section>
      <section className="about-machine">
        <p className="eyebrow">{t("02 / MACHINE LEARNING")}</p>
        <h2>{t("From a sample to a research insight.")}</h2>
        <p>
          {t(
            "Machine learning finds statistical patterns in labeled examples. Our research asks whether visual patterns can help distinguish handwriting associated with dysgraphia across ages and languages.",
          )}
        </p>
        <div className="about-pattern-grid">
          <article>
            <span>01</span>
            <h3>{t("Collect")}</h3>
            <p>
              {t(
                "Gather labeled handwriting with consent, considering age and language.",
              )}
            </p>
          </article>
          <article>
            <span>02</span>
            <h3>{t("Learn")}</h3>
            <p>
              {t(
                "Train models on examples. Our evaluation plan separates writers across training, validation, and test sets.",
              )}
            </p>
          </article>
          <article>
            <span>03</span>
            <h3>{t("Evaluate")}</h3>
            <p>
              {t(
                "Test on unseen writers, measuring missed positive samples and false alarms.",
              )}
            </p>
          </article>
          <article>
            <span>04</span>
            <h3>{t("Explore")}</h3>
            <p>
              {t(
                "Display a model score, handwriting measurements, and a heatmap for research interpretation.",
              )}
            </p>
          </article>
        </div>
        <aside className="about-model-note">
          <strong>{t("A research score is not a diagnosis.")}</strong>
          <p>
            {t(
              "The current prototype analyzes Hebrew. Arabic data collection and model adaptation are planned. Scores require validation on representative samples; a low score cannot rule out dysgraphia. Heatmaps show regions influencing the model output, not a clinical explanation.",
            )}
          </p>
        </aside>
      </section>
      <section className="about-research">
        <p className="eyebrow">{t("03 / OUR ACADEMIC PROJECT")}</p>
        <h2>{t("What are we researching?")}</h2>
        <p>
          {t(
            " We study visual handwriting patterns associated with dysgraphia in Hebrew and Arabic, using image analysis and deep learning. We examine features such as word spacing, alignment to the baseline, and variation in letter size. ",
          )}
        </p>
        <div className="research-facts">
          <article>
            <h3>{t("Age groups")}</h3>
            <p>
              {t(
                " School pupils in grades 2-6 and 8-10, and college students. Samples are considered in the context of the writer's age and educational stage. ",
              )}
            </p>
          </article>
          <article>
            <h3>{t("Languages")}</h3>
            <p>
              {t(
                " Hebrew and Arabic, both written from right to left. The current model analyzes Hebrew; Arabic data collection and model adaptation are planned. ",
              )}
            </p>
          </article>
        </div>
        <h3>{t("How we collect handwriting")}</h3>
        <p>
          {t(
            " Participants copy two passages in one language: a shared passage and a passage adapted to their age group. Writing is collected on blank white paper without names or identifying details. ",
          )}
        </p>
        <p className="muted">
          {t(
            " This is a research project, not a clinical diagnosis. Participation does not provide a personal diagnosis or clinical assessment. ",
          )}
        </p>
      </section>
      <section className="team-section">
        <p className="eyebrow">{t("THE STUDENT TEAM")}</p>
        <div className="team-grid">
          <article>
            <h3>{t("Rania Alafenish")}</h3>
            <p>{t("Software Engineering student")}</p>
            <span>{t("SCE · Beer-Sheva")}</span>
          </article>
          <article>
            <h3>{t("Doaa Alrabaia")}</h3>
            <p>{t("Software Engineering student")}</p>
            <span>{t("SCE · Beer-Sheva")}</span>
          </article>
        </div>
      </section>
      <section className="supervision">
        <p className="eyebrow">{t("ACADEMIC SUPERVISION")}</p>
        <div>
          <h3>{t("Dr. Irina Rabaev")}</h3>
          <h3>{t("Dr. Elena Even-Simkin")}</h3>
        </div>
      </section>
    </div>
  );
}
