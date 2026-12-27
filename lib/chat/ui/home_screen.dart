import 'dart:async';

import 'package:chat_app/core/router/app_routes.dart';
import 'package:chat_app/core/theme/app_metrics.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The signed-in app: the Chats tab, still empty, and the Friends tab.
class HomeScreen extends StatefulWidget {
  const new({required this.friendsTab, super.key});

  /// The body of the Friends tab, passed in because it belongs to the friends
  /// feature. It is built again each time the tab is opened.
  final Widget friendsTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _chats = 0;

  int _tab = _chats;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_tab == _chats ? 'Chats' : 'Friends'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screen / 2),
            child: _tab == _chats
                ? IconButton(
                    tooltip: 'Settings',
                    icon: const Icon(Icons.tune),
                    onPressed: () =>
                        unawaited(context.push(AppRoutes.settings)),
                  )
                : IconButton(
                    tooltip: 'Add friend',
                    icon: const Icon(Icons.person_add_alt),
                    onPressed: () =>
                        unawaited(context.push(AppRoutes.addFriend)),
                  ),
          ),
        ],
      ),
      body: _tab == _chats ? const SizedBox.expand() : widget.friendsTab,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (tab) => setState(() => _tab = tab),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.chat_bubble_outline),
            label: 'Chats',
          ),
          NavigationDestination(
            icon: Icon(Icons.group_outlined),
            label: 'Friends',
          ),
        ],
      ),
    );
  }
}
