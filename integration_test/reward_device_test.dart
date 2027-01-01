import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/ads.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('SDK sample reward with real dismissal', (tester) async {
    expect(BreakAds.live, false);
    expect(BreakAds.testing, true);
    final p = await SharedPreferences.getInstance();
    await p.setBool('tr', false);
    await tester.pumpWidget(Rush(p));
    final s = tester.state<RushState>(find.byType(Rush));
    for (int n = 0; n < 60 && !s.ads.available; n++) {
      await tester.pump(const Duration(milliseconds: 500));
    }
    expect(s.ads.available, true);
    final lives = s.wallet.lives;
    final watch = find.text('Watch ad • +1 life');
    await tester.ensureVisible(watch);
    await tester.pumpAndSettle();
    await tester.tap(watch);
    await tester.runAsync(() async {
      for (int i = 0; i < 105 && s.wallet.lives == lives; i++) {
        await Future<void>.delayed(const Duration(seconds: 1));
      }
    });
    await tester.pump(const Duration(milliseconds: 450));
    debugPrint(
      'RUSH_CHECK rewarded before=$lives after=${s.wallet.lives} persisted=${s.restoreWallet().lives}',
    );
    expect(s.wallet.lives, lives + 1);
    expect(s.restoreWallet().lives, lives + 1);
  }, timeout: const Timeout(Duration(minutes: 4)));
}
