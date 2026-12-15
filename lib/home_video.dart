import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

import 'research_widgets.dart';
import 'ui_language.dart';

class HomeVideo extends StatefulWidget {
  const HomeVideo({super.key, required this.onGetStarted});

  final VoidCallback onGetStarted;

  @override
  State<HomeVideo> createState() => _HomeVideoState();
}

class _HomeVideoState extends State<HomeVideo> {
  final _controller = VideoPlayerController.asset(
    'react-web/public/assets/Dysgraphia Home Hero Animation.mp4',
  );
  bool _unavailable = false;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _controller.initialize();
      if (!mounted) return;
      await _controller.setLooping(true);
      if (!mounted) return;
      await _controller.setVolume(0);
      if (mounted &&
          !MediaQuery.disableAnimationsOf(context) &&
          ModalRoute.isCurrentOf(context) == true) {
        await _controller.play();
      }
    } on Exception {
      if (mounted) setState(() => _unavailable = true);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (ModalRoute.isCurrentOf(context) == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _controller.value.isPlaying) _controller.pause();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => ValueListenableBuilder<VideoPlayerValue>(
      valueListenable: _controller,
      builder: (context, value, _) => Stack(
        fit: StackFit.expand,
        children: [
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: Alignment(0, -.3),
                radius: .8,
                colors: [Color(0xFF26365E), researchBackground],
              ),
            ),
          ),
          if (value.isInitialized && !_unavailable && !value.hasError)
            ClipRect(
              child: FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: value.size.width,
                  height: value.size.height,
                  child: VideoPlayer(_controller),
                ),
              ),
            ),
          const DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0xE8070D1D),
                  Color(0x00070D1D),
                  Color(0x00070D1D),
                  Color(0xCC070D1D),
                ],
                stops: [0, .22, .58, 1],
              ),
            ),
          ),
          Positioned(
            left: 16,
            right: 16,
            bottom: (constraints.maxHeight * .16).clamp(
              MediaQuery.paddingOf(context).bottom + 62,
              double.infinity,
            ),
            child: Center(
              child: DecoratedBox(
                decoration: const ShapeDecoration(
                  shape: StadiumBorder(),
                  shadows: [
                    BoxShadow(color: Color(0x55A9BCFF), blurRadius: 26),
                  ],
                ),
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFBDCAFF),
                    foregroundColor: const Color(0xFF101A33),
                    minimumSize: const Size(176, 52),
                    shape: const StadiumBorder(),
                    textStyle: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onPressed: widget.onGetStarted,
                  child: const LText('Get Started'),
                ),
              ),
            ),
          ),
          if (value.isInitialized && !_unavailable && !value.hasError)
            PositionedDirectional(
              end: 20,
              bottom: MediaQuery.paddingOf(context).bottom + 20,
              child: IconButton.filled(
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xD9141E37),
                  foregroundColor: researchInk,
                  side: const BorderSide(color: Color(0x80A9BCFF)),
                ),
                tooltip: UiLanguage.of(
                  context,
                ).text(value.isPlaying ? 'Pause video' : 'Play video'),
                onPressed: value.isPlaying
                    ? _controller.pause
                    : _controller.play,
                icon: Icon(value.isPlaying ? Icons.pause : Icons.play_arrow),
              ),
            ),
        ],
      ),
    ),
  );
}
