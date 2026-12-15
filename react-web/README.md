# React website

Start from the project root with .\start.ps1, or run npm run build followed by npm start in this directory. Keep Django running on port 8000.

Read the root README.md for setup, architecture, API responses, error handling, and Wi-Fi testing.

Source files are split into App.jsx, components/Drawing.jsx, components/Results.jsx, and sample.js. main.jsx mounts the application.


## Research website pages

- Home: introduction, animated handwriting illustration, SCE affiliation, and workflow.
- The research: current Hebrew model, planned Arabic work, and interpretation limits.
- About us: student team, academic supervisors, and original model credits.
- Explore the prototype: the existing upload, pen canvas, and analysis results.

Pages use hash navigation (for example, /#/about), so refreshing a page works with the local static server. Purpose comments describe each source file. The CSS respects reduced-motion preferences and supports light/dark themes and small screens.

The SCE logo in public/assets/sce-logo.png is the unchanged logo from the official SCE website:
https://www.sce.ac.il/ver/17/tpl/website/img/SamiSH-logo_2.png?v2
It identifies the college affiliation of this student project. The hero paper is an illustration, not an analyzed sample.

Background video: Mikhail Nilov / Pexels, https://www.pexels.com/video/close-up-of-a-person-writing-on-paper-8872969/ (Pexels free license). Local 12-second handwriting footage is decorative; it is not a research participant sample or a model result. The Arabic model remains planned.

The homepage now uses ClassroomScene.jsx: an original illustrated 22-second classroom loop (entry, paper collection, and writing with pauses). It replaces the real-person footage. Animation can be paused and respects reduced-motion preferences. The scene is illustrative and does not diagnose or depict an actual participant.

The root URL now opens the language-and-upload workflow. During analysis, the app shows an indeterminate loader (the API does not stream stage progress). Results show the raw model score, image annotations, Grad-CAM, six measurements, and a New analysis action. Direct drawing belongs to the Flutter tablet application.
