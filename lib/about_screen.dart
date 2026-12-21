// About page: research scope, age groups, languages, team, and academic supervision.
import 'ui_language.dart';
import 'package:flutter/material.dart';
import 'research_widgets.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: researchBackground,
    appBar: ResearchHeader(
      about: true,
      onHome: () => Navigator.of(context).pop(),
      onAbout: () => {},
    ),
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
            children: [
              const LText(
                'ABOUT DYSCREEN',
                style: TextStyle(
                  fontSize: 11,
                  letterSpacing: 2,
                  color: researchBlue,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              const LText(
                'Every line has a story.\nWe look a little closer.',
                style: TextStyle(
                  fontSize: 42,
                  height: 1.15,
                  fontWeight: FontWeight.w500,
                  color: researchInk,
                ),
              ),
              const SizedBox(height: 22),
              _paragraph(
                'DyScreen lets you explore handwriting patterns through image analysis and deep learning. Upload a sample to view visual measurements, a heatmap, and a research model score. Hebrew analysis is available; Arabic support is in development.',
              ),
              _heading('01 / Understanding dysgraphia'),
              _cards([
                [
                  'What are learning disabilities?',
                  'Learning disabilities involve persistent difficulties with specific learning skills, such as reading, writing, or mathematics. Each person has a different combination of strengths and support needs.',
                ],
                [
                  'What is dysgraphia?',
                  'Dysgraphia describes difficulties with handwriting and written expression. Forming letters, arranging writing on a page, or putting thoughts into words can require considerable effort. It is more than a question of neat handwriting.',
                ],
              ]),
              _heading('What can writing difficulties look like?'),
              _cards([
                [
                  'Letter formation',
                  'Letters may be difficult to form or vary in size and shape.',
                ],
                [
                  'Spacing & alignment',
                  'Word spacing and alignment to the baseline are visual patterns we study. The baseline is the reference line along which writing sits.',
                ],
                [
                  'Writing effort',
                  'Writing can be slow or tiring. A still image cannot measure speed, discomfort, or effort.',
                ],
                [
                  'Written expression',
                  'Organizing and recording thoughts may be difficult. This extends beyond what our image model examines.',
                ],
              ]),
              _paragraph(
                'Educational background: NICHD, learning disabilities. Handwriting varies with age, language, and experience. These characteristics alone do not establish dysgraphia.',
              ),
              _heading('02 / Machine learning'),
              _heading('From a sample to a research insight.'),
              _paragraph(
                'Machine learning finds statistical patterns in labeled examples. Our research asks whether visual patterns can help distinguish handwriting associated with dysgraphia across ages and languages.',
              ),
              _cards([
                [
                  '01 / Collect',
                  'Gather labeled handwriting with consent, considering age and language.',
                ],
                [
                  '02 / Learn',
                  'Train models on examples. Our evaluation plan separates writers across training, validation, and test sets.',
                ],
                [
                  '03 / Evaluate',
                  'Test on unseen writers, measuring missed positive samples and false alarms.',
                ],
                [
                  '04 / Explore',
                  'Display a model score, handwriting measurements, and a heatmap for research interpretation.',
                ],
              ]),
              _cards([
                [
                  'A research score is not a diagnosis.',
                  'The current prototype analyzes Hebrew. Arabic data collection and model adaptation are planned. Scores require validation on representative samples; a low score cannot rule out dysgraphia. Red shows the strongest positive contribution to the model score in this image.',
                ],
              ]),
              _heading('03 / Our academic project'),
              _paragraph(
                'A final-year research project in the Department of Software Engineering at SCE - Sami Shamoon College of Engineering, Beer-Sheva campus.',
              ),
              _heading('What are we researching?'),
              _paragraph(
                'We study visual handwriting patterns associated with dysgraphia in Hebrew and Arabic, using image analysis and deep learning. We examine word spacing, alignment to the baseline, and variation in letter size.',
              ),
              _heading('Age groups'),
              _paragraph(
                'School pupils in grades 2-6 and 8-10, and college students. Samples are considered in the context of the writer\'s age and educational stage.',
              ),
              _heading('Languages'),
              _paragraph(
                'Hebrew and Arabic, both written from right to left. The current model analyzes Hebrew; Arabic data collection and model adaptation are planned.',
              ),
              _heading('How we collect handwriting'),
              _paragraph(
                'Participants copy two passages in one language: a shared passage and a passage adapted to their age group. Writing is collected on blank white paper without names or identifying details.',
              ),
              _paragraph(
                'This is a research project, not a clinical diagnosis. Participation does not provide a personal diagnosis or clinical assessment.',
              ),
              _heading('The student team'),
              LayoutBuilder(
                builder: (context, size) {
                  final width = size.maxWidth > 650
                      ? (size.maxWidth - 20) / 2
                      : size.maxWidth;
                  return Wrap(
                    spacing: 20,
                    children: [
                      SizedBox(width: width, child: _person('Rania Alafenish')),
                      SizedBox(width: width, child: _person('Doaa Alrabaia')),
                    ],
                  );
                },
              ),
              _heading('Academic supervision'),
              _paragraph('Dr. Irina Rabaev\nDr. Elena Even-Simkin'),
              const CollegeFooter(),
            ],
          ),
        ),
      ),
    ),
  );
  // Responsive cards mirror the website and stack on smaller phone screens.
  Widget _cards(List<List<String>> items) => LayoutBuilder(
    builder: (context, constraints) => Wrap(
      spacing: 20,
      children: items
          .map(
            (item) => SizedBox(
              width: constraints.maxWidth > 650 && items.length > 1
                  ? (constraints.maxWidth - 20) / 2
                  : constraints.maxWidth,
              child: ResearchCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LText(
                      item[0],
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w600,
                        color: researchInk,
                      ),
                    ),
                    const SizedBox(height: 12),
                    _paragraph(item[1]),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    ),
  );
  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.only(top: 27, bottom: 13),
    child: LText(
      text,
      style: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w600,
        color: researchInk,
      ),
    ),
  );
  Widget _paragraph(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: LText(
      text,
      style: const TextStyle(fontSize: 14, height: 1.8, color: researchMuted),
    ),
  );
  Widget _person(String name) => ResearchCard(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LText(
          name,
          style: const TextStyle(
            fontSize: 19,
            fontWeight: FontWeight.w600,
            color: researchInk,
          ),
        ),
        const SizedBox(height: 8),
        _paragraph('Software Engineering student\nSCE - Beer-Sheva'),
      ],
    ),
  );
}
