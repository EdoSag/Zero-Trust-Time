import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:zero_trust_core/zero_trust_core.dart';

import 'app/app_gate.dart';
import 'app/time_config.dart';
import 'l10n/l10n.dart';
import 'team/join_links.dart';
import 'team/team.dart';

/// The core's start (ztRunApp): the language picked in Settings, the
/// account server, then the links that open the app before the first
/// screen: those in account emails (ZtEmailLinks) and team invites
/// ([JoinLinks]).
Future<void> main() => ztRunApp(
  config: timeAppConfig,
  beforeStart: () => dotenv.load(fileName: '.env'),
  server: () => ZtServer.fromEnv(dotenv.env),
  linkHandlers: const [JoinLinks.handle],
  overrides: [
    // Business mode: who may write what in a team (lib/team/team.dart).
    ztSpacePolicyProvider.overrideWithValue(timeSpacePolicy),
  ],
  app: const ZeroTrustTimeApp(),
);

class ZeroTrustTimeApp extends StatelessWidget {
  const ZeroTrustTimeApp({super.key, this.home = const AppGate()});

  final Widget home;

  @override
  Widget build(BuildContext context) => ZtAppFrame(
    // On-device task switcher label; the store name is Zero-Trust Time.
    title: 'ZT Time',
    localizationsDelegates: const [AppL10n.delegate],
    home: home,
  );
}
