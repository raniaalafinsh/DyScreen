// Captures tablet pen or optional finger strokes and exports a normalized PNG.
import 'ui_language.dart';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

const sampleParagraph =
    'הטכנולוגיה המודרנית משנה את הדרך שבה אנו לומדים ומתקשרים זה עם זה בכל יום. '
    'בעזרת מחשבים וטלפונים חכמים, אפשר למצוא מידע במהירות, לכתוב סיפורים מעניינים ולשתף תמונות עם חברים רחוקים. '
    'למרות השינויים הרבים, חשוב מאוד להמשיך לתרגל גם כתיבה ביד, כיוון שהיא עוזרת לנו לפתח את המחשבה, הזיכרון והיצירתיות שלנו.';

const arabicSampleParagraph =
    'تساعدنا الكتابة باليد على التعبير عن أفكارنا وتنظيمها. نتعلم كل يوم أشياء جديدة، ونشارك ما نتعلمه مع أصدقائنا.';

class DrawingScreen extends StatefulWidget {
  const DrawingScreen({super.key, this.language = 'he'});
  final String language;

  @override
  State<DrawingScreen> createState() => _DrawingScreenState();
}

class _DrawingScreenState extends State<DrawingScreen> {
  final _strokes = <List<Offset>>[];
  int? _pointer;
  bool _saving = false;
  bool _hintShown = false;
  bool _fingerWriting = false;

  Future<void> _useSample() async {
    setState(() => _saving = true);
    try {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      const size = Size(1600, 1132);
      _InkPainter(_strokes).paint(canvas, size);
      final picture = recorder.endRecording();
      try {
        final image = await picture.toImage(1600, 1132);
        try {
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          if (bytes == null) throw StateError('PNG export failed');
          if (mounted) {
            Navigator.pop<Uint8List>(context, bytes.buffer.asUint8List());
          }
        } finally {
          image.dispose();
        }
      } finally {
        picture.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: LText('Could not save the sample. Try again.'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canEdit = !_saving && _pointer == null && _strokes.isNotEmpty;
    return Scaffold(
      appBar: AppBar(
        title: const LText(
          'Draw handwriting sample',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 17),
        ),
        actions: const [InterfaceLanguagePicker()],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: UiLanguage.of(context).text('Undo'),
                onPressed: canEdit ? () => setState(_strokes.removeLast) : null,
                icon: const Icon(Icons.undo),
              ),
              IconButton(
                tooltip: UiLanguage.of(context).text('Clear'),
                onPressed: canEdit ? () => setState(_strokes.clear) : null,
                icon: const Icon(Icons.delete_outline),
              ),
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: FilledButton(
                  onPressed: canEdit ? _useSample : null,
                  child: const LText('Use sample'),
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: {
              ui.PointerDeviceKind.touch,
              ui.PointerDeviceKind.mouse,
              ui.PointerDeviceKind.trackpad,
            },
          ),
          child: ListView(
            physics: _fingerWriting
                ? const NeverScrollableScrollPhysics()
                : null,
            padding: const EdgeInsets.all(16),
            children: [
              const Card(
                child: ListTile(
                  leading: Icon(Icons.info_outline),
                  title: LText(
                    'Write your own text with Apple Pencil or a tablet pen, then tap Use sample. You can also use the optional sample below.',
                  ),
                ),
              ),
              Card(
                child: ExpansionTile(
                  title: const LText('Need a handwriting sample?'),
                  subtitle: const LText('Optional text to copy.'),
                  childrenPadding: const EdgeInsets.all(16),
                  children: [
                    LText(
                      widget.language == 'ar'
                          ? arabicSampleParagraph
                          : sampleParagraph,
                      textDirection: TextDirection.rtl,
                      textAlign: TextAlign.right,
                    ),
                  ],
                ),
              ),
              SwitchListTile(
                title: const LText('Write with a finger'),
                subtitle: const LText(
                  'Keep off when using Apple Pencil to ignore palm touches.',
                ),
                value: _fingerWriting,
                onChanged: _saving
                    ? null
                    : (value) => setState(() => _fingerWriting = value),
              ),
              const SizedBox(height: 16),
              AspectRatio(
                aspectRatio: 1600 / 1132,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    Offset point(Offset value) => Offset(
                      value.dx / constraints.maxWidth,
                      value.dy / constraints.maxHeight,
                    );
                    return Listener(
                      behavior: HitTestBehavior.opaque,
                      onPointerDown: (event) {
                        if (_saving || _pointer != null) return;
                        if (event.kind != ui.PointerDeviceKind.stylus &&
                            event.kind != ui.PointerDeviceKind.invertedStylus &&
                            !(_fingerWriting &&
                                event.kind == ui.PointerDeviceKind.touch)) {
                          if (!_hintShown) {
                            _hintShown = true;
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: LText(
                                  'Use a tablet pen to write on the canvas.',
                                ),
                              ),
                            );
                          }
                          return;
                        }
                        setState(() {
                          _pointer = event.pointer;
                          _strokes.add([point(event.localPosition)]);
                        });
                      },
                      onPointerMove: (event) {
                        if (event.pointer == _pointer) {
                          setState(
                            () => _strokes.last.add(point(event.localPosition)),
                          );
                        }
                      },
                      onPointerUp: (event) => _endStroke(event.pointer),
                      onPointerCancel: (event) => _endStroke(event.pointer),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: _InkPainter(_strokes),
                          child: const SizedBox.expand(),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _endStroke(int pointer) {
    if (_pointer == pointer) setState(() => _pointer = null);
  }
}

class _InkPainter extends CustomPainter {
  const _InkPainter(this.strokes);

  final List<List<Offset>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    canvas.drawColor(Colors.white, BlendMode.src);
    final ink = Paint()
      ..color = Colors.black
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = size.width * 0.005;
    Offset scale(Offset point) =>
        Offset(point.dx * size.width, point.dy * size.height);
    for (final stroke in strokes) {
      final first = scale(stroke.first);
      if (stroke.length == 1) {
        canvas.drawCircle(
          first,
          ink.strokeWidth / 2,
          Paint()..color = Colors.black,
        );
        continue;
      }
      final path = Path()..moveTo(first.dx, first.dy);
      for (final point in stroke.skip(1).map(scale)) {
        path.lineTo(point.dx, point.dy);
      }
      canvas.drawPath(path, ink);
    }
  }

  @override
  bool shouldRepaint(covariant _InkPainter oldDelegate) => true;
}

