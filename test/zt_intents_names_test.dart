// ZT Time's Android code takes the suite's intent names from the core's one
// list (bz.zerotrust.core.ZtIntents) and its signer check from the core's
// ZtSameSigner. These tests keep it that way: the manifest, which can't
// refer to Java, may only spell names the core lists, and the Kotlin code
// spells none itself.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

const _src = 'android/app/src';
const _links =
    'android/app/src/main/kotlin/dev/sagron/zerotrusttime/links/ZtLinks.kt';

final _spelled = RegExp(r'bz\.zerotrust\.[A-Za-z_.]*[A-Za-z_]');

Iterable<File> _files(bool Function(String path) keep) => Directory(_src)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => keep(f.path));

void main() {
  test('the manifest names only what the core lists, and what Time answers',
      () {
    final known = ZtIntents.all.values.toSet();
    final manifest =
        File('$_src/main/AndroidManifest.xml').readAsStringSync();
    final names = {for (final m in _spelled.allMatches(manifest)) m[0]!};
    expect(names, {
      ZtIntents.actionTrackTime,
      ZtIntents.actionPickText,
      ZtIntents.actionOpenItem,
    });
    expect(known.containsAll(names), isTrue);
  });

  test('the Kotlin code spells no suite name; it uses ZtIntents', () {
    final spelled = <String>[];
    for (final f in _files((p) => p.endsWith('.kt') || p.endsWith('.java'))) {
      for (final m in _spelled.allMatches(f.readAsStringSync())) {
        // bz.zerotrust.core is the core's Java package, not a name sent
        // between apps.
        if (m[0]!.startsWith('bz.zerotrust.core.')) continue;
        spelled.add('${f.path}: ${m[0]}');
      }
    }
    expect(spelled, isEmpty);
    final links = File(_links).readAsStringSync();
    expect(links, contains('import bz.zerotrust.core.ZtIntents'));
    for (final name in [
      'ACTION_TRACK_TIME',
      'ACTION_PICK_TEXT',
      'ACTION_OPEN_ITEM',
      'EXTRA_TEXT',
      'EXTRA_WANT_ITEM',
      'EXTRA_ITEM_ID',
      'EXTRA_TITLE',
      'EXTRA_START_MS',
      'EXTRA_END_MS',
    ]) {
      expect(links, contains('ZtIntents.$name'), reason: name);
      expect(ZtIntents.all, contains(name), reason: name);
    }
  });

  test('the signer check is the core one, from onCreate, with the suite '
      'prefix', () {
    final links = File(_links).readAsStringSync();
    expect(links, contains('import bz.zerotrust.core.ZtSameSigner'));
    expect(links, isNot(contains('checkSignatures')));
    expect(links, isNot(contains('SIGNATURE_MATCH')));
    expect(links, contains('ZtSameSigner.isSibling(activity, other)'));
    expect(links, contains('other.startsWith(SUITE_PREFIX)'));
    final onCreate = links.substring(
      links.indexOf('fun onCreate('),
      links.indexOf('fun register('),
    );
    expect(onCreate, contains('ZtSameSigner.trustedCaller(activity)'));
    expect(onCreate, contains('activity.finish()'));
  });
}
