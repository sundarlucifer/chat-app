import 'package:chat_app/auth/ui/account_details_screen.dart';
import 'package:chat_app/auth/ui/login_screen.dart';
import 'package:chat_app/auth/ui/sign_up_screen.dart';
import 'package:chat_app/auth/ui/verify_email_screen.dart';
import 'package:chat_app/chat/ui/home_screen.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';

GoRouter createRouter({String initialLocation = AppRoutes.signUp}) => GoRouter(
  initialLocation: initialLocation,
  routes: [
    // Auth.
    GoRoute(
      path: AppRoutes.signUp,
      builder: (context, state) => const SignUpScreen(),
    ),
    GoRoute(
      path: AppRoutes.verifyEmail,
      redirect: (context, state) =>
          state.uri.queryParameters[AppRoutes.emailParameter] == null
          ? AppRoutes.signUp
          : null,
      builder: (context, state) => VerifyEmailScreen(
        email: state.uri.queryParameters[AppRoutes.emailParameter]!,
      ),
    ),
    GoRoute(
      path: AppRoutes.accountDetails,
      builder: (context, state) => const AccountDetailsScreen(),
    ),
    GoRoute(
      path: AppRoutes.login,
      builder: (context, state) => const LoginScreen(),
    ),

    GoRoute(
      path: AppRoutes.home,
      builder: (context, state) => const HomeScreen(),
    ),
  ],
);
