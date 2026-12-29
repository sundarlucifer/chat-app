import 'dart:convert';

import 'package:chat_app/core/logging/app_logger.dart';
import 'package:chat_app/core/theme/app_theme.dart';
import 'package:chat_app/push/data/notification_repository.dart';
import 'package:chat_app/push/data/notification_tap.dart';
import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lock_screen_version/lock_screen_version.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockPlugin extends Mock
    implements AndroidFlutterLocalNotificationsPlugin;

class _MockLockScreen extends Mock implements LockScreenVersion;

typedef _Shown = ({
  int id,
  String? title,
  String? body,
  AndroidNotificationDetails details,
  Map<String, dynamic> payload,
});

void main() {
  late _MockPlugin plugin;
  late _MockLockScreen lockScreen;
  late List<String> logged;
  late List<Duration> waits;
  late String? signedIn;

  setUpAll(() {
    registerFallbackValue(const AndroidNotificationChannel('id', 'name'));
    registerFallbackValue(const AndroidInitializationSettings('icon'));
  });

  setUp(() {
    plugin = _MockPlugin();
    lockScreen = _MockLockScreen();
    logged = [];
    waits = [];
    signedIn = 'me';
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((_) async {});
    when(() => plugin.createNotificationChannel(any()))
        .thenAnswer((_) async {});
  });

  void whenApplied(Future<bool> Function() answer) => when(
    () => lockScreen.apply(
      id: any(named: 'id'),
      tag: any(named: 'tag'),
      title: any(named: 'title'),
      text: any(named: 'text'),
      publicTitle: any(named: 'publicTitle'),
    ),
  ).thenAnswer((_) => answer());

  NotificationRepository repository({bool supported = true, int sdk = 34}) {
    return NotificationRepository(
      plugin,
      lockScreen,
      signedInUserId: () async => signedIn,
      sdkVersion: () async => sdk,
      wait: (duration) async => waits.add(duration),
      logger: AppLogger(sink: (message, _) => logged.add(message)),
      supported: supported,
    );
  }

  List<_Shown> shown() {
    final calls = verify(
      () => plugin.show(
        id: captureAny(named: 'id'),
        title: captureAny(named: 'title'),
        body: captureAny(named: 'body'),
        notificationDetails: captureAny(named: 'notificationDetails'),
        payload: captureAny(named: 'payload'),
      ),
    ).captured;
    return [
      for (var i = 0; i < calls.length; i += 5)
        (
          id: calls[i] as int,
          title: calls[i + 1] as String?,
          body: calls[i + 2] as String?,
          details: calls[i + 3] as AndroidNotificationDetails,
          payload: jsonDecode(calls[i + 4] as String) as Map<String, dynamic>,
        ),
    ];
  }

  void verifyNothingShown() {
    verifyZeroInteractions(plugin);
    verifyZeroInteractions(lockScreen);
  }

  Map<String, dynamic> message({
    String conversation = 'chat-1',
    String text = 'See you there',
    String name = 'Dana Kim',
  }) => {
    'type': 'message',
    'recipient_id': 'me',
    'sender_id': 'dana',
    'sender_name': name,
    'conversation_id': conversation,
    'text': text,
  };

  Map<String, dynamic> friend(String type, {String name = 'Dana Kim'}) => {
    'type': type,
    'recipient_id': 'me',
    'sender_id': 'dana',
    'sender_name': name,
  };

  test('creates the Messages and Friend requests channels', () async {
    await repository().createChannels();

    final channels = verify(
      () => plugin.createNotificationChannel(captureAny()),
    ).captured.cast<AndroidNotificationChannel>();
    expect(
      [for (final c in channels) (c.id, c.name, c.importance)],
      [
        ('messages', 'Messages', Importance.high),
        ('friend_requests', 'Friend requests', Importance.defaultImportance),
      ],
    );
  });

  test('a channel that cannot be created is logged, not thrown', () async {
    when(() => plugin.createNotificationChannel(any()))
        .thenThrow(PlatformException(code: 'no'));

    await repository().createChannels();

    expect(logged, ['pushNotificationFailed: PlatformException']);
  });

  test('a message shows its sender and text in Messages', () async {
    whenApplied(() async => true);

    await repository().show(message());

    final notification = shown().single;
    expect(notification.title, 'Dana Kim');
    expect(notification.body, 'See you there');
    expect(notification.details.channelId, 'messages');
    expect(notification.details.channelName, 'Messages');
    expect(notification.details.tag, 'chat-1');
    expect(notification.details.icon, 'ic_notification');
    expect(notification.details.color, AppTheme.notification);
    expect(notification.details.visibility, NotificationVisibility.private);
    expect(notification.payload, {
      'type': 'message',
      'recipient_id': 'me',
      'sender_id': 'dana',
      'sender_name': 'Dana Kim',
      'conversation_id': 'chat-1',
    });
    verify(
      () => lockScreen.apply(
        id: notification.id,
        tag: 'chat-1',
        title: 'Dana Kim',
        text: 'See you there',
        publicTitle: 'New message',
      ),
    ).called(1);
  });

  for (final (type, title) in [
    ('friend_request', 'Dana Kim sent you a friend request'),
    ('friend_accepted', 'Dana Kim accepted your friend request'),
  ]) {
    test('$type shows in Friend requests', () async {
      whenApplied(() async => true);

      await repository().show(friend(type));

      final notification = shown().single;
      expect(notification.title, title);
      expect(notification.body, isNull);
      expect(notification.details.channelId, 'friend_requests');
      expect(notification.details.channelName, 'Friend requests');
      expect(notification.details.visibility, NotificationVisibility.private);
      expect(notification.payload['type'], type);
      verify(
        () => lockScreen.apply(
          id: notification.id,
          tag: notification.details.tag!,
          title: title,
          text: null,
          publicTitle: 'Friend request',
        ),
      ).called(1);
    });
  }

  test('messages of one chat replace each other, other chats not', () async {
    whenApplied(() async => true);
    final notifications = repository();

    await notifications.show(message(text: 'one'));
    await notifications.show(message(text: 'two'));
    await notifications.show(message(conversation: 'chat-2'));

    final [first, second, other] = shown();
    expect((second.id, second.details.tag), (first.id, first.details.tag));
    expect(other.id, isNot(first.id));
    expect(other.details.tag, isNot(first.details.tag));
  });

  test('friend notifications never replace each other', () async {
    whenApplied(() async => true);
    final notifications = repository();

    for (final second in [1, 2]) {
      await withClock(
        Clock.fixed(DateTime.utc(2026, 1, 1, 0, 0, second)),
        () => notifications.show(friend('friend_request')),
      );
    }

    final [first, second] = shown();
    expect(second.id, isNot(first.id));
    expect(second.details.tag, isNot(first.details.tag));
  });

  test('a chat keeps its notification ID between runs', () {
    // Fixed values: cancelling and tap routing rely on them.
    expect(NotificationRepository.idFor(''), 0x011c9dc5);
    expect(NotificationRepository.idFor('a'), 0x640c292c);
  });

  test('a sender without a name shows as Someone', () async {
    whenApplied(() async => true);
    final notifications = repository();

    await notifications.show(message(name: ''));
    await notifications.show(friend('friend_request', name: ''));

    final [first, second] = shown();
    expect(first.title, 'Someone');
    expect(second.title, 'Someone sent you a friend request');
  });

  for (final (name, user) in [
    ('another account is signed in', 'you'),
    ('nobody is signed in', null),
  ]) {
    test('shows nothing when $name', () async {
      signedIn = user;

      await repository().show(message());
      await repository().show(friend('friend_request'));

      verifyNothingShown();
    });
  }

  for (final (name, data) in [
    ('an unknown type', friend('poke')),
    ('no type', friend('message')..remove('type')),
    ('no recipient', friend('friend_request')..remove('recipient_id')),
    ('no sender', friend('friend_request')..remove('sender_id')),
    ('a message without a chat', message()..remove('conversation_id')),
    ('a message without text', message()..remove('text')),
  ]) {
    test('shows nothing for $name', () async {
      await repository().show(data);

      verifyNothingShown();
    });
  }

  test('waits for the posted notification before changing it', () async {
    var attempts = 0;
    whenApplied(() async => ++attempts == 3);

    await repository().show(message());

    expect(attempts, 3);
    expect(waits, hasLength(2));
  });

  test('gives up on the lock-screen version after a while', () async {
    var attempts = 0;
    whenApplied(() async {
      attempts++;
      return false;
    });

    await repository().show(message());

    expect(attempts, 10);
    expect(shown(), hasLength(1));
  });

  test('a failed lock-screen version is logged, not thrown', () async {
    whenApplied(() async => throw MissingPluginException());

    await repository().show(message());

    expect(logged, ['pushNotificationFailed: MissingPluginException']);
    expect(shown(), hasLength(1));
  });

  test('a notification that cannot be shown is logged, not thrown', () async {
    when(
      () => plugin.show(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        notificationDetails: any(named: 'notificationDetails'),
        payload: any(named: 'payload'),
      ),
    ).thenThrow(PlatformException(code: 'no'));

    await repository().show(message());

    expect(logged, ['pushNotificationFailed: PlatformException']);
    verifyZeroInteractions(lockScreen);
  });

  group('taps', () {
    final payload = jsonEncode({
      'type': 'friend_request',
      'recipient_id': 'me',
      'sender_id': 'sam',
      'sender_name': 'Sam Rio',
    });
    NotificationResponse response(String? payload) => NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
      payload: payload,
    );

    late DidReceiveNotificationResponseCallback onResponse;

    setUp(() {
      when(
        () => plugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse: any(
            named: 'onDidReceiveNotificationResponse',
          ),
        ),
      ).thenAnswer((invocation) async {
        onResponse =
            invocation.namedArguments[#onDidReceiveNotificationResponse]
                as DidReceiveNotificationResponseCallback;
        return true;
      });
      when(plugin.getNotificationAppLaunchDetails)
          .thenAnswer((_) async => null);
    });

    Future<List<NotificationTap>> listen(
      NotificationRepository repository,
    ) async {
      final taps = <NotificationTap>[];
      final subscription = repository.watchTaps().listen(taps.add);
      addTearDown(subscription.cancel);
      await pumpEventQueue();
      return taps;
    }

    test('come through while the app runs, unreadable ones not', () async {
      final taps = await listen(repository());

      onResponse(response(payload));
      onResponse(response('not json'));
      onResponse(response(null));
      await pumpEventQueue();

      expect(taps, const [FriendTap(recipientId: 'me')]);
    });

    test('start with the one that launched the app', () async {
      when(plugin.getNotificationAppLaunchDetails).thenAnswer(
        (_) async => NotificationAppLaunchDetails(
          true,
          notificationResponse: response(payload),
        ),
      );

      expect(await listen(repository()), const [FriendTap(recipientId: 'me')]);
    });

    test('leave out a launch that no notification caused', () async {
      when(plugin.getNotificationAppLaunchDetails).thenAnswer(
        (_) async => NotificationAppLaunchDetails(
          false,
          notificationResponse: response(payload),
        ),
      );

      expect(await listen(repository()), isEmpty);
    });

    test('log a plugin that fails', () async {
      when(plugin.getNotificationAppLaunchDetails)
          .thenThrow(PlatformException(code: 'no'));

      expect(await listen(repository()), isEmpty);
      expect(logged, hasLength(1));
    });

    test('are none in a browser', () async {
      expect(await listen(repository(supported: false)), isEmpty);
      await repository(supported: false).cancelChat('c');

      verifyZeroInteractions(plugin);
    });
  });

  test('cancels the notification of a chat', () async {
    when(
      () => plugin.cancel(
        id: any(named: 'id'),
        tag: any(named: 'tag'),
      ),
    ).thenAnswer((_) async {});

    await repository().cancelChat('c');

    verify(() => plugin.cancel(id: NotificationRepository.idFor('c'), tag: 'c'))
        .called(1);
  });

  group('the permission', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    void enabled({required bool value}) =>
        when(plugin.areNotificationsEnabled).thenAnswer((_) async => value);

    test('is explained on Android 13 while notifications are off', () async {
      enabled(value: false);

      expect(await repository(sdk: 33).shouldExplain(), isTrue);
    });

    test('is not explained before Android 13', () async {
      enabled(value: false);

      expect(await repository(sdk: 32).shouldExplain(), isFalse);
    });

    test('is not explained again once marked', () async {
      enabled(value: false);
      await repository().markExplained();

      // A new instance, as after a restart.
      expect(await repository().shouldExplain(), isFalse);
    });

    test('is never explained once it has been seen allowed', () async {
      enabled(value: true);
      expect(await repository().shouldExplain(), isFalse);

      enabled(value: false);
      expect(await repository().shouldExplain(), isFalse);
    });

    test('is asked for with the system prompt', () async {
      when(plugin.requestNotificationsPermission)
          .thenAnswer((_) async => false);

      await repository().requestPermission();

      verify(plugin.requestNotificationsPermission).called(1);
    });

    test('is off when notifications are disabled, on any version', () async {
      enabled(value: false);
      expect(await repository(sdk: 29).areOff(), isTrue);

      enabled(value: true);
      expect(await repository(sdk: 29).areOff(), isFalse);
    });

    test('opens the system notification settings', () async {
      when(plugin.openAppNotificationSettings).thenAnswer((_) async => true);

      await repository().openSettings();

      verify(plugin.openAppNotificationSettings).called(1);
    });

    test('logs a failure, and then leaves the user alone', () async {
      when(plugin.areNotificationsEnabled)
          .thenThrow(PlatformException(code: 'no'));

      expect(await repository().shouldExplain(), isFalse);
      expect(await repository().areOff(), isFalse);
      expect(logged, hasLength(2));
    });

    test('is left alone in a browser', () async {
      final web = repository(supported: false);

      expect(await web.shouldExplain(), isFalse);
      expect(await web.areOff(), isFalse);
      await web.requestPermission();
      await web.openSettings();

      verifyZeroInteractions(plugin);
    });
  });
}
