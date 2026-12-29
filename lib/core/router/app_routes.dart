/// The app's paths. Screens navigate with these; `app_router.dart` maps them.
abstract final class AppRoutes {
  static const splash = '/';
  static const forgotPassword = '/login/forgot-password';
  static const resetPassword = '/login/reset-password';
  static const settings = '/settings';
  static const notificationPermission = '/notifications';
  static const signUp = '/signup';
  static const verifyEmail = '/signup/verify';
  static const accountDetails = '/signup/details';
  static const login = '/login';
  static const home = '/home';
  static const addFriend = '/friends/add';

  /// [home] with the Friends tab open.
  static const homeFriends = '$home?$tabParameter=$friendsTab';
  static const chat = '/chat/:$peerParameter';

  /// The path parameter naming the friend a chat is with.
  static const peerParameter = 'peerId';

  /// The query parameter naming the address a code was sent to.
  static const emailParameter = 'email';

  /// The query parameter naming the open tab of [home], absent for Chats.
  static const tabParameter = 'tab';
  static const friendsTab = 'friends';

  /// The query parameter naming the friend of a chat opened from a
  /// notification, which may come before the cache has them.
  static const nameParameter = 'name';

  /// The routes on the way to [home], with a session or without.
  static const beforeHome = <String>{
    splash,
    signUp,
    verifyEmail,
    accountDetails,
    login,
    forgotPassword,
    resetPassword,
  };

  static String chatFor(String peerId, {String? name}) {
    final path = chat.replaceFirst(
      ':$peerParameter',
      Uri.encodeComponent(peerId),
    );
    if (name == null) return path;
    final query = Uri(queryParameters: {nameParameter: name}).query;
    return '$path?$query';
  }

  static String verifyEmailFor(String email) => Uri(
    path: verifyEmail,
    queryParameters: {emailParameter: email},
  ).toString();

  static String resetPasswordFor(String email) => Uri(
    path: resetPassword,
    queryParameters: {emailParameter: email},
  ).toString();
}
