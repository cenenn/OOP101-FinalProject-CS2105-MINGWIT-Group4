import 'package:coastwatch/home.dart';
import 'package:coastwatch/map.dart';
import 'package:coastwatch/store.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'home filters coastal news and distinguishes missing local readings',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(393, 852);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      SharedPreferences.setMockInitialValues({});
      final store = CoastStore(await SharedPreferences.getInstance())
        ..en = true
        ..advisories = [
          {
            'id': '1',
            'title': 'Coastal advisory',
            'area': 'Mabini',
            'sourceDate': '2026-01-01',
            'body': 'Monitoring is underway.',
            'source': 'https://www.bfar.da.gov.ph/',
          },
        ]
        ..articles = [
          {
            'title': 'Archived story',
            'publisher': 'Source A',
            'publishedAt': DateTime.now()
                .subtract(const Duration(days: 8))
                .toIso8601String(),
          },
          {
            'title': 'Coastal survey',
            'publisher': 'Source A',
            'place': 'Mabini, Batangas',
            'publishedAt': DateTime.now().toUtc().toIso8601String(),
          },
          {'title': 'Harbor update', 'publisher': 'Source B'},
        ];
      addTearDown(store.dispose);
      await tester.pumpWidget(MaterialApp(home: Home(store)));
      expect(find.text('Mabini, Batangas'), findsOneWidget);
      expect(find.textContaining('Source A ·'), findsOneWidget);
      expect(
        tester
            .widget<PageView>(find.byType(PageView))
            .childrenDelegate
            .estimatedChildCount,
        1,
      );
      expect(find.text('Monitoring is underway.'), findsOneWidget);
      await tester.tap(find.text('Coastal advisory'));
      await tester.pumpAndSettle();
      expect(find.text('Open official source'), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CoastMap), findsOneWidget);
      expect(find.text('Official News'), findsOneWidget);
      expect(find.text('Coastal Map'), findsOneWidget);
      await tester.tapAt(
        tester.getTopLeft(find.bySemanticsLabel('Open Batangas map')) +
            const Offset(30, 30),
      );
      await tester.pumpAndSettle();
      expect(find.text('Coastal map'), findsOneWidget);
      expect(find.byType(CoastMap), findsOneWidget);
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'harbor');
      await tester.pump();
      expect(find.text('No matching coastal place.'), findsOneWidget);
      expect(find.text('Coastal survey'), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'mab');
      await tester.pump();
      await tester.tap(find.text('Mabini'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<CoastMap>(find.byType(CoastMap)).focus,
        towns['Mabini'],
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Filter by source'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Source A'));
      await tester.pumpAndSettle();
      expect(find.text('Coastal survey'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '');
      await tester.pump();
      expect(find.text('Coastal survey'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining('Current water conditions are unknown.'),
        220,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      expect(
        find.textContaining('Current water conditions are unknown.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
