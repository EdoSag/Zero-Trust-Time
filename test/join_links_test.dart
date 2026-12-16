import 'package:flutter_test/flutter_test.dart';
import 'package:zerotrust_time/team/join_links.dart';

void main() {
  tearDown(() => JoinLinks.pending.value = null);

  test('a team invite waits for the unlocked app', () {
    final link = Uri.parse('https://zerotrust.bz/join/time#zt1.time.abc');
    expect(JoinLinks.handle(link), isTrue);
    expect(JoinLinks.pending.value, link.toString());
  });

  test('other links are left to the next handler', () {
    for (final link in [
      'https://zerotrust.bz/auth/time/#token_hash=x&type=recovery',
      'https://zerotrust.bz/join/notes#zt1.notes.abc',
      'https://example.com/join/time#zt1.time.abc',
    ]) {
      expect(JoinLinks.handle(Uri.parse(link)), isFalse, reason: link);
    }
    expect(JoinLinks.pending.value, isNull);
  });
}
