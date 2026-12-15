// Starts Flutter and manages theme, sample selection, and preview.
import 'ui_language.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analysis_screen.dart';
import 'drawing_screen.dart';
import 'home_video.dart';
import 'about_screen.dart';
import 'research_widgets.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await UiLanguage.instance.load();
  runApp(LanguageScope(child: const DyScreenApp()));
}

class DyScreenApp extends StatefulWidget {
  const DyScreenApp({super.key});

  @override
  State<DyScreenApp> createState() => _DyScreenAppState();
}

class _DyScreenAppState extends State<DyScreenApp> {
  final _preferences = SharedPreferencesAsync();
  bool _dark = false;

  @override
  void initState() {
    super.initState();
    _loadTheme();
  }

  Future<void> _loadTheme() async {
    try {
      final dark = await _preferences.getBool('dark_mode');
      if (mounted) setState(() => _dark = dark ?? false);
    } on Exception catch (error) {
      debugPrint('Could not load theme: $error');
    }
  }

  Future<void> _setTheme(bool dark) async {
    setState(() => _dark = dark);
    try {
      await _preferences.setBool('dark_mode', dark);
    } on Exception catch (error) {
      debugPrint('Could not save theme: $error');
    }
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    scaffoldBackgroundColor: researchBackground,
    cardTheme: CardThemeData(
      color: researchPanel,
      surfaceTintColor: researchPanel,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: researchLine),
      ),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: researchPanel,
      foregroundColor: researchInk,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: researchBlue,
        foregroundColor: researchInk,
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 24),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    ),
    colorScheme: ColorScheme.fromSeed(
      seedColor: researchAccent,
      brightness: brightness,
    ),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'DyScreen',
    debugShowCheckedModeBanner: false,
    locale: Locale(UiLanguage.of(context).code),
    supportedLocales: const [Locale('en'), Locale('he'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    theme: _theme(Brightness.dark),
    darkTheme: _theme(Brightness.dark),
    themeMode: _dark ? ThemeMode.dark : ThemeMode.light,
    home: SampleScreen(dark: _dark, setTheme: _setTheme),
  );
}

class SampleScreen extends StatefulWidget {
  const SampleScreen({super.key, required this.dark, required this.setTheme});

  final bool dark;
  final ValueChanged<bool> setTheme;

  @override
  State<SampleScreen> createState() => _SampleScreenState();
}

class _SampleScreenState extends State<SampleScreen> {
  final _picker = ImagePicker();
  Uint8List? _sample;
  bool _showAnalysis = false;
  bool _busy = false;
  bool _failed = false;
  String? _language;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _readPhoto(() async {
        final response = await _picker.retrieveLostData();
        if (response.exception case final error?) throw error;
        return response.files?.firstOrNull;
      });
    }
  }

  Future<void> _readPhoto(Future<XFile?> Function() pick) async {
    setState(() {
      _busy = true;
      _failed = false;
    });
    try {
      final photo = await pick();
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      if (bytes.isEmpty) throw const FormatException('Empty photo');
      if (mounted)
        setState(() {
          _sample = bytes;
          _showAnalysis = true;
        });
    } on Exception {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _draw() async {
    final sample = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        builder: (_) => DrawingScreen(language: _language ?? 'he'),
      ),
    );
    if (mounted && sample != null) {
      setState(() {
        _sample = sample;
        _failed = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final sample = _sample;
    return Scaffold(
      extendBodyBehindAppBar: !_showAnalysis,
      appBar: ResearchHeader(
        overlay: !_showAnalysis,
        onHome: () => setState(() => _showAnalysis = false),
        onAbout: () => Navigator.of(
          context,
        ).push<void>(MaterialPageRoute(builder: (_) => const AboutScreen())),
      ),
      body: !_showAnalysis
          ? HomeVideo(onGetStarted: () => setState(() => _showAnalysis = true))
          : SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 800),
                  child: ListView(
                    key: const ValueKey('analysis'),
                    padding: const EdgeInsets.all(24),
                    children: [
                      const SizedBox(height: 24),
                      Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            vertical: 7,
                            horizontal: 13,
                          ),
                          decoration: BoxDecoration(
                            color: researchSoft,
                            borderRadius: BorderRadius.circular(30),
                          ),
                          child: const LText(
                            'Explore your handwriting difficulties',
                            style: TextStyle(
                              fontSize: 11,
                              color: researchAccent,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 25),
                      const LText(
                        'Welcome to DyScreen',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -1,
                          color: researchInk,
                        ),
                      ),
                      const SizedBox(height: 16),
                      const LText(
                        'Explore handwriting patterns through deep learning.\nChoose the language of your sample to get started.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.8,
                          color: researchMuted,
                        ),
                      ),
                      const SizedBox(height: 26),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final label in [
                            'Deep learning',
                            '6 Metrics',
                            'Heatmap',
                            'Model score',
                          ])
                            Chip(
                              label: LText(
                                label,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: researchInk,
                                ),
                              ),
                              backgroundColor: researchPanel,
                              side: const BorderSide(color: researchLine),
                            ),
                        ],
                      ),
                      const SizedBox(height: 40),
                      const LText(
                        'What language is the handwriting?',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: researchInk,
                        ),
                      ),
                      const SizedBox(height: 16),
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(value: 'he', label: LText('Hebrew')),
                          ButtonSegment(value: 'ar', label: LText('Arabic')),
                        ],
                        selected: _language == null ? <String>{} : {_language!},
                        emptySelectionAllowed: true,
                        onSelectionChanged: _busy
                            ? null
                            : (values) => setState(() {
                                _language = values.firstOrNull;
                                _sample = null;
                              }),
                      ),
                      if (_language == 'ar')
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: LText(
                            'Arabic writing and preview are available. Model analysis will be added after training.',
                          ),
                        ),
                      if (_language != null)
                        Card(
                          child: ExpansionTile(
                            key: ValueKey(_language),
                            title: const LText('Need a handwriting sample?'),
                            subtitle: const LText(
                              'Optional: use your own writing or try this text.',
                            ),
                            childrenPadding: const EdgeInsets.all(16),
                            children: [
                              LText(
                                _language == 'ar'
                                    ? arabicSampleParagraph
                                    : sampleParagraph,
                                textDirection: TextDirection.rtl,
                                textAlign: TextAlign.right,
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: _busy || _language == null ? null : _draw,
                        icon: const Icon(Icons.draw_outlined),
                        label: const LText('Write on iPad / tablet'),
                      ),
                      OutlinedButton.icon(
                        onPressed: _busy || _language == null
                            ? null
                            : () => _readPhoto(
                                () => _picker.pickImage(
                                  source: ImageSource.gallery,
                                  requestFullMetadata: false,
                                ),
                              ),
                        icon: const Icon(Icons.upload_file_outlined),
                        label: const LText('Upload handwriting photo'),
                      ),
                      const SizedBox(height: 18),
                      if (_busy) const LinearProgressIndicator(),
                      if (_failed)
                        const LText('Could not open the photo. Try again.'),
                      if (sample != null) ...[
                        const SizedBox(height: 16),
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 380),
                          child: Image.memory(
                            sample,
                            fit: BoxFit.contain,
                            semanticLabel: 'Selected handwriting sample',
                            errorBuilder: (_, _, _) =>
                                const LText('Could not preview this photo.'),
                          ),
                        ),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _busy || _language != 'he'
                              ? null
                              : () => Navigator.of(context).push<void>(
                                  MaterialPageRoute(
                                    builder: (_) =>
                                        AnalysisScreen(photo: sample),
                                  ),
                                ),
                          icon: const Icon(Icons.analytics_outlined),
                          label: const LText('Analyze sample'),
                        ),
                        TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _sample = null),
                          child: const LText('Remove sample'),
                        ),
                      ],
                      const CollegeFooter(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }
}
