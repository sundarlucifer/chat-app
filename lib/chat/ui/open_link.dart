import 'package:chat_app/core/widgets/floating_notice.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in the browser, and says so if nothing could.
Future<void> openLink(BuildContext context, Uri uri) async {
  final messenger = ScaffoldMessenger.of(context);
  var opened = false;
  try {
    opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  } on Exception {
    // Reported below, the same as a refusal.
  }
  if (opened || !messenger.mounted) return;
  showFloatingNotice(
    messenger,
    const SystemMessage(
      icon: Icons.error_outline,
      title: 'Something went wrong',
    ),
    const Duration(seconds: 4),
  );
}
