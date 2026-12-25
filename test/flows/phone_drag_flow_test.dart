import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flowboard/domain/rules/start_language.dart';
import 'package:flowboard/l10n/l10n.dart';
import 'package:flowboard/widgets/board/column_edges.dart';
import 'package:flowboard/widgets/board/draggable_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'flow_harness.dart';

/// Taking a card to another column on a phone, at the edge of the screen.
void main() {
  for (final language in AppLanguage.values) {
    final rtl = language == AppLanguage.arabic;
    final l10n = lookupAppLocalizations(Locale(language.code));

    group(language.ownName, () {
      late FakeFirebaseFirestore db;
      late TestGesture finger;

      /// [fromEnd] pixels from the edge where the next column is.
      Offset at(double fromEnd, [double y = 500]) => Offset(rtl ? fromEnd : phone.width - fromEnd, y);

      Future<void> open(WidgetTester tester) async {
        db = await launchBoard();
        await pumpApp(tester, size: phone, signedInAs: alice, firestore: db, language: language);
        await tester.tapText('Launch');
      }

      Future<void> moveTo(WidgetTester tester, Offset to) async {
        await finger.moveTo(to);
        await tester.pump(const Duration(milliseconds: 20));
      }

      Future<void> pickUp(WidgetTester tester, String card, {Offset? from}) async {
        final at = from ?? tester.getCenter(find.widgetWithText(DraggableCard, card));
        finger = await tester.startGesture(at);
        await tester.pump(const Duration(milliseconds: 400));
      }

      Future<void> hold(WidgetTester tester, int milliseconds) async {
        for (var t = 0; t < milliseconds; t += 50) {
          await tester.pump(const Duration(milliseconds: 50));
        }
      }

      Finder strip(String name) =>
          find.descendant(of: find.byType(ColumnEdges), matching: find.widgetWithText(RotatedBox, name));

      bool shows(WidgetTester tester, String card) =>
          tester.any(find.widgetWithText(DraggableCard, card).hitTestable(at: Alignment.topCenter));

      Future<Map<String, dynamic>> stored(String id) async => (await db.doc('boards/launch/tasks/$id').get()).data()!;

      testWidgets('holding a card at the edge turns the page once, with the card still in hand', (tester) async {
        await open(tester);
        expect(strip(l10n.columnInProgress), findsNothing);
        await pickUp(tester, 'Write copy');
        await moveTo(tester, at(150));
        expect(strip(l10n.columnInProgress), findsWidgets);
        expect(strip(l10n.columnDone), findsNothing);

        await moveTo(tester, at(10));
        await hold(tester, 500);
        expect(shows(tester, 'Ship it'), isFalse, reason: 'not yet');
        await hold(tester, 600);
        expect(shows(tester, 'Ship it'), isTrue);
        expect(strip(l10n.columnTodo), findsWidgets, reason: 'the middle column has both sides');
        expect(strip(l10n.columnDone), findsWidgets);

        // The finger is still there, and shakes a little.
        await moveTo(tester, at(12));
        await hold(tester, 1500);
        expect(shows(tester, 'Ship it'), isTrue, reason: 'no second jump');

        // Placed exactly: under the card that is there.
        final target = tester.getCenter(find.widgetWithText(DraggableCard, 'Ship it'));
        await moveTo(tester, target);
        await moveTo(tester, target + const Offset(0, 160));
        await finger.up();
        await tester.pumpAndSettle();
        final task = await stored('t1');
        expect(task['column'], 'inProgress');
        expect(task['order'], greaterThan((await stored('t2'))['order'] as num));
        expect(strip(l10n.columnDone), findsNothing);
      });

      testWidgets('away from the edge and back, it turns again', (tester) async {
        await open(tester);
        await pickUp(tester, 'Write copy');
        await moveTo(tester, at(150));
        await moveTo(tester, at(10));
        await hold(tester, 1100);
        await moveTo(tester, at(150));
        await moveTo(tester, at(10));
        await hold(tester, 1100);
        expect(shows(tester, 'Ship it'), isFalse);
        // Released without another move: it belongs to the column just reached.
        await finger.up();
        await tester.pumpAndSettle();
        expect((await stored('t1'))['column'], 'done');
      });

      testWidgets('back to the column it came from, and dropped there', (tester) async {
        await open(tester);
        await pickUp(tester, 'Write copy');
        await moveTo(tester, at(150));
        await moveTo(tester, at(10));
        await hold(tester, 1100);
        await moveTo(tester, at(150));
        await moveTo(tester, at(phone.width - 10));
        await hold(tester, 1100);
        await moveTo(tester, at(150));
        await finger.up();
        await tester.pumpAndSettle();
        expect((await stored('t1'))['column'], 'todo');
        expect(strip(l10n.columnInProgress), findsNothing, reason: 'the drag is over');
        expect(shows(tester, 'Write copy'), isTrue);
      });

      testWidgets('dropping on the strip puts the card at the top of that column', (tester) async {
        await open(tester);
        await pickUp(tester, 'Write copy');
        await moveTo(tester, at(150));
        await moveTo(tester, at(20));
        await finger.up();
        await tester.pumpAndSettle();
        final task = await stored('t1');
        expect(task['column'], 'inProgress');
        expect(task['order'], lessThan((await stored('t2'))['order'] as num));
        expect(shows(tester, 'Write copy'), isTrue, reason: 'the page follows');
      });

      testWidgets('a card picked up at the edge stays where it is', (tester) async {
        await open(tester);
        final y = tester.getCenter(find.widgetWithText(DraggableCard, 'Write copy')).dy;
        await pickUp(tester, 'Write copy', from: at(25, y));
        await hold(tester, 1000);
        await finger.up();
        await tester.pumpAndSettle();
        expect((await stored('t1'))['column'], 'todo');
        expect(shows(tester, 'Write copy'), isTrue);
      });
    });
  }
}
