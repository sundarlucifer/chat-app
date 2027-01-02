import 'package:chat_app/core/widgets/tab_badge.dart';
import 'package:chat_app/friends/bloc/incoming_requests_cubit.dart';
import 'package:chat_app/friends/data/friends_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The Friends tab icon, badged with the number of incoming requests (Q28).
class FriendsTabIcon extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (context) =>
        IncomingRequestsCubit(context.read<FriendsRepository>()),
    child: BlocBuilder<IncomingRequestsCubit, int>(
      builder: (context, count) =>
          TabBadge(count: count, child: const Icon(Icons.group_outlined)),
    ),
  );
}
