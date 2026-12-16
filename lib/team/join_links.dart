import 'package:flutter/foundation.dart';

/// A team invite link (https://zerotrust.bz/join/time#zt1.time.…) opened
/// on this phone, waiting for the unlocked app to show the join screen.
/// The invite is after the #, so it never reached the website.
abstract final class JoinLinks {
  static final pending = ValueNotifier<String?>(null);

  static bool isInvite(Uri uri) =>
      uri.host == 'zerotrust.bz' && uri.path.startsWith('/join/time');

  /// A link handler for the core's listener (`ZtEmailLinks`, started by
  /// `ztRunApp`): true when [link] is a team invite, which then waits in
  /// [pending] until the app is unlocked.
  static bool handle(Uri link) {
    if (!isInvite(link)) return false;
    pending.value = link.toString();
    return true;
  }
}
