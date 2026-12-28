import 'package:chat_app/core/widgets/floating_notice.dart';
import 'package:chat_app/core/widgets/system_message.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens [uri] in the browser, and says so if nothing could. [context] is that
/// of a message in the list.
Future<void> openLink(BuildContext context, Uri uri) async {
  final lift = _heightUnderList(context);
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
    lift: lift,
  );
}

/// How much of the screen is taken under the message list, by the composer.
double _heightUnderList(BuildContext context) {
  final scaffold = Scaffold.of(context).context;
  final screen = scaffold.findRenderObject()! as RenderBox;
  final list = Scrollable.of(context).context.findRenderObject()! as RenderBox;
  final listBottom = list
      .localToGlobal(Offset(0, list.size.height), ancestor: screen)
      .dy;
  // The notice keeps clear of the system inset and the keyboard by itself.
  return screen.size.height -
      listBottom -
      MediaQuery.paddingOf(scaffold).bottom -
      MediaQuery.viewInsetsOf(scaffold).bottom;
}
