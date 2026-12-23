// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:football_legends/features/home/lineup_manager_screen.dart';
import 'package:football_legends/features/home/lineup_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  Future<void> renderLineup(
    WidgetTester tester, {
    ProviderContainer? container,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final app = const MaterialApp(home: LineupManagerScreen());
    await tester.pumpWidget(
      container == null
          ? ProviderScope(child: app)
          : UncontrolledProviderScope(container: container, child: app),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('mobile panel and pitch stay fixed while selecting players', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await renderLineup(tester);

    final panelFinder = find.byKey(const ValueKey('selection-panel'));
    final pitchFinder = find.byKey(const ValueKey('lineup-pitch'));
    final panelSize = tester.getSize(panelFinder);
    final pitchSize = tester.getSize(pitchFinder);

    await tester.tap(find.byKey(const ValueKey('tab-teams')));
    await tester.pumpAndSettle();
    expect(tester.getSize(panelFinder), panelSize);
    expect(tester.getSize(pitchFinder), pitchSize);
    expect(find.byKey(const ValueKey('player-haaland')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('team-Liverpool')));
    await tester.pumpAndSettle();
    expect(tester.getSize(panelFinder), panelSize);
    expect(tester.getSize(pitchFinder), pitchSize);
    expect(find.byKey(const ValueKey('player-salah')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('player-salah')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('placed-salah')), findsOneWidget);
    expect(tester.getSize(panelFinder), panelSize);
    expect(tester.getSize(pitchFinder), pitchSize);
  });

  testWidgets('desktop selector panel has stable height across tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await renderLineup(tester);

    final panelFinder = find.byKey(const ValueKey('selection-panel'));
    final panelSize = tester.getSize(panelFinder);
    expect(panelSize.height, 252);
    await tester.tap(find.byKey(const ValueKey('tab-teams')));
    await tester.pumpAndSettle();
    expect(tester.getSize(panelFinder), panelSize);
  });

  testWidgets('mouse drag moves an occupied pitch player', (tester) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await renderLineup(tester);

    final container = ProviderContainer();
    addTearDown(container.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: LineupManagerScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('player-messi')));
    await tester.pumpAndSettle();
    expect(container.read(lineupProvider).slots[0].player?.id, 'messi');
    final player = find.byKey(const ValueKey('placed-messi'));
    final originalPosition = tester.getCenter(player);
    final originalNormalized = container.read(lineupProvider).slots[0].position;
    final gesture = await tester.startGesture(
      originalPosition,
      kind: PointerDeviceKind.mouse,
      buttons: kPrimaryButton,
    );
    await gesture.moveTo(originalPosition + const Offset(45, 35));
    await tester.pump();
    await gesture.moveBy(const Offset(15, 10));
    await tester.pump();
    await gesture.moveBy(const Offset(30, 25));
    await tester.pump();
    expect(
      container.read(lineupProvider).slots[0].position,
      isNot(originalNormalized),
    );
    await gesture.up();
    await tester.pumpAndSettle();

    expect(tester.getCenter(player), isNot(originalPosition));
  });

  Future<void> dragPointer(
    WidgetTester tester,
    Offset start,
    Offset end, {
    PointerDeviceKind kind = PointerDeviceKind.touch,
  }) async {
    final gesture = await tester.startGesture(
      start,
      kind: kind,
      buttons: kPrimaryButton,
    );
    await gesture.moveBy(const Offset(16, 11));
    await tester.pump();
    await gesture.moveTo(end);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();
  }

  testWidgets('touch drag moves independently and players can overlap', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await renderLineup(tester, container: container);

    await tester.tap(find.byKey(const ValueKey('player-messi')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('player-ronaldo')));
    await tester.pumpAndSettle();
    final originalMessiPosition = container
        .read(lineupProvider)
        .slots[0]
        .position;
    final pitchRect = tester.getRect(
      find.byKey(const ValueKey('lineup-pitch')),
    );
    final overlapPoint = pitchRect.center;

    await dragPointer(
      tester,
      tester.getCenter(find.byKey(const ValueKey('pitch-player-ronaldo'))),
      overlapPoint,
    );
    final afterRonaldoMove = container.read(lineupProvider);
    expect(afterRonaldoMove.slots[0].position, originalMessiPosition);
    expect(afterRonaldoMove.slots[1].position.dx, closeTo(0.5, 0.01));
    expect(afterRonaldoMove.slots[1].position.dy, closeTo(0.5, 0.01));

    await dragPointer(
      tester,
      tester.getCenter(find.byKey(const ValueKey('pitch-player-messi'))),
      overlapPoint,
    );
    final overlappingState = container.read(lineupProvider);
    expect(
      overlappingState.slots[0].position,
      overlappingState.slots[1].position,
    );
    expect(overlappingState.slots[0].player?.id, 'messi');
    expect(overlappingState.slots[1].player?.id, 'ronaldo');
  });

  testWidgets('dragging a player card drops it at the pointer coordinates', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await renderLineup(tester, container: container);

    final pitchRect = tester.getRect(
      find.byKey(const ValueKey('lineup-pitch')),
    );
    final dropPoint = Offset(
      pitchRect.left + pitchRect.width * 0.27,
      pitchRect.top + pitchRect.height * 0.42,
    );
    await dragPointer(
      tester,
      tester.getCenter(find.byKey(const ValueKey('player-mbappe'))),
      dropPoint,
    );

    final state = container.read(lineupProvider);
    final slot = state.slots.singleWhere((item) => item.player?.id == 'mbappe');
    expect(slot.position.dx, closeTo(0.27, 0.02));
    expect(slot.position.dy, closeTo(0.42, 0.02));
    expect(state.slots.where((item) => item.player?.id == 'mbappe').length, 1);
  });

  testWidgets(
    'dragging an existing player card moves the same player without duplicating',
    (tester) async {
      tester.view.physicalSize = const Size(1000, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      await renderLineup(tester, container: container);

      await tester.tap(find.byKey(const ValueKey('player-messi')));
      await tester.pumpAndSettle();
      final pitchRect = tester.getRect(
        find.byKey(const ValueKey('lineup-pitch')),
      );
      final target = Offset(
        pitchRect.left + pitchRect.width * 0.72,
        pitchRect.top + pitchRect.height * 0.31,
      );
      await dragPointer(
        tester,
        tester.getCenter(find.byKey(const ValueKey('player-messi'))),
        target,
      );

      final state = container.read(lineupProvider);
      expect(state.slots.where((item) => item.player?.id == 'messi').length, 1);
      expect(
        state.slots
            .singleWhere((item) => item.player?.id == 'messi')
            .position
            .dx,
        closeTo(0.72, 0.02),
      );
    },
  );

  testWidgets('dragged player positions survive rebuilding the app', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    SharedPreferences.setMockInitialValues({});
    final firstContainer = ProviderContainer();
    addTearDown(firstContainer.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: firstContainer,
        child: const MaterialApp(home: LineupManagerScreen()),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('player-salah')));
    await tester.pumpAndSettle();

    final pitchRect = tester.getRect(
      find.byKey(const ValueKey('lineup-pitch')),
    );
    final target = Offset(
      pitchRect.left + pitchRect.width * 0.24,
      pitchRect.top + pitchRect.height * 0.36,
    );
    await dragPointer(
      tester,
      tester.getCenter(find.byKey(const ValueKey('pitch-player-salah'))),
      target,
      kind: PointerDeviceKind.mouse,
    );
    final saved = firstContainer
        .read(lineupProvider)
        .slots
        .singleWhere((item) => item.player?.id == 'salah')
        .position;
    await firstContainer.read(lineupProvider.notifier).flushPersistence();
    expect(saved.dx, closeTo(0.24, 0.02));
    expect(saved.dy, closeTo(0.36, 0.02));
    expect(
      (await SharedPreferences.getInstance()).getString('lineup_positions_v1'),
      isNotNull,
    );

    await tester.pumpWidget(const SizedBox.shrink());
    final restartedContainer = ProviderContainer();
    addTearDown(restartedContainer.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: restartedContainer,
        child: const MaterialApp(home: LineupManagerScreen()),
      ),
    );
    await tester.pumpAndSettle();
    final restored = restartedContainer
        .read(lineupProvider)
        .slots
        .singleWhere((item) => item.player?.id == 'salah')
        .position;
    expect(restored.dx, saved.dx);
    expect(restored.dy, saved.dy);
  });

  testWidgets('pitch player actions replace and remove the selected player', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1000, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    await renderLineup(tester, container: container);

    await tester.tap(find.byKey(const ValueKey('player-messi')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('pitch-player-messi')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Replace'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cristiano Ronaldo'));
    await tester.pumpAndSettle();
    expect(
      container
          .read(lineupProvider)
          .slots
          .where((slot) => slot.player?.id == 'ronaldo')
          .length,
      1,
    );
    expect(
      container
          .read(lineupProvider)
          .slots
          .where((slot) => slot.player?.id == 'messi'),
      isEmpty,
    );

    await tester.tap(find.byKey(const ValueKey('pitch-player-ronaldo')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove'));
    await tester.pumpAndSettle();
    expect(
      container
          .read(lineupProvider)
          .slots
          .where((slot) => slot.player?.id == 'ronaldo'),
      isEmpty,
    );
  });
}
