import 'dart:io';

import 'package:dr_jabel/core/storage/storage_keys.dart';
import 'package:dr_jabel/core/widgets/shimmer.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../fakes/fake_account.dart';
import '../fakes/mock_home_remote_data_source.dart';
import '../helpers/test_app.dart';

Widget _host(Widget child, {TextDirection dir = TextDirection.ltr}) =>
    MaterialApp(
      home: Directionality(
        textDirection: dir,
        child: Scaffold(body: child),
      ),
    );

const _skeletons = <String, Widget>{
  'SkeletonHome': SkeletonHome(),
  'SkeletonProductGrid': SkeletonProductGrid(scrollable: true),
  'SkeletonList': SkeletonList(),
  'SkeletonList cards': SkeletonList(thumbnail: 0, card: true),
  'SkeletonDetails': SkeletonDetails(),
  'ShimmerLines': Shimmer(child: ShimmerLines(lines: 12)),
  'ShimmerLine': ShimmerLine(),
};

void main() {
  tearDown(() => Shimmer.animate = false);

  group('Shimmer', () {
    testWidgets('sweeps while animating and rests with it switched off', (
      tester,
    ) async {
      Shimmer.animate = true;
      await tester.pumpWidget(_host(const SkeletonList()));
      expect(tester.hasRunningAnimations, isTrue);
      await tester.pump(const Duration(milliseconds: 700));
      expect(find.byType(ShaderMask), findsWidgets);

      Shimmer.animate = false;
      await tester.pumpWidget(_host(const SizedBox()));
      await tester.pumpWidget(_host(const SkeletonList()));
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('stands still when the phone asks to reduce motion', (
      tester,
    ) async {
      Shimmer.animate = true;
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _host(const SkeletonList()),
        ),
      );
      await tester.pump();
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('leaves nothing running once it is removed', (tester) async {
      Shimmer.animate = true;
      await tester.pumpWidget(_host(const SkeletonList()));
      await tester.pumpWidget(_host(const SizedBox()));
      expect(tester.hasRunningAnimations, isFalse);
    });

    testWidgets('is hidden from screen readers', (tester) async {
      await tester.pumpWidget(_host(const SkeletonList()));
      expect(
        find.descendant(
          of: find.byType(Shimmer),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
    });
  });

  group('skeleton layouts', () {
    for (final dir in TextDirection.values) {
      for (final size in const [
        Size(250, 500),
        Size(320, 568),
        Size(430, 932),
      ]) {
        for (final entry in _skeletons.entries) {
          testWidgets(
            '${entry.key} fits ${size.width.toInt()}x${size.height.toInt()} '
            '${dir.name} without errors',
            (tester) async {
              tester.view.physicalSize = size;
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.reset);
              await tester.pumpWidget(_host(entry.value, dir: dir));
              await tester.pump();
              expect(tester.takeException(), isNull);
              expect(find.byType(CircularProgressIndicator), findsNothing);
            },
          );
        }
      }
    }
  });

  group('in the app', () {
    const prefs = <String, Object>{
      StorageKeys.onboardingSeen: true,
      ...signedInPrefs,
    };

    testWidgets('Home shows a shimmer skeleton while it loads, then the data', (
      tester,
    ) async {
      await pumpApp(
        tester,
        prefs,
        homeRemote: const MockHomeRemoteDataSource(
          latency: Duration(seconds: 30),
        ),
      );

      expect(find.byType(SkeletonHome), findsOneWidget);
      expect(find.byType(CircularProgressIndicator), findsNothing);

      await tester.pump(const Duration(seconds: 31));
      await tester.pumpAndSettle();
      expect(find.byType(SkeletonHome), findsNothing);
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });
  });

  group('no spinner left for loading data', () {
    test('only buttons still use a spinner', () {
      const allowed = {
        'lib/core/widgets/app_sub_page.dart', // a form's save button
        'lib/core/widgets/loading_overlay.dart', // blocking action overlay
        'lib/features/checkout/presentation/widgets/promo_code_section.dart',
        'lib/features/profile/presentation/pages/personal_info_page.dart',
        'lib/features/address/presentation/widgets/sheet_frame.dart',
      };
      final offenders = <String>[
        for (final f in Directory('lib').listSync(recursive: true))
          if (f is File &&
              f.path.endsWith('.dart') &&
              f.readAsStringSync().contains('CircularProgressIndicator') &&
              !allowed.contains(f.path))
            f.path,
      ];
      expect(offenders, isEmpty);
    });
  });
}
