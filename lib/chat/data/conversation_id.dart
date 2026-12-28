import 'package:uuid/uuid.dart';

/// Q69, as in the `send_message` migration.
const _namespace = '6f1d8f0e-3b5a-4c7e-9a2d-1c4b8e5f7a90';

/// The ID of the chat between two accounts, the same whoever derives it and
/// known before the server has stored anything.
String conversationId(String userId, String peerId) {
  final ids = [userId.toLowerCase(), peerId.toLowerCase()]..sort();
  return const Uuid().v5(_namespace, ids.join(':'));
}
