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
  String circuitName(Circuit c) =>
      ['Rush', 'Chaos', t('Hayalet', 'Ghost'), t('Günlük', 'Daily')][c.index];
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
    if (total > 0) {
      final key = 'week.$week';
      add(key, 1);
      if (read(key) == 10) {
        add('xp', 150);
        notice = t('Haftalık +150 XP', 'Weekly +150 XP');
      }
    }
  }

  void saveBonus() {
    p.setInt('bonus.$recordKey', max(total, read('bonus.$recordKey')));
  }

  void replay(int challenge) {
    if (run == null) {
      play(selected, challenge: challenge);
    } else {
      launch(run!.kind, challenge: challenge);
    }
  }

  void launch(Circuit kind, {int challenge = 0}) {
    extended = false;
    friend = challenge;
    total = peak = 0;
    if (friend == 0) {
      runDay = day;
      seed = switch (kind) {
        Circuit.daily => int.parse(day.replaceAll('-', '')),
        Circuit.ghost => 31703,
        _ => Random().nextInt(1 << 30),
      };
    }
    recordKey = kind == Circuit.daily ? 'daily3.$runDay' : 'arc.${kind.name}';
    trace = (p.getStringList('trace3') ?? []).map(int.parse).toList();
    run = CircuitRun(kind, seed);
    startRun();
  }

  void startRun() {
    padCache.clear();
    countdown = fast ? 400 : 1800;
    fast = false;
    ms = -countdown;
    feedbackUntil = 0;
    lastBeat = -1;
    warningStage = 0;
    go('game');
    ticker.start();
  }

  void advance(CircuitRun a) {
    a.tick(ms);
    if (a.beat != lastBeat) {
      lastBeat = a.beat;
      if (enabled('sound') &&
          defaultTargetPlatform == TargetPlatform.android &&
          volume('music') > 0) {
        native.invokeMethod<void>('beat', [
          a.beat % 8,
          volume('music'),
          a.hot ? 1 : 0,
        ]);
      }
    }
    if (a.warning && warningStage == 0) {
      warningStage = 1;
      sound(4);
    }
  }

  void strike(CircuitRun a, int cell, [Duration? stamp]) {
    if (!ticker.isActive || ms < 0) return;
    final event = beatClock.at(stamp, ms);
    final ok = a.pointer(cell, event);
    if (ok == null) return;
    success = ok;
    feedbackUntil = event + 360;
    sound(
      !ok
          ? 0
          : a.hot && a.boost - a.now >= 1500
          ? 5
          : a.perfect
          ? 3
          : 1,
    );
    refresh();
  }

  void finishRun(CircuitRun a) {
    if (extended) {
      total = original + a.score;
      saveBonus();
      earned = min(50, a.score ~/ 2);
      add('xp', earned);
      go('result');
      return;
    }
    total = a.score;
    peak = a.peak;
    previous = read(recordKey);
    stats(a.hits, a.errors);
    if (total > previous) {
      p.setInt(recordKey, total);
      if (a.kind == Circuit.ghost) {
        p.setStringList('trace3', a.log.map((x) => '$x').toList());
      }
    }
    for (final e in {
      'perfects': a.perfects,
      'risks': a.risks,
      'saves': a.saves,
      'bursts': a.bursts,
      'secrets': a.secrets,
      'boosts': a.boosts,
      'extensions': a.extensions,
      'comebacks': a.comebacks,
      'synergies': a.synergies,
      'clean': a.errors == 0 && a.hits >= 7 ? 1 : 0,
      'ghostWin': a.kind == Circuit.ghost && previous > 0 && total > previous
          ? 1
          : 0,
      'dailyWin': a.kind == Circuit.daily && previous < 100 && total >= 100
          ? 1
          : 0,
    }.entries) {
      add(e.key, e.value);
    }
    earned =
        min(100, total ~/ 2) +
        (a.kind == Circuit.daily && previous < 100 && total >= 100 ? 50 : 0);
    final old = level;
    add('xp', earned);
    if (level > old && level <= 21) {
      notice = t('Yeni tema • Profil', 'New theme • Profile');
    }
    p.setInt('peak', max(read('peak'), peak));
    ads.rounds++;
    if (total > 0) sound(2);
    go('result');
  }

  String get invite =>
      'R3-${run == null ? selected.index : 6 + run!.kind.index}-$seed-$total';
  void join(BuildContext context) async {
    String value = '';
    final code = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('Arkadaş kodu', 'Friend code')),
        content: TextField(
          autofocus: true,
          decoration: const InputDecoration(hintText: 'R3-…'),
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
      r'R3-([0-9])-([0-9]{1,10})-([0-9]{1,5})\b',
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
    if (id < 6) {
      seed = incoming;
      play(Mode.values[id], challenge: other);
    } else {
      final kind = Circuit.values[id - 6];
      if ((kind == Circuit.ghost && incoming != 31703) ||
          (kind == Circuit.daily &&
              incoming != int.parse(day.replaceAll('-', ''))) ||
          (kind == Circuit.chaos && xp == 0)) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(t('Görev kapalı', 'Challenge unavailable'))),
          );
        }
        return;
      }
      seed = incoming;
      runDay = day;
      launch(kind, challenge: other);
    }
  }

  Widget home() => list([
    row([
      label('10 SEC', 19, accent),
      label('LV $level   •   $xp XP', 14, dim),
      IconButton(
        tooltip: t('Profil', 'Profile'),
        onPressed: () => go('settings'),
        icon: Icon(symbols[read('skin').clamp(0, 20)], color: accent),
      ),
    ]),
    const SizedBox(height: 10),
    Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => launch(Circuit.rush),
        borderRadius: BorderRadius.circular(28),
        child: Ink(
          height: 203,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [accent, Color.lerp(accent, blue, .77)!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(28),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              Positioned(
                right: -25,
                top: -15,
                child: Transform.rotate(
                  angle: .18,
                  child: Icon(
                    Icons.bolt_rounded,
                    size: 235,
                    color: ink.withValues(alpha: .18),
                  ),
                ),
              ),
              Positioned.fill(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      label(
                        '01   /   ${t("REFLEKS", "REFLEX")}     10 s',
                        14,
                        ink,
                      ),
                      const FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'RUSH',
                          maxLines: 1,
                          style: TextStyle(
                            fontSize: 60,
                            height: 1.16,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -4,
                            fontStyle: FontStyle.italic,
                            color: ink,
                          ),
                        ),
                      ),
                      const Spacer(),
                      row([
                        label(
                          '${t("REKOR", "BEST")}   ${read("arc.rush")}',
                          16,
                          ink,
                        ),
                        CircleAvatar(
                          radius: 25,
                          backgroundColor: ink,
                          child: Icon(
                            Icons.play_arrow_rounded,
                            color: accent,
                            size: 34,
                          ),
                        ),
                      ]),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
    const SizedBox(height: 16),
    row([
      Expanded(
        child: modeTile(
          Circuit.chaos,
          violet,
          Icons.auto_awesome,
          t('3 tur • Güç seç', '3 rounds • Draft'),
        ),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: modeTile(
          Circuit.ghost,
          blue,
          Icons.blur_on,
          t('Kendi rekorun', 'Your replay'),
        ),
      ),
    ]),
    const SizedBox(height: 12),
    tile(
      gold,
      pad(
        row([
          const Icon(Icons.calendar_today, color: gold),
          Expanded(
            child: label(
              '${t("Günlük", "Daily")}   ${read("daily3.$day")} / 100',
              18,
            ),
          ),
          label(read('daily3.$day') >= 100 ? 'OK' : '+50 XP', 14, gold),
        ]),
        18,
      ),
      () => launch(Circuit.daily),
    ),
    const SizedBox(height: 16),
    tile(
      accent,
      pad(
        row([
          Icon(Icons.grid_view_rounded, color: accent),
          label('Classic', 20),
          label(t('5 oyun + karışık', '5 games + shuffle'), 13, dim),
          const Icon(Icons.chevron_right),
        ]),
        16,
      ),
      () => go('classic'),
    ),
    Builder(
      builder: (ctx) => TextButton.icon(
        onPressed: () => join(ctx),
        icon: const Icon(Icons.group_add_outlined),
        label: Text(t('Arkadaş kodu gir', 'Enter friend code')),
      ),
    ),
    const SizedBox(height: 6),
    button(
      t('Profil  /  Temalar  /  Ayarlar', 'Profile  /  Themes  /  Settings'),
      () => go('settings'),
      violet,
    ),
    pad(
      label(
        '${t("Haftalık • Puanlı oyun", "Weekly • Scoring runs")}  ${min(10, read("week.$week"))}/10    +150 XP',
        14,
        dim,
      ),
    ),
  ]);
  Widget modeTile(Circuit c, Color color, IconData icon, String sub) {
    final locked = c == Circuit.chaos && xp == 0;
    return tile(
      color,
      pad(
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            row([
              Icon(locked ? Icons.lock_outline : icon, color: color, size: 32),
              label('${read("arc.${c.name}")}', 16, color),
            ]),
            const SizedBox(height: 14),
            label(circuitName(c), 24),
            label(locked ? t('1 XP ile aç', 'Unlock at 1 XP') : sub, 13, dim),
          ],
        ),
        16,
      ),
      () => locked ? launch(Circuit.rush) : launch(c),
    );
  }

  Widget draft(CircuitRun a) {
    final text = tr
        ? [
            'Kusursuz +5',
            'Hedef +60 ms',
            'İlk hatada koru',
            'Kasa doluyken +2',
            'Enerji bedeli 3',
            'Kusursuz +1 enerji',
            'Alev ×1.7',
            'Alev +0,7 sn',
            'Seri +0,5 sn',
            '3 seri sonrası +3',
          ]
        : [
            'Perfect +5',
            'Perfect +60 ms',
            'Shield first miss',
            'Banked hits +2',
            'Energy cost 3',
            'Perfect +1 energy',
            'Blaze ×1.7',
            'Blaze +0.7s',
            'Chain +0.5s',
            'Chain 3+ adds 3',
          ];
    return list([
      pad(label('CHAOS   /   ${a.stage} / ${a.stage + 1}', 21, violet)),
      pad(label(t('Gücünü seç', 'Pick a power'), 34)),
      pad(
        label(
          t('Aynı simge • ×1,1 puan', 'Match symbols • ×1.1 score'),
          16,
          gold,
        ),
      ),
      for (final power in a.choices)
        pad(
          tile(
            a.powers.any((x) => x.tag == power.tag) ? gold : violet,
            pad(
              row([
                Icon(symbols[power.index ~/ 2], color: gold),
                Expanded(child: label(text[power.index], 19)),
                if (a.powers.any((x) => x.tag == power.tag))
                  label('×1.1', 14, gold),
              ]),
              24,
            ),
            () {
              if (a.choose(power)) {
                sound(3);
                startRun();
              }
            },
          ),
          6,
        ),
      pad(label('${a.score}  •  ${t("Süre durdu", "Clock paused")}', 16, dim)),
    ]);
  }

  Widget arena(CircuitRun a) {
    final delta = a.score - CircuitRun.ghostAt(trace, a.now);
    final c = a.hot ? pink : accent;
    final feedback = ms >= 0 && ms < feedbackUntil;
    return LayoutBuilder(
      builder: (_, box) {
        final small = box.maxHeight < 510;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: small ? 8 : 16),
          child: Column(
            children: [
              SizedBox(
                height: 48,
                child: row([
                  IconButton(
                    onPressed: () => go('home'),
                    icon: const Icon(Icons.close),
                  ),
                  Flexible(
                    child: label(
                      '${title.toUpperCase()}${a.chaos ? "  ${a.stage}/3" : ""}${a.synergies > 0 ? " ×1.1" : ""}',
                      18,
                      c,
                    ),
                  ),
                  label((a.remaining / 1000).toStringAsFixed(1), 21),
                  label('${a.score + (extended ? original : 0)}', 24, gold),
                ]),
              ),
              LinearProgressIndicator(
                value: a.remaining / a.end,
                minHeight: 5,
                color: c,
              ),
              SizedBox(
                height: small ? 22 : 42,
                child: row([
                  label('×${a.combo}', 19, c),
                  const SizedBox(width: 8),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (1 - (a.now - a.last) / a.window).clamp(0, 1),
                      color: c,
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (a.kind == Circuit.ghost)
                    label(
                      trace.isEmpty
                          ? t('İlk iz', 'First run')
                          : 'Δ ${delta >= 0 ? "+" : ""}$delta',
                      15,
                      blue,
                    )
                  else
                    label(
                      a.hot
                          ? '${t("ALEV", "BOOST")} ${((a.boost - a.now) / 1000).toStringAsFixed(1)}'
                          : "${t('Tam', 'Perfect')}  ${a.perfects}",
                      16,
                      c,
                    ),
                ]),
              ),
              if (ms < 0)
                Expanded(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(child: label('${(-ms / 1000).ceil()}', 80, c)),
                        label(
                          t(
                            'Daire güvenli • Elmas altın aralıkta',
                            'Circle safe • Diamond on gold',
                          ),
                          18,
                        ),
                        label(
                          t(
                            'Vuruş başına bir dokunuş • × yasak',
                            'One tap per beat • Avoid ×',
                          ),
                          14,
                          dim,
                        ),
                      ],
                    ),
                  ),
                )
              else
                Expanded(
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal:
                                box.maxWidth *
                                .085 *
                                (a.squeeze * 10).round() /
                                10,
                          ),
                          child: Column(
                            children: [
                              for (int j = 0; j < 2; j++)
                                Expanded(
                                  child: Row(
                                    children: [
                                      for (int i = j * 2; i < j * 2 + 2; i++)
                                        Expanded(
                                          child: pad(
                                            RepaintBoundary(
                                              child: cachedTarget(a, i, c),
                                            ),
                                            4,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (feedback && success && !calm)
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: Spark(1 - (feedbackUntil - ms) / 360, c),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              SizedBox(
                height: small ? 22 : 38,
                child: Center(
                  child: label(
                    a.quick && !a.used
                        ? t('Şimşeğe hızlı dokun!', 'Tap lightning fast!')
                        : a.warning
                        ? t('Alan daralıyor', 'Closing in')
                        : feedback
                        ? (!success
                              ? t('Hata', 'Miss')
                              : a.secret
                              ? t('GİZLİ   +7', 'SECRET   +7')
                              : a.perfect
                              ? t('KUSURSUZ', 'PERFECT')
                              : t('İSABET', 'HIT'))
                        : a.danger
                        ? t('Hazır…', 'Ready…')
                        : a.used
                        ? t('Sonraki vuruş', 'Next beat')
                        : t(
                            'Daire güvenli • Elmas altın aralıkta',
                            'Circle safe • Diamond on gold',
                          ),
                    18,
                    feedback && !success
                        ? pink
                        : a.warning || a.exact
                        ? gold
                        : c,
                  ),
                ),
              ),
              SizedBox(
                height: 24,
                width: double.infinity,
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: TimingBar(a.age, a.span, a.center, a.width),
                  ),
                ),
              ),
              SizedBox(
                height: small ? 20 : 34,
                child: Center(
                  child: label(
                    '${t("Enerji", "Energy")} ${a.energy}/${a.cost}    •    ${t("Güvende", "Secured")} ${a.total + a.bank}',
                    14,
                    dim,
                  ),
                ),
              ),
              SizedBox(
                height: 54,
                child: Row(
                  children: [
                    for (final pair in <(String, bool, VoidCallback)>[
                      (
                        '${t("Kasa", "Bank")} +${a.pot}',
                        a.pot > 0,
                        () {
                          a.save();
                        },
                      ),
                      (
                        '+1 s',
                        a.canSpend && !extended,
                        () {
                          a.spend(true);
                        },
                      ),
                      (
                        '+22',
                        a.canSpend,
                        () {
                          a.spend(false);
                        },
                      ),
                    ])
                      Expanded(
                        child: pad(
                          tile(
                            pair.$2 ? c : Colors.blueGrey,
                            Center(
                              child: label(pair.$1, 15, pair.$2 ? c : dim),
                            ),
                            () {
                              if (ms >= 0 && pair.$2) {
                                pair.$3();
                                refresh();
                              }
                            },
                          ),
                          2,
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
            ],
          ),
        );
      },
    );
  }

  Widget cachedTarget(CircuitRun a, int i, Color c) {
    final key = (a.beat, a.danger, a.used, a.quick, a.open, c, tr);
    final saved = padCache[i];
    if (saved != null && saved.$1 == key) return saved.$2;
    final widget = target(a, i, c);
    padCache[i] = (key, widget);
    return widget;
  }

  Widget target(CircuitRun a, int i, Color c) {
    final safe = i == a.safe, risk = i == a.risk, trap = i == a.trap;
    final color = a.used
        ? Colors.blueGrey
        : safe
        ? c
        : risk
        ? gold
        : trap
        ? pink
        : Colors.blueGrey;
    final active = !a.danger && !a.used && (safe || risk && a.open);
    return Semantics(
      button: true,
      label: safe
          ? t('Güvenli', 'Safe')
          : risk
          ? t('Zamanlama', 'Timing')
          : t('Kaçın', 'Avoid'),
      onTap: () => strike(a, i),
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (e) => strike(a, i, e.timeStamp),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              width: active ? 3 : 1,
              color: color.withValues(alpha: active ? 1 : .38),
            ),
            color: Color.alphaBlend(
              color.withValues(alpha: active ? .21 : .06),
              ink,
            ),
          ),
          child: Center(
            child: FittedBox(
              child: Icon(
                a.used
                    ? (success && i == a.pressed
                          ? Icons.done
                          : Icons.more_horiz)
                    : safe
                    ? (a.quick ? Icons.bolt : Icons.circle_outlined)
                    : risk
                    ? Icons.diamond_outlined
                    : trap
                    ? Icons.close
                    : Icons.remove,
                size: 70,
                color: color.withValues(alpha: a.danger ? 0.6 : 1),
              ),
            ),
          ),
        ),
      ),
    );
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
      ('perfects', 'Kusursuz', 'Perfect', 10),
      ('risks', 'Elmas', 'Diamonds', 20),
      ('saves', 'Kasa', 'Bank', 5),
      ('bursts', 'Alev', 'Blaze', 3),
      ('secrets', 'Gizli dizi', 'Hidden sequence', 1),
      ('boosts', 'Puan gücü', 'Point boost', 4),
      ('extensions', 'Ek süre', 'Extra time', 4),
      ('comebacks', 'Telafi', 'Recovery', 2),
      ('synergies', 'Uyum', 'Synergy', 1),
      ('clean', 'Hatasız 7+', 'Clean 7+', 1),
      ('ghostWin', 'Hayaleti geç', 'Beat ghost', 1),
      ('dailyWin', 'Günlük zafer', 'Daily wins', 3),
      ('arc.rush', 'Rush', 'Rush', 200),
      ('arc.chaos', 'Chaos', 'Chaos', 600),
      ('arc.ghost', 'Hayalet', 'Ghost', 180),
      ('rounds3', 'Oyun', 'Runs', 30),
      ('hits3', 'İsabet', 'Hits', 250),
      ('points3', 'Toplam', 'Total', 5000),
      ('peak', 'Seri', 'Chain', 10),
      ('classicHits', 'Klasik isabet', 'Classic hits', 100),
      ('xp', 'Seviye 25', 'Level 25', 4800),
      ('xp', 'Seviye 50', 'Level 50', 9800),
    ])
      ('${t(b.$2, b.$3)} • ${b.$4}', read(b.$1) >= b.$4),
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

class Spark extends CustomPainter {
  final double phase;
  final Color color;
  Spark(this.phase, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: (1 - phase).clamp(0, 1))
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 18; i++) {
      final v = Offset.fromDirection(i * pi / 9);
      final o =
          size.center(Offset.zero) + v * (20 + phase * size.shortestSide * .45);
      canvas.drawLine(o, o + v * 9, p);
    }
  }

  @override
  bool shouldRepaint(Spark old) => phase != old.phase || color != old.color;
}

class TimingBar extends CustomPainter {
  const TimingBar(this.age, this.span, this.center, this.width);
  final int age, span, center, width;
  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / span;
    final brush = Paint();
    void band(int pos, int duration, Color color) {
      brush.color = color;
      canvas.drawRect(
        Rect.fromLTWH(pos * scale, 3, duration * scale, size.height - 6),
        brush,
      );
    }

    band(0, span, const Color(0xff24294a));
    band(center - 200, 380, const Color(0xffa38a59));
    band(center - width ~/ 2, width, gold);
    band(min(span - 11, age), 11, Colors.white);
  }

  @override
  bool shouldRepaint(TimingBar old) =>
      age != old.age ||
      span != old.span ||
      width != old.width ||
      center != old.center;
}
