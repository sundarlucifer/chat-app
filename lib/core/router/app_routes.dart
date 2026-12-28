/// The app's paths. Screens navigate with these; `app_router.dart` maps them.
abstract final class AppRoutes {
  static const splash = '/';
  static const forgotPassword = '/login/forgot-password';
  static const resetPassword = '/login/reset-password';
  static const settings = '/settings';
  static const signUp = '/signup';
  static const verifyEmail = '/signup/verify';
  static const accountDetails = '/signup/details';
  static const login = '/login';
  static const home = '/home';
  static const addFriend = '/friends/add';
  static const chat = '/chat/:$peerParameter';

  /// The path parameter naming the friend a chat is with.
  static const peerParameter = 'peerId';

  /// The query parameter naming the address a code was sent to.
  static const emailParameter = 'email';

  static String chatFor(String peerId) =>
      chat.replaceFirst(':$peerParameter', Uri.encodeComponent(peerId));

  static String verifyEmailFor(String email) => Uri(
    path: verifyEmail,
    queryParameters: {emailParameter: email},
  ).toString();

  static String resetPasswordFor(String email) => Uri(
    path: resetPassword,
    queryParameters: {emailParameter: email},
  ).toString();
}
