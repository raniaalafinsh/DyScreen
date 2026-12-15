// Checks RTL language switching without resetting sample selection or tablet ink.
import 'dart:ui' as ui;
import 'package:flutter/services.dart';
// ignore: depend_on_referenced_packages
import 'package:video_player_platform_interface/video_player_platform_interface.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:dyscreen/main.dart';
import 'package:dyscreen/ui_language.dart';
// The preferences plugin exposes its test contract through this transitive package.
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:shared_preferences_platform_interface/types.dart';

final class UnavailableVideoPlayer extends VideoPlayerPlatform {
  @override
  Future<void> init() async {}

  @override
  Future<int?> createWithOptions(VideoCreationOptions options) async {
    throw PlatformException(code: 'video_unavailable');
  }
}

final class MemoryPreferences extends SharedPreferencesAsyncPlatform {
  final values = <String, Object>{};
  @override
  Future<String?> getString(
    String key,
    SharedPreferencesOptions options,
  ) async => values[key] as String?;
  @override
  Future<bool?> getBool(String key, SharedPreferencesOptions options) async =>
      values[key] as bool?;
  @override
  Future<void> setString(
    String key,
    String value,
    SharedPreferencesOptions options,
  ) async {
    values[key] = value;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => throw UnsupportedError(
    'Unexpected preference operation: ${invocation.memberName}',
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    VideoPlayerPlatform.instance = UnavailableVideoPlayer();
    SharedPreferencesAsyncPlatform.instance = MemoryPreferences();
    await UiLanguage.instance.load();
  });
  setUp(() async {
    await UiLanguage.instance.select('en');
  });

  testWidgets('Interface language is separate from handwriting language', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(LanguageScope(child: const DyScreenApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hebrew'));
    await tester.pumpAndSettle();
    await UiLanguage.instance.select('ar');
    await tester.pumpAndSettle();
    expect(find.text('مرحبًا بك في DyScreen'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('مرحبًا بك في DyScreen'))),
      TextDirection.rtl,
    );
    expect(
      tester
          .widget<SegmentedButton<String>>(find.byType(SegmentedButton<String>))
          .selected,
      {'he'},
    );
    await UiLanguage.instance.select('he');
    await tester.pumpAndSettle();
    expect(find.text('ברוכים הבאים ל־DyScreen'), findsOneWidget);
    await tester.tap(find.text('אודות'));
    await tester.pumpAndSettle();
    expect(find.text('מהן לקויות למידה?'), findsOneWidget);
    await UiLanguage.instance.select('en');
    await tester.pumpAndSettle();
    expect(find.text('What are learning disabilities?'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets('Tablet ink survives UI language changes', (tester) async {
    tester.view.physicalSize = const Size(1000, 1200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(LanguageScope(child: const DyScreenApp()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hebrew'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Write on iPad / tablet'));
    await tester.pumpAndSettle();
    final canvas = find.byWidgetPredicate(
      (w) =>
          w is CustomPaint && w.painter.runtimeType.toString() == '_InkPainter',
    );
    final point = tester.getCenter(canvas);
    final pen = await tester.startGesture(
      point,
      kind: ui.PointerDeviceKind.stylus,
    );
    await pen.moveBy(const Offset(40, 10));
    await pen.up();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.widgetWithText(FilledButton, 'Use sample'))
          .onPressed,
      isNotNull,
    );
    await UiLanguage.instance.select('ar');
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(
            find.widgetWithText(FilledButton, 'استخدام العيّنة'),
          )
          .onPressed,
      isNotNull,
    );
    expect(find.text('تحتاج إلى عيّنة خطّ؟'), findsOneWidget);
    expect(tester.takeException(), isNull);
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
