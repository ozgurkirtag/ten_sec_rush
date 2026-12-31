part of 'main.dart';

const skins = [
  mint,
  pink,
  gold,
  blue,
  violet,
  Color(0xffcdff58),
  Color(0xffff9754),
  Color(0xff30ff96),
  Color(0xffee94ff),
  Color(0xffb5ccff),
  Color(0xffff8484),
  Color(0xfffcff79),
  Color(0xff65e8ff),
  Color(0xff69a2ff),
  Color(0xffdbb18a),
  Color(0xfff8dfff),
  Color(0xffa4fdba),
  Color(0xff95b3ce),
  Color(0xffc1fffb),
  Color(0xfffaaecc),
  Colors.white,
];
const symbols = [
  Icons.bolt,
  Icons.diamond,
  Icons.star,
  Icons.waves,
  Icons.nightlight,
  Icons.grass,
  Icons.local_fire_department,
  Icons.eco,
  Icons.auto_awesome,
  Icons.cloud,
  Icons.favorite,
  Icons.sunny,
  Icons.ac_unit,
  Icons.water_drop,
  Icons.landscape,
  Icons.bubble_chart,
  Icons.spa,
  Icons.shield,
  Icons.air,
  Icons.flare,
  Icons.rocket_launch,
];

extension Arena on RushState {
  String get week {
    final d = DateTime.parse('${day}T00:00:00Z');
    return d
        .subtract(Duration(days: d.weekday - 1))
        .toIso8601String()
        .split('T')
        .first;
  }

  void add(String key, int n) => p.setInt(key, read(key) + n);
  void stats(int hits, int errors) {
    notice = '';
    add('rounds3', 1);
    add('hits3', hits);
    add('errors3', errors);
    add('points3', total);
    if (total > previous) {
      final items = [
        '$day  •  $title  •  $total',
        ...?p.getStringList('records3'),
      ];
      p.setStringList('records3', items.take(50).toList());
    }
  }

  void saveBonus() {
    p.setInt('bonus.$recordKey', max(total, read('bonus.$recordKey')));
  }

  void replay(int challenge) {
    play(selected, challenge: challenge);
  }

  String get invite => 'R4-${selected.index}-$seed-$total';
  Widget friendButton() => Builder(
    builder: (ctx) => TextButton.icon(
      onPressed: () => join(ctx),
      icon: const Icon(Icons.group_add_outlined),
      label: Text(t('Arkadaş kodu gir', 'Enter friend code')),
    ),
  );
  void join(BuildContext context) async {
    String value = '';
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Arkadaş kodu', 'Friend code')),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'R4-…'),
          onChanged: (s) => value = s,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, value),
            child: Text(t('Oyna', 'Play')),
          ),
        ],
      ),
    );
    if (!mounted || code == null) return;
    final m = RegExp(
      r'R[34]-([0-5])-([0-9]{1,10})-([0-9]{1,5})\b',
    ).firstMatch(code);
    if (m == null || int.parse(m[3]!) == 0) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('Geçersiz kod', 'Invalid code'))),
        );
      }
      return;
    }
    final id = int.parse(m[1]!);
    final incoming = int.parse(m[2]!);
    final other = int.parse(m[3]!);
    seed = incoming;
    instruct(Mode.values[id], challenge: other);
  }

  List<(String, bool)> get achievements => <(String, bool)>[
    (t('İlk puan', 'First points'), xp > 0),
    (t('5 seri', '5 combo'), read('peak') >= 5),
    (
      t('Klasik karışık 150', 'Classic shuffle 150'),
      read(best(Mode.rush)) >= 150,
    ),
    for (final m in Mode.values.take(5))
      ('${name(m)} • 40', read(best(m)) >= 40),
    for (final b in <(String, String, String, int)>[
      ('perfects', 'Blok', 'Blocks', 10),
      ('risks', 'Satır', 'Lines', 20),
      ('saves', 'Parkur', 'Courses', 5),
      ('bursts', 'Çoklu satır', 'Multi-clear', 3),
      ('secrets', 'İlk hedef', 'First goal', 1),
      ('boosts', 'Devam', 'Continue', 4),
      ('extensions', 'Puanlı tur', 'Scoring round', 4),
      ('comebacks', 'İkili hedef', 'Two goals', 2),
      ('synergies', 'İlk satır', 'First line', 1),
      ('clean', 'Hatasız 7+', 'Clean 7+', 1),
      ('ghostWin', 'Blok ustası', 'Block master', 1),
      ('dailyWin', 'Günlük', 'Daily wins', 3),
      ('arc.rush', 'Blok puanı', 'Block score', 200),
      ('arc.chaos', 'Top puanı', 'Ball score', 600),
      ('arc.ghost', 'Çifte oyun', 'Double play', 180),
      ('rounds3', 'Oyun', 'Runs', 30),
      ('hits3', 'İsabet', 'Hits', 250),
      ('points3', 'Toplam', 'Total', 5000),
      ('peak', 'Seri', 'Chain', 10),
      ('classicHits', 'Klasik isabet', 'Classic hits', 100),
      ('xp', 'Seviye 25', 'Level 25', 4800),
      ('xp', 'Seviye 50', 'Level 50', 9800),
    ])
      ('${t(b.$2, b.$3)} • ${b.$4}', max(read(b.$1), mapped(b.$1)) >= b.$4),
  ];
  List<Widget> collection() {
    final badges = achievements;
    return [
      pad(
        label(
          '$xp XP   /   LV $level   •   ${read("rounds3")} ${t("oyun", "runs")}',
          18,
          accent,
        ),
      ),
      label(
        'Σ ${read("points3")}    •    OK ${read("hits3")}    × ${read("errors3")}',
      ),
      pad(label(t('Temalar • Her 200 XP', 'Themes • Every 200 XP'), 20)),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (int i = 0; i < skins.length; i++)
            IconButton(
              tooltip: '${200 * i} XP',
              isSelected: read('skin') == i,
              onPressed: xp >= i * 200
                  ? () {
                      p.setInt('skin', i);
                      refresh();
                    }
                  : null,
              icon: Icon(
                xp >= i * 200 ? symbols[i] : Icons.lock_outline,
                color: skins[i],
              ),
            ),
        ],
      ),
      pad(label(t('Son rekorlar', 'Recent records'), 21)),
      for (final line in (p.getStringList('records3') ?? []).take(8))
        label(line, 15, dim),
      pad(
        label(
          '${t("Rozetler", "Badges")}   ${badges.where((b) => b.$2).length}/${badges.length}',
          22,
          gold,
        ),
      ),
      for (final b in badges)
        ListTile(
          leading: Icon(
            Icons.emoji_events,
            color: b.$2 ? gold : Colors.white24,
          ),
          title: Text(b.$1),
        ),
    ];
  }
}
