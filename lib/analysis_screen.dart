// Sends handwriting to Django and displays the score, images, and measurements.
import 'ui_language.dart';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'analysis_api.dart';
import 'research_widgets.dart';

class AnalysisScreen extends StatefulWidget {
  const AnalysisScreen({super.key, required this.photo});

  final Uint8List photo;

  @override
  State<AnalysisScreen> createState() => _AnalysisScreenState();
}

class _AnalysisScreenState extends State<AnalysisScreen> {
  late Future<Map<String, dynamic>> _analysis;
  bool _showHeatmap = false;

  @override
  void initState() {
    super.initState();
    _analysis = _analyze();
  }

  Future<Map<String, dynamic>> _analyze() => analyzeHandwriting(widget.photo);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const LText('Analysis results'),
        actions: const [InterfaceLanguagePicker()],
      ),
      body: SafeArea(
        child: FutureBuilder(
          future: _analysis,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 480),
                  child: Padding(
                    padding: const EdgeInsets.all(30),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircleAvatar(
                          radius: 38,
                          backgroundColor: Color(0xFF008FA8),
                          child: Icon(
                            Icons.psychology_outlined,
                            size: 38,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 28),
                        const LText(
                          'Analyzing handwriting',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w600,
                            color: researchInk,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const LText(
                          'Our model is processing your sample...',
                          style: TextStyle(color: researchMuted),
                        ),
                        const SizedBox(height: 35),
                        const LinearProgressIndicator(),
                        const SizedBox(height: 28),
                        const LText(
                          'Waiting for model analysis and visual explanations',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: researchMuted),
                        ),
                        const SizedBox(height: 38),
                        const LText(
                          'Research use only. The output does not replace professional evaluation.',
                          textAlign: TextAlign.center,
                          style: TextStyle(fontSize: 11, color: researchMuted),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }
            final result = snapshot.data;
            if (result == null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LText(
                        snapshot.error is AnalysisFailure
                            ? (snapshot.error as AnalysisFailure).message
                            : 'Could not analyze this sample. Check the server and try again.',
                      ),
                      TextButton(
                        onPressed: () => setState(() => _analysis = _analyze()),
                        child: const LText('Try again'),
                      ),
                    ],
                  ),
                ),
              );
            }
            return _results(context, result);
          },
        ),
      ),
    );
  }

  Widget _results(BuildContext context, Map<String, dynamic> result) {
    final theme = Theme.of(context);
    final metrics = result['metrics'] as Map<String, dynamic>;
    final score = (result['model_score'] as num).toDouble();
    final percent = score * 100;
    final cutoff = (result['classification_cutoff'] as num?) ?? 0.5;
    const labels = {
      'lines': 'Detected lines',
      'words': 'Total words',
      'above_baseline': 'Words above baseline',
      'below_baseline': 'Words below baseline',
      'word_gaps': 'Word gaps',
      'large_gaps': 'Large word gaps',
    };
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 800),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Card(
              child: ListTile(
                leading: Icon(Icons.info_outline),
                title: LText('For research use only'),
                subtitle: LText(
                  'This is a model score, not a clinical probability or diagnosis. A low score cannot rule out dysgraphia.',
                ),
              ),
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      'Analysis results',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    LText(
                      '${percent.toStringAsFixed(1)}% ${UiLanguage.of(context).text('Model score')}',
                      style: theme.textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: score,
                      color: const Color(0xFF148F9B),
                    ),
                    const SizedBox(height: 8),
                    LText(
                      score >= cutoff
                          ? 'Above the model classification cutoff'
                          : 'Below the model classification cutoff',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            LText('Visual analysis', style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: LText('Annotated sample')),
                ButtonSegment(value: true, label: LText('Heatmap')),
              ],
              selected: {_showHeatmap},
              onSelectionChanged: (value) =>
                  setState(() => _showHeatmap = value.single),
            ),
            const SizedBox(height: 12),
            Image.memory(
              base64Decode(
                result[_showHeatmap ? 'heatmap_image' : 'annotated_image']
                    as String,
              ),
              fit: BoxFit.contain,
            ),
            if (_showHeatmap) ...[
              const SizedBox(height: 8),
              const LText(
                'Warmer colors show writing regions that raised the model score in a masking test.',
              ),
              const SizedBox(height: 8),
              Container(
                height: 12,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.blue,
                      Colors.cyan,
                      Colors.yellow,
                      Colors.red,
                    ],
                  ),
                ),
              ),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  LText('Lower contribution'),
                  LText('Higher contribution'),
                ],
              ),
            ],
            const SizedBox(height: 16),
            LText('Handwriting metrics', style: theme.textTheme.titleLarge),
            for (final metric in labels.entries)
              Card(
                child: ListTile(
                  title: LText(metric.value),
                  trailing: LText('${metrics[metric.key]}'),
                ),
              ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const LText('New analysis'),
            ),
          ],
        ),
      ),
    );
  }
}
