import 'dart:async';

import 'package:chat_app/chat/ui/chats_tab.dart';
import 'package:chat_app/chat/ui/chats_tab_icon.dart';
import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:chat_app/core/widgets/connection_banner.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The signed-in app: the Chats tab and the Friends tab.
class HomeScreen extends StatelessWidget {
  const new({
    required this.showsFriends,
    required this.friendsTab,
    required this.friendsIcon,
    super.key,
  });

  /// Which tab is open. It is part of the route, so that a notification can
  /// open the Friends tab.
  final bool showsFriends;

  /// The body of the Friends tab, passed in because it belongs to the friends
  /// feature. It is built again each time the tab is opened.
  final Widget friendsTab;

  /// The icon of the Friends tab, from the friends feature for its badge.
  final Widget friendsIcon;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(showsFriends ? 'Friends' : 'Chats'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screen / 2),
            child: showsFriends
                ? IconButton(
                    tooltip: 'Add friend',
                    icon: const Icon(Icons.person_add_alt),
                    onPressed: () =>
                        unawaited(context.push(AppRoutes.addFriend)),
                  )
                : IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.tune),
                    onPressed: () =>
                        unawaited(context.push(AppRoutes.settings)),
                  ),
          ),
        ],
      ),
      body: Column(
        children: [
          const ConnectionBanner(),
          Expanded(
            child: showsFriends
                ? friendsTab
                : ChatsTab(
                    onFindFriends: () => context.go(AppRoutes.homeFriends),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: showsFriends ? 1 : 0,
        onDestinationSelected: (tab) =>
            context.go(tab == 1 ? AppRoutes.homeFriends : AppRoutes.home),
        destinations: [
          const NavigationDestination(icon: ChatsTabIcon(), label: 'Chats'),
          NavigationDestination(icon: friendsIcon, label: 'Friends'),
        ],
      ),
    );
  }
}
