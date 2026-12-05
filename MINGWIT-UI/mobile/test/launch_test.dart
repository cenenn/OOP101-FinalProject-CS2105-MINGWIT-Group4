import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coastwatch/main.dart';
import 'package:coastwatch/fish_school.dart';
import 'package:coastwatch/intro.dart';
import 'package:coastwatch/home.dart';
import 'package:coastwatch/store.dart';

class LaunchStore extends CoastStore {
  LaunchStore(super.prefs);
  Completer<void> check = Completer<void>();
  bool authenticated = false;
  @override
  bool get signed => authenticated;
  @override
  Future<void> init() => check.future;
  void signIn() {
    authenticated = true;
    role = 'COMMUNITY';
    notifyListeners();
  }

  @override
  Future<void> leave() async {
    authenticated = false;
    role = '';
    notifyListeners();
  }
}

void main() {
  late LaunchStore d;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    d = LaunchStore(await SharedPreferences.getInstance());
  });
  tearDown(() => d.dispose());

  Future<void> boot(WidgetTester tester) async {
    d.check = Completer<void>();
    await tester.pumpWidget(Mingwit(d));
    // Wait for MaterialApp's asynchronous locale delegates to mount the intro.
    for (
      var i = 0;
      i < 100 && find.byType(LaunchIntro).evaluate().isEmpty;
      i++
    ) {
      await tester.pump(const Duration(milliseconds: 10));
    }
    expect(find.byType(LaunchIntro), findsOneWidget);
    await tester.pump();
  }

  testWidgets('auth fields align at phone width without restarting the fish', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(360, 800);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: Welcome(d)));
    final fields = find.byType(TextField);
    final fish = tester.state(find.byType(FishSchool));
    Rect pillFor(Finder field) => tester.getRect(
      find.ancestor(of: field, matching: find.byType(Container)).first,
    );
    expect(pillFor(fields.at(0)).size, pillFor(fields.at(1)).size);
    for (final field in [fields.at(0), fields.at(1)]) {
      await tester.enterText(field, 'abc');
      await tester.pump();
      final editable = tester
          .state<EditableTextState>(
            find.descendant(of: field, matching: find.byType(EditableText)),
          )
          .renderEditable;
      final line = editable.getLocalRectForCaret(const TextPosition(offset: 0));
      final start = editable.localToGlobal(line.centerLeft);
      final pill = pillFor(field);
      expect(start.dx - pill.left, closeTo(16, 2));
      expect(start.dy, closeTo(pill.center.dy, 2));
    }
    final tabPosition = tester.getTopLeft(find.text('SIGN UP'));
    await tester.tap(find.text('SIGN UP'));
    await tester.pump();
    expect(tester.getTopLeft(find.text('SIGN UP')), tabPosition);
    expect(tester.getRect(fields.at(0)).top, tester.getRect(fields.at(1)).top);
    expect(tester.getRect(fields.at(4)).top, tester.getRect(fields.at(5)).top);
    final dropdown = find.byType(DropdownButton<String>);
    expect(tester.getCenter(dropdown).dy, tester.getCenter(fields.at(3)).dy);
    expect(tester.state(find.byType(FishSchool)), same(fish));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets(
    'signed out waits four seconds, then login does not replay intro',
    (tester) async {
      await boot(tester);
      d.check.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 3999));
      expect(find.byType(LaunchIntro), findsOneWidget);
      expect(find.byType(Welcome), findsNothing);
      await tester.pump(const Duration(milliseconds: 17));
      await tester.pump();
      expect(find.byType(Welcome), findsOneWidget);
      d.signIn();
      await tester.pump();
      expect(find.byType(Home), findsOneWidget);
      expect(find.byType(LaunchIntro), findsNothing);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'valid saved session never flashes login and resume skips intro',
    (tester) async {
      await boot(tester);
      d.signIn();
      d.check.complete();
      await tester.pump();
      expect(find.byType(Home), findsNothing);
      expect(find.byType(Welcome), findsNothing);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.byType(Home), findsOneWidget);
      expect(find.byType(Welcome), findsNothing);
      // Let the outgoing intro fade finish before testing a separate resume.
      final switcher = tester.widget<AnimatedSwitcher>(
        find
            .ancestor(
              of: find.byType(Home),
              matching: find.byType(AnimatedSwitcher),
            )
            .first,
      );
      await tester.pump(switcher.duration);
      await tester.pump();
      expect(find.byType(LaunchIntro), findsNothing);
      for (final state in [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]) {
        tester.binding.handleAppLifecycleStateChanged(state);
      }
      await tester.pump();
      expect(find.byType(LaunchIntro), findsNothing);
      expect(find.byType(Home), findsOneWidget);
      expect(
        await tester.state<NavigatorState>(find.byType(Navigator)).maybePop(),
        false,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'slow validation holds final logo without revealing either screen',
    (tester) async {
      await boot(tester);
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Checking your session…'), findsOneWidget);
      expect(find.byType(Home), findsNothing);
      expect(find.byType(Welcome), findsNothing);
      d.check.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(Welcome), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'logout drops protected detail routes and back cannot restore them',
    (tester) async {
      await boot(tester);
      d.signIn();
      d.check.complete();
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 16));
      final nav = tester.state<NavigatorState>(find.byType(Navigator));
      unawaited(
        nav.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Private detail')),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await d.leave();
      await tester.pump();
      expect(find.text('Private detail'), findsNothing);
      expect(find.byType(Welcome), findsOneWidget);
      expect(
        await tester.state<NavigatorState>(find.byType(Navigator)).maybePop(),
        false,
      );
      await tester.pumpWidget(const SizedBox());
    },
  );

  testWidgets(
    'offline startup retries without replaying animation or exposing a screen',
    (tester) async {
      await boot(tester);
      d.check.completeError(Exception('offline'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(Home), findsNothing);
      expect(find.byType(Welcome), findsNothing);
      d.check = Completer<void>();
      await tester.tap(find.text('Try again'));
      await tester.pump();
      final painter = tester
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((p) => p.painter)
          .whereType<WordmarkPainter>()
          .single;
      expect(painter.seconds, 4);
      d.signIn();
      d.check.complete();
      await tester.pump();
      await tester.pump();
      expect(find.byType(Home), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
}
