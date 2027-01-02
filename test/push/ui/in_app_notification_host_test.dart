import 'dart:async';

import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/push/bloc/in_app_notification_cubit.dart';
import 'package:chat_app/push/data/incoming_push.dart';
import 'package:chat_app/push/ui/in_app_notification_card.dart';
import 'package:chat_app/push/ui/in_app_notification_host.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/incoming_pushes.dart';

void main() {
  late StreamController<IncomingPush> pushes;
  late InAppNotificationCubit cubit;
  late List<IncomingPush> tapped;
  late List<String?> haptics;
  late FocusNode focus;
  var beneath = 0;

  setUp(() {
    pushes = StreamController();
    tapped = [];
    haptics = [];
    beneath = 0;
    focus = FocusNode();
  });

  Future<void> start(
    WidgetTester tester, {
    MediaQueryData Function(MediaQueryData)? media,
  }) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'HapticFeedback.vibrate') {
          haptics.add(call.arguments as String?);
        }
        return null;
      },
    );
    cubit = InAppNotificationCubit(pushes: pushes.stream, canShow: (_) => true);
    addTearDown(() async {
      unawaited(cubit.close());
      unawaited(pushes.close());
      focus.dispose();
    });
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        builder: (context, child) => MediaQuery(
          data: media?.call(MediaQuery.of(context)) ?? MediaQuery.of(context),
          child: InAppNotificationHost(
            notifications: cubit,
            onTap: tapped.add,
            child: child!,
          ),
        ),
        home: Scaffold(
          body: Column(
            children: [
              const SizedBox(height: 300),
              TextField(focusNode: focus, autofocus: true),
              TextButton(
                onPressed: () => beneath++,
                child: const Text('beneath'),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  Future<void> receive(WidgetTester tester, IncomingPush push) async {
    pushes.add(push);
    await tester.pump();
    await tester.pumpAndSettle();
  }

  final card = find.byType(InAppNotificationCard);
  final semanticsNode = find.byWidgetPredicate(
    (widget) => widget is Semantics && (widget.properties.liveRegion ?? false),
  );

  testWidgets('floats below the status bar, without taking focus', (
    tester,
  ) async {
    await start(tester);
    final field = tester.getTopLeft(find.byType(TextField));

    await receive(tester, messagePush(text: 'one\ntwo\r\nthree'));

    expect(find.text('Sam Rivera'), findsOneWidget);
    expect(find.text('one two three'), findsOneWidget);
    expect(find.text('SR'), findsOneWidget);
    expect(tester.getTopLeft(card), const Offset(12, 8));
    expect(tester.getTopLeft(find.byType(TextField)), field);
    expect(focus.hasFocus, isTrue);
    expect(haptics, ['HapticFeedbackType.lightImpact']);

    await tester.tap(find.text('beneath'));
    expect(beneath, 1);
    expect(card, findsOneWidget);
  });

  testWidgets('words a friend request and an accepted one', (tester) async {
    await start(tester);

    await receive(
      tester,
      IncomingPush.tryParse(pushData(type: 'friend_request'))!,
    );
    expect(find.text('Sent you a friend request'), findsOneWidget);

    await receive(
      tester,
      IncomingPush.tryParse(pushData(type: 'friend_accepted', senderName: ''))!,
    );
    expect(find.text('Accepted your friend request'), findsOneWidget);
    expect(find.text('Someone'), findsOneWidget);
    expect(haptics, hasLength(2));
  });

  testWidgets('a tap opens it and hides it', (tester) async {
    await start(tester);
    await receive(tester, messagePush());

    await tester.tap(card);
    await tester.pumpAndSettle();

    expect(tapped, [messagePush()]);
    expect(card, findsNothing);
    expect(focus.hasFocus, isTrue);
  });

  testWidgets('hides after 4 seconds', (tester) async {
    await start(tester);
    await receive(tester, messagePush());

    await tester.pump(const Duration(seconds: 4));
    await tester.pumpAndSettle();

    expect(card, findsNothing);
  });

  testWidgets('a swipe up dismisses it', (tester) async {
    await start(tester);
    await receive(tester, messagePush());

    await tester.drag(card, const Offset(0, -60));
    await tester.pumpAndSettle();

    expect(card, findsNothing);
    expect(tapped, isEmpty);
  });

  for (final (name, offset) in [
    ('a short drag', const Offset(0, -20)),
    ('a sideways drag', const Offset(120, -40)),
    ('a drag down', const Offset(0, 60)),
  ]) {
    testWidgets('springs back from $name', (tester) async {
      await start(tester);
      await receive(tester, messagePush());

      await tester.timedDrag(card, offset, const Duration(seconds: 1));
      await tester.pumpAndSettle();

      expect(tester.getTopLeft(card), const Offset(12, 8));
      expect(tapped, isEmpty);
    });
  }

  testWidgets('waits while touched, and shows a held one on release', (
    tester,
  ) async {
    await start(tester);
    await receive(tester, messagePush(text: 'first'));

    final gesture = await tester.startGesture(tester.getCenter(card));
    await tester.pump(const Duration(seconds: 10));
    await receive(tester, messagePush(text: 'second'));
    expect(find.text('first'), findsOneWidget);
    await gesture.moveBy(const Offset(60, 0));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
    expect(find.text('first'), findsNothing);
  });

  testWidgets('a swipe up shows the held one next', (tester) async {
    await start(tester);
    await receive(tester, messagePush(text: 'first'));

    final gesture = await tester.startGesture(tester.getCenter(card));
    await receive(tester, messagePush(text: 'second'));
    await gesture.moveBy(const Offset(0, -60));
    await gesture.up();
    await tester.pumpAndSettle();

    expect(find.text('second'), findsOneWidget);
    expect(find.text('first'), findsNothing);
    expect(tester.getTopLeft(card), const Offset(12, 8));
  });

  testWidgets('shows one that arrives while another slides out', (
    tester,
  ) async {
    await start(tester);
    await receive(tester, messagePush(text: 'first'));
    await tester.drag(card, const Offset(0, -60));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    await receive(tester, messagePush(text: 'second'));

    expect(find.text('second'), findsOneWidget);
    expect(tester.getTopLeft(card), const Offset(12, 8));
  });

  testWidgets('with a screen reader, shows later ones after a held one', (
    tester,
  ) async {
    await start(
      tester,
      media: (media) => media.copyWith(accessibleNavigation: true),
    );
    await receive(tester, messagePush(text: 'first'));
    final gesture = await tester.startGesture(tester.getCenter(card));
    await receive(tester, messagePush(text: 'second'));
    await gesture.moveBy(const Offset(0, -60));
    await gesture.up();
    await tester.pumpAndSettle();
    expect(find.text('second'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await receive(tester, messagePush(text: 'third'));

    expect(find.text('third'), findsOneWidget);
    expect(tester.getTopLeft(card), const Offset(12, 8));
  });

  testWidgets('a replacement cross-fades in place', (tester) async {
    await start(tester);
    await receive(tester, messagePush(text: 'first'));

    pushes.add(messagePush(text: 'second'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 75));

    expect(find.text('first'), findsOneWidget);
    expect(find.text('second'), findsOneWidget);
    expect(tester.getTopLeft(card), const Offset(12, 8));
    await tester.pumpAndSettle();
    expect(find.text('first'), findsNothing);
  });

  testWidgets('slides in from above the screen', (tester) async {
    await start(tester);

    pushes.add(messagePush());
    await tester.pump();

    expect(tester.getBottomLeft(card).dy, lessThanOrEqualTo(0));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(card).dy, 8);
  });

  testWidgets('does not move with animations off', (tester) async {
    await start(
      tester,
      media: (media) => media.copyWith(disableAnimations: true),
    );

    pushes.add(messagePush());
    await tester.pump();
    await tester.pump();

    expect(tester.getTopLeft(card).dy, 8);
    await tester.tap(card);
    await tester.pump();
    await tester.pump();
    expect(card, findsNothing);
  });

  testWidgets('hides with the app, but not while it is inactive', (
    tester,
  ) async {
    await start(tester);
    await receive(tester, messagePush());

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pumpAndSettle();
    expect(card, findsOneWidget);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(card, findsNothing);

    await receive(tester, messagePush());
    expect(card, findsOneWidget);
  });

  testWidgets('with a screen reader it stays, and can be used', (tester) async {
    final semantics = tester.ensureSemantics();
    await start(
      tester,
      media: (media) => media.copyWith(accessibleNavigation: true),
    );
    await receive(tester, messagePush());
    await tester.pump(const Duration(seconds: 30));

    final node = tester.getSemantics(semanticsNode);
    expect(
      node,
      isSemantics(
        label: 'Sam Rivera\nhi',
        isButton: true,
        isLiveRegion: true,
        hasTapAction: true,
        hasDismissAction: true,
      ),
    );
    node.owner!.performAction(node.id, SemanticsAction.tap);
    await tester.pumpAndSettle();
    expect(tapped, hasLength(1));
    expect(card, findsNothing);

    await receive(tester, messagePush());
    final next = tester.getSemantics(semanticsNode);
    next.owner!.performAction(next.id, SemanticsAction.dismiss);
    await tester.pumpAndSettle();
    expect(card, findsNothing);
    expect(tapped, hasLength(1));
    semantics.dispose();
  });

  testWidgets('cuts long text and names, at large system text', (tester) async {
    await start(
      tester,
      media: (media) => media.copyWith(textScaler: const TextScaler.linear(2)),
    );
    final name = 'Maximilian ' * 10;

    await receive(
      tester,
      IncomingPush.tryParse(
        pushData(senderName: name, text: 'a long message ' * 20),
      )!,
    );

    expect(tester.takeException(), isNull);
    final texts = tester.widgetList<Text>(
      find.descendant(of: card, matching: find.byType(Text)),
    );
    expect(texts.map((text) => text.maxLines), [null, 1, 2]);
    expect(tester.getSize(card).height, lessThan(200));
  });
}
