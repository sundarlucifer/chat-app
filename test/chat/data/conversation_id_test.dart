import 'package:chat_app/chat/data/conversation_id.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const low = '00000000-0000-0000-0000-000000000001';
  const high = 'f0000000-0000-0000-0000-000000000002';

  // uuid_generate_v5 of 'low:high' in the namespace, as the server derives it.
  const expected = '6e0629f1-4e8f-5102-8c99-4d661834150d';

  test('is the UUIDv5 of the two user IDs, smaller first (Q69)', () {
    expect(conversationId(low, high), expected);
    expect(conversationId(high, low), expected);
  });
}
