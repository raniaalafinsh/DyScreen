# DyScreen

DyScreen analyzes Hebrew handwriting using React for the website, Flutter for the mobile interface, and Django for the Python API. The current prototype uses the Hebrew-trained CNN-BiLSTM checkpoint with its recorded classification cutoff. Arabic fine-tuning is planned after labeled data collection.

## Start the website

Open PowerShell in this project folder and run:

```powershell
.\start.ps1
```

Two terminal windows open. Keep both running. Once the React build finishes, open **http://127.0.0.1:9300**.

If PowerShell blocks script execution, use the manual commands below in two VS Code terminals. No environment activation is required.

**Terminal 1, from the project root**

```powershell
.\.venv\Scripts\python.exe -m django runserver 127.0.0.1:8000 --settings=backend.settings --noreload
```

**Terminal 2**

```powershell
cd react-web
npm run build
npm start
```

Stop a server with Ctrl+C in its terminal. After changing Python code, restart Django because the launch command uses --noreload. After changing React code, run npm run build and refresh the browser.

## Flutter preview with the matching website style

Open **http://127.0.0.1:9203/** for the refreshed Flutter preview. React remains at **http://127.0.0.1:9300/**. Flutter includes direct tablet handwriting and the matching About us page.

To serve the existing Flutter build from the project root:

```powershell
node --preserve-symlinks --preserve-symlinks-main scripts/preview-flutter.cjs
```

This serves `build/flutter-styled` and forwards analysis requests to Django on port 8000. Keep Django running for analysis. Native iOS/Android builds are separate from this browser preview.

## First-time setup

Requirements are Python 3.12, Node.js with npm, and the supplied checkpoint at **backend/model/cnn_bilstm_B_hebrew_only.keras**.

From the project root:

```powershell
py -3.12 -m venv .venv
.\.venv\Scripts\python.exe -m pip install -r backend/requirements.txt
cd react-web
npm install
cd ..
```

If the Python launcher is unavailable, use the full path to your Python 3.12 executable. The existing .venv and node_modules can be reused on this PC. Recreate them after moving the project to another machine.

## Find your way through the code

| Location | Responsibility |
|---|---|
| react-web/src/main.jsx | Mount React and load the stylesheet |
| react-web/src/App.jsx | Theme, photo selection, preview, and analysis request state |
| react-web/src/components/Drawing.jsx | Tablet pen input, undo, clear, and PNG export |
| react-web/src/components/Results.jsx | Model score, image/heatmap tabs, and measurements |
| react-web/src/sample.js | Hebrew copying paragraph |
| react-web/src/style.css | Responsive layout and light/dark colors |
| react-web/build.mjs | Bundle React into react-web/dist |
| react-web/server.mjs | Serve the website and forward API requests to Django |
| lib/main.dart | Flutter app, theme, and sample selection |
| lib/drawing_screen.dart | Flutter stylus canvas and PNG export |
| lib/analysis_api.dart | Flutter HTTP request and readable error messages |
| lib/analysis_screen.dart | Flutter results display |
| backend/urls.py | API routes |
| backend/views.py | Request validation and safe error responses |
| backend/health.py | Lightweight server health endpoint |
| backend/services/analysis.py | Coordinate model inference, measurements, and heatmap |
| backend/model/loader.py | Cache the trained model and adapt the saved pooling layer |
| backend/model/Model_V3.py | Reference model architecture and preprocessing |
| backend/model/features.py | Reference word, baseline, and spacing measurements |
| backend/model/heatmaps.py | Reference Grad-CAM computation and overlay |
| backend/model/cnn_bilstm_B_hebrew_only.keras | Active CNN-BiLSTM checkpoint |
| backend/model/final_model.keras | Previous Hebrew checkpoint retained as a backup |
| backend/settings.py | Local Django configuration |
| scripts/ | Readable startup scripts |
| android/, ios/ | Generated Flutter platform projects |

The .local-sdk, .venv, node_modules, build, dist, and .dart_tool directories hold tools or generated files. The main application code lives in the sections listed above.

## What happens after Analyze sample

1. React or Flutter sends a photo to POST /api/analyze/.
2. Django validates the format, size, and pixel count, normalizes orientation, and saves a temporary PNG.
3. The analysis service preprocesses the image using the Hebrew training pipeline, including grayscale conversion, CLAHE, inverted Otsu, removal of ruled lines, closing, ink cropping, 224×224 padding and [-1, 1] normalization.
4. The cached checkpoint produces the model score. Feature extraction suppresses page rules and frames, fits baselines to detected word bottoms, and returns six measurements. The annotated image marks detected baseline deviations and unusually wide word gaps. Red shows the strongest positive contribution to the model score in this image.
5. Django returns JSON. The interface displays the response.
6. Temporary image files are deleted after the request.

The React website uses a same-origin API path. Its Node server forwards requests to Django at 127.0.0.1:8000. Keep Django and React running together.

## API contract

| Endpoint | Response |
|---|---|
| GET /api/health/ | status=ok and service=dyscreen-api |
| POST /api/analyze/ | Multipart photo field; returns model_score, metrics, annotated_image, and heatmap_image |

The two returned images are base64 PNG strings. Metrics are lines, words, above_baseline, below_baseline, word_gaps, and large_gaps.

Uploads must be JPG or PNG, at most 10 MB and 20 million pixels. The score is the model's output for the image. The active Hebrew CNN-BiLSTM classification cutoff is 0.6621028780937195. This is an initial screening result and requires research interpretation.

## Common problems

| Message or symptom | Action |
|---|---|
| Website cannot be reached | Start the React terminal and use port 9300 |
| Django unavailable / HTTP 502 | Start the backend terminal; check port 8000 |
| Port already in use | Close the earlier server terminal before starting another |
| Invalid photo / HTTP 400 or 413 | Use a readable JPG or PNG within the size and pixel limits |
| Analysis failed / HTTP 500 | Read the Python traceback in the Django terminal |
| Analysis timed out | Check the Django terminal; first model loading may be slower |
| Module/package missing | Repeat the appropriate first-time dependency installation |
| Python Access denied from an agent session | Run the startup command from your own VS Code terminal |
| Old website still appears | Build React again and use Ctrl+Shift+R |
| Cannot draw with a mouse/finger | The drawing canvas accepts pen input; use a tablet pen or upload a photo |

Check Django in your browser at http://127.0.0.1:8000/api/health/ after restarting it with the current code. The equivalent React proxy check is http://127.0.0.1:9300/api/health/.

## Flutter development

The root lib directory remains the Flutter source root so the generated platform projects continue to find it.

```powershell
.\.local-sdk\flutter\bin\flutter.bat pub get
.\.local-sdk\flutter\bin\flutter.bat analyze
.\.local-sdk\flutter\bin\flutter.bat run -d chrome --dart-define=DYSCREEN_API_URL=http://127.0.0.1:8000
```

For Android/iOS, supply a Django address reachable by that device using DYSCREEN_API_URL. The web origin is used by default for Flutter builds served through a proxy. Android/iOS device testing remains pending. iOS builds require macOS and Xcode.

## iPad and Wi-Fi testing

The local website defaults to 127.0.0.1, which refers to the device opening it. For Wi-Fi testing, find the PC's Wi-Fi IPv4 address with ipconfig and start React using that exact address:

```powershell
cd react-web
npm run build
$env:DYSCREEN_HOST = 'YOUR_PC_WIFI_IPV4'
npm start
```

On the iPad, open http://YOUR_PC_WIFI_IPV4:9300 in Safari. Both devices must share the network, the PC must stay awake, and the React and Django terminals must stay running. Network isolation or firewall rules can prevent device access. The same-origin React proxy forwards analysis to Django locally.

## Model provenance and current scope

The previous checkpoint and original feature and heatmap code came from https://github.com/khmelfe/Dyscreen. Django now loads the supplied CNN-BiLSTM export with the Hebrew preprocessing settings used by the archived CNN-BiLSTM training run. The exported filename is preserved.

React and Flutter implement the user interfaces. Django integrates validation and the analysis pipeline. No persistent user/result database is configured. The prototype supports English, Hebrew, and Arabic interface languages and an optional Hebrew copying prompt. The two-passage research collection protocol should be confirmed with the supervisors before adapting the prototype to collection.

Arabic collection, cleaning, writer-level training/validation/test splitting, fine-tuning, and systematic evaluation remain future work.


Tablet writing: select Hebrew or Arabic in the Flutter app, then choose Write on iPad / tablet. Apple Pencil / stylus input ignores touch by default. An explicit Write with a finger toggle enables touch drawing and locks scrolling while it is on. Use sample exports the strokes as a PNG. Arabic drawing/preview is supported; Arabic model analysis remains disabled pending training. Native iOS packaging and a physical iPad check still require a Mac/iPad build workflow.

## Interface languages

Use the language selector in the header to choose English, עברית, or العربية. The preference is saved on this browser/device. Hebrew and Arabic switch the layout to right-to-left. The interface language is separate from the handwriting language: switching it does not select a different model or translate the submitted handwriting. Arabic model analysis remains unavailable pending training.

Both interfaces use `shared/translations.json`. Edit the readable `shared/translations.tsv` rows (English, Hebrew, Arabic separated by `|`), then run `node scripts/build-translations.cjs` and rebuild React and Flutter. Run `node scripts/check-translations.cjs` to check completeness. React uses `useLanguage().t(...)`; Flutter uses `LText` and `UiLanguage`. Keep actual handwriting paragraphs in their original language.

The Flutter language tests verify right-to-left direction, unchanged handwriting selection, and preserved tablet ink: `flutter test test/interface_language_test.dart`.

## Verification

Start Django and React in separate terminals, then run `.\scripts\run-tests.ps1` from PowerShell. The runner uses the project Python virtual environment and prefers Flutter on PATH, with the bundled SDK as a fallback.

| Layer | Coverage |
|---|---|
| Python unit | Image normalization and letterboxing, handwriting feature calculations, and score-based explanation masking |
| Django integration | Upload constraints, unsupported languages, CORS, temporary-file cleanup, safe error responses, and inference with the real Hebrew checkpoint |
| Web HTTP end to end | React server proxy through Django, including live model inference and an unavailable-backend response |
| Translations | Hebrew and Arabic catalog completeness |
| Flutter widgets | RTL, independent UI and handwriting language, and ink preservation when changing UI language |

The web suite exercises the HTTP path. Browser interaction, device testing, and model evaluation each require separate verification.

### Hebrew held-out evaluation

The archived writer-disjoint test split contains 22 pages, with 4 positive and 18 negative samples. Both checkpoints used their previously selected cutoff on the same prepared images.

| Checkpoint | ROC AUC | Accuracy | Recall | Precision | Specificity | F1 | False positives |
|---|---:|---:|---:|---:|---:|---:|---:|
| Hebrew baseline | 0.528 | 50.0% | 75.0% | 23.1% | 44.4% | 0.353 | 10/18 |
| Hebrew CNN-BiLSTM | 0.792 | 59.1% | 100% | 30.8% | 50.0% | 0.471 | 9/18 |

The small holdout limits the conclusions. The CNN-BiLSTM detected all four positive pages and flagged half of the negative pages. The comparison can be reproduced with the restricted prepared-image archive, the archived split, and both checkpoints.

```powershell
.\.venv\Scripts\python.exe .\scripts\evaluate-hebrew-holdout.py PREPARED_IMAGES_ZIP SPLITS_ZIP --model BASELINE_CHECKPOINT 0.6134505271911621 --model .\backend\model\cnn_bilstm_B_hebrew_only.keras 0.6621028780937195
```
