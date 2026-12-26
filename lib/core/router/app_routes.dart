/// The app's paths. Screens navigate with these; `app_router.dart` maps them.
abstract final class AppRoutes {
  static const splash = '/';
  static const forgotPassword = '/login/forgot-password';
  static const settings = '/settings';
  static const signUp = '/signup';
  static const verifyEmail = '/signup/verify';
  static const accountDetails = '/signup/details';
  static const login = '/login';
  static const home = '/home';

  /// The query parameter naming the address a code was sent to.
  static const emailParameter = 'email';

  static String verifyEmailFor(String email) => Uri(
    path: verifyEmail,
    queryParameters: {emailParameter: email},
  ).toString();
}
