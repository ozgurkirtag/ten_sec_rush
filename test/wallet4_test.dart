import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:ten_sec_rush/main.dart';
import 'package:ten_sec_rush/relax.dart';

void main() {
  testWidgets(
    'damaged save, shared missions, first-clear and level bonuses survive restart',
    (t) async {
      final saved = Wallet()
        ..points(895)
        ..board = Blocks(5);
      SharedPreferences.setMockInitialValues({
        'tr': false,
        'sound': false,
        'haptic': false,
        'wallet4': '{',
        'walletBackup4': saved.encode(),
        'xp': 177,
        'best.math': 200,
        'arc.chaos': 200,
      });
      final p = await SharedPreferences.getInstance();
      await t.pumpWidget(Rush(p));
      final s = t.state<RushState>(find.byType(Rush));
      expect(s.wallet.encode(), saved.encode());
      final points = s.wallet.win(1);
      s.reward(25, score: points, ball: 1);
      expect(s.wallet.lives, 2);
      expect(s.wallet.credit, 0);
      expect(s.xp, 222);
      s.reward(0, challenge: 2, lines: 2);
      expect(s.progress, 5);
      expect(s.wallet.lives, 3);
      s.reward(0, lines: 20);
      expect(s.weekly, 25);
      expect(s.wallet.lives, 5);
      s.wallet.spend();
      s.reward(0, challenge: 20);
      expect(s.wallet.lives, 4);
      await t.pumpAndSettle();
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(Rush(p));
      final r = t.state<RushState>(find.byType(Rush));
      expect(r.wallet.win(1), 0);
      expect(r.wallet.lives, 4);
      expect(r.read('best.math'), 200);
      expect(r.read('arc.chaos'), 200);
      expect(r.progress, 5);
      expect(r.weekly, 25);
      expect(r.wallet.board!.piece, saved.board!.piece);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
    },
  );
}
