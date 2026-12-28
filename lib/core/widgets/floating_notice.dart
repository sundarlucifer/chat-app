import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:material_ui/material_ui.dart';

/// Shows [notice] floating above the bottom edge or the tabs, in place of any
/// notice already there.
void showFloatingNotice(
  ScaffoldMessengerState messenger,
  Widget notice,
  Duration duration,
) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: DecoratedBox(
          decoration: const BoxDecoration(
            borderRadius: AppRadii.system,
            boxShadow: AppShadows.toast,
          ),
          child: notice,
        ),
        // Lets the shadow spread past the snack bar.
        clipBehavior: Clip.none,
        duration: duration,
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        padding: EdgeInsets.zero,
        margin: const EdgeInsets.fromLTRB(
          AppSpacing.screen,
          0,
          AppSpacing.screen,
          12,
        ),
      ),
    );
}
