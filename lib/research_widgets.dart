// Shared colors, navigation, cards, and college footer matching the React website.
import 'ui_language.dart';
import 'package:flutter/material.dart';

const researchBlue = Color(0xFF405A9A);
const researchInk = Color(0xFFEDF1FF);
const researchMuted = Color(0xFFB5C2DF);
const researchBackground = Color(0xFF0A1021);
const researchPanel = Color(0xFF141E37);
const researchSoft = Color(0xFF202D50);
const researchLine = Color(0xFF344364);
const researchAccent = Color(0xFFA9BCFF);

class ResearchHeader extends StatelessWidget implements PreferredSizeWidget {
  const ResearchHeader({
    super.key,
    required this.onHome,
    required this.onAbout,
    this.about = false,
    this.overlay = false,
  });
  final VoidCallback onHome;
  final VoidCallback? onAbout;
  final bool about;
  final bool overlay;
  @override
  Size get preferredSize => const Size.fromHeight(76);
  @override
  Widget build(BuildContext context) => AppBar(
    automaticallyImplyLeading: false,
    toolbarHeight: 76,
    backgroundColor: overlay ? Colors.transparent : researchPanel,
    foregroundColor: researchInk,
    surfaceTintColor: Colors.transparent,
    titleSpacing: 24,
    title: TextButton(
      onPressed: onHome,
      child: const LText(
        'DyScreen',
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w600,
          color: researchInk,
        ),
      ),
    ),
    actions: [
      if (MediaQuery.sizeOf(context).width < 600)
        PopupMenuButton<String>(
          tooltip: UiLanguage.of(context).text('Main navigation'),
          onSelected: (value) {
            if (value == 'home') {
              onHome();
            } else {
              onAbout?.call();
            }
          },
          itemBuilder: (_) => const [
            PopupMenuItem(value: 'home', child: LText('Home')),
            PopupMenuItem(value: 'about', child: LText('About us')),
          ],
        ),
      if (MediaQuery.sizeOf(context).width >= 600)
        TextButton(
          onPressed: onHome,
          child: LText(
            'Home',
            style: TextStyle(color: about ? researchMuted : researchAccent),
          ),
        ),
      if (MediaQuery.sizeOf(context).width >= 600)
        TextButton(
          onPressed: onAbout,
          child: LText(
            'About us',
            style: TextStyle(color: about ? researchAccent : researchMuted),
          ),
        ),
      const InterfaceLanguagePicker(),
    ],
  );
}

class ResearchCard extends StatelessWidget {
  const ResearchCard({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(24),
    margin: const EdgeInsets.only(bottom: 20),
    decoration: BoxDecoration(
      color: researchPanel,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: researchLine),
    ),
    child: child,
  );
}

class CollegeFooter extends StatelessWidget {
  const CollegeFooter({super.key});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 35),
    child: Column(
      children: [
        Image.asset('react-web/public/assets/sce-logo.png', width: 112),
        const SizedBox(height: 15),
        const LText(
          'SCE - Shamoon College of Engineering\nDepartment of Software Engineering',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11, height: 1.9, color: researchMuted),
        ),
      ],
    ),
  );
}
