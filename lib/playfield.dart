part of 'main.dart';

extension Twin on RushState {
  bool get lite => calm || p.getBool('light') == true;
  Wallet restoreWallet() {
    for (final k in ['wallet4', 'walletBackup4']) {
      try {
        final raw = p.getString(k);
        if (raw != null) return Wallet.decode(raw);
      } catch (_) {
        continue;
      }
    }
    return Wallet();
  }

  void persist() {
    flush?.cancel();
    flush = null;
    final snapshot = wallet.encode();
    if (p.getString('wallet4') == snapshot) return;
    p.setString('wallet4', snapshot);
    p.setString('walletBackup4', snapshot);
  }

  int mapped(String key) => switch (key) {
    'perfects' => wallet.blocks,
    'risks' || 'synergies' => wallet.rows,
    'saves' || 'secrets' || 'comebacks' => wallet.cleared.length,
    'bursts' => wallet.chains,
    'boosts' => wallet.spent,
    'extensions' => wallet.plays,
    'ghostWin' => wallet.blockHigh ~/ 1000,
    'arc.rush' => wallet.blockHigh,
    'arc.chaos' => wallet.ballScore,
    'arc.ghost' => min(wallet.blockHigh, wallet.ballScore),
    _ => 0,
  };
  String get dkey => 'd$day';
  String get wkey => 'w$week';
  String get tkey => 't$day';
  int get progress => wallet.missions[dkey] ?? 0;
  int get weekly => wallet.missions[wkey] ?? 0;
  void reward(
    int experience, {
    int score = 0,
    int challenge = 0,
    int lines = 0,
    int ball = 0,
    int gift = 0,
  }) {
    final old = wallet.lives, lv = level;
    wallet.points(score);
    wallet.grant(gift);
    wallet.mission(dkey, challenge + lines + ball, 5, 1);
    wallet.mission(wkey, challenge + lines + ball, 25, 2);
    if (wallet.mission(tkey, ball, 1, 0)) experience += 20;
    if (experience > 0) p.setInt('xp', xp + experience);
    wallet.grant(max(0, level - lv));
    persist();
    if (wallet.lives > old) {
      sound(3);
      final text = t('Ekstra can', 'Extra life');
      notice = '♥ +${wallet.lives - old}  $text';
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.maybeOf(
          viewKey.currentContext ?? context,
        );
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: pink,
            content: label(notice, 18, ink),
            duration: const Duration(milliseconds: 950),
          ),
        );
      });
    }
  }

  Widget top(String title) => row([
    label(title, 26),
    IconButton(onPressed: () => go('home'), icon: const Icon(Icons.close)),
  ]);
  Widget adChoice(
    String text,
    VoidCallback onEarned, {
    bool creditOnEarn = false,
  }) => TextButton.icon(
    icon: Icon(
      ads.available
          ? Icons.ondemand_video_rounded
          : Icons.hourglass_empty_rounded,
      color: gold,
    ),
    onPressed: ads.available
        ? () {
            final current = epoch;
            ads.watch(() {
              if (mounted && current == epoch) {
                wallet.ads++;
                onEarned();
              }
            }, creditOnEarn: creditOnEarn);
          }
        : null,
    label: Text(
      ads.available
          ? text
          : t('Reklam şu an hazır değil', 'Ad unavailable right now'),
    ),
  );
  Widget homeCard(
    int id,
    String title,
    String subtitle,
    String tag,
    VoidCallback onTap,
  ) {
    final color = [mint, violet, blue][id];
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        button: true,
        child: Material(
          borderRadius: BorderRadius.circular(26),
          clipBehavior: Clip.antiAlias,
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Ink(
              height: id == 0 ? 168 : 148,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: id == 0
                      ? [mint, const Color(0xff31c8dc)]
                      : [
                          Color.alphaBlend(color.withValues(alpha: .23), ink),
                          const Color(0xff141a36),
                        ],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: color.withValues(alpha: .46)),
              ),
              child: Stack(
                children: [
                  Positioned(
                    right: 0,
                    top: 0,
                    bottom: 0,
                    width: 112,
                    child: CustomPaint(painter: Emblem(id)),
                  ),
                  Positioned.fill(
                    right: 86,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(17, 14, 0, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          label(tag, 13, id == 0 ? ink : color),
                          label(
                            title,
                            id == 0 ? 32 : 24,
                            id == 0 ? ink : Colors.white,
                          ),
                          Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: 14,
                              height: 1.22,
                              fontWeight: FontWeight.w600,
                              color: id == 0 ? ink : dim,
                            ),
                            maxLines: 3,
                            textScaler: TextScaler.noScaling,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget meter(String labelText, int n, int target, Color c) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Column(
      children: [
        row([label(labelText, 15), label('$n / $target', 14, c)]),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: n / target,
          borderRadius: BorderRadius.circular(5),
          color: c,
          minHeight: 6,
        ),
      ],
    ),
  );
  Widget home() => ListView(
    padding: const EdgeInsets.fromLTRB(18, 8, 18, 20),
    children: [
      row([
        label('10 SEC RUSH', 24, mint),
        label('♥ ${wallet.lives}/5', 20, pink),
        IconButton(
          tooltip: t('Profil', 'Profile'),
          onPressed: () => go('settings'),
          icon: Icon(symbols[read('skin').clamp(0, 20)], color: accent),
        ),
      ]),
      row([
        label('${t("SEVİYE", "LEVEL")} $level', 13, dim),
        const SizedBox(width: 10),
        Expanded(
          child: LinearProgressIndicator(
            value: level == 50 ? 1 : xp % 200 / 200,
            color: accent,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        label('$xp XP', 13, dim),
      ]),
      const SizedBox(height: 18),
      homeCard(
        0,
        t('Meydan Okuma', 'Challenge'),
        t(
          'Rekorunu kır, arkadaşına meydan oku.',
          'Beat your best. Challenge a friend.',
        ),
        t('01   /   5 OYUN  •  10 SN', '01   /   5 GAMES  •  10 SEC'),
        () => go('classic'),
      ),
      Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 12),
        child: row([
          label(t('RAHATLAMA', 'RELAX'), 18, violet),
          label(t('Süre sınırı yok', 'No time limit'), 14, dim),
        ]),
      ),
      homeCard(
        1,
        'Block Rush',
        t(
          'Blokları yerleştir, satırları temizle.',
          'Fit the pieces. Clear full rows.',
        ),
        wallet.board != null && !blocks.over
            ? t('DEVAM ET  •  ${blocks.score}', 'RESUME  •  ${blocks.score}')
            : t(
                'REKOR  •  ${wallet.blockHigh}',
                'BEST  •  ${wallet.blockHigh}',
              ),
        () => go('blockGuide'),
      ),
      homeCard(
        2,
        t('Topu Deliğe Sok', 'Tilt Ball'),
        t(
          'Telefonu eğ, yeşil hedefe ulaş.',
          'Tilt your phone to reach the green goal.',
        ),
        '${t("PARKUR", "COURSE")}  •  ${wallet.cleared.length}/50',
        () => go('ballGuide'),
      ),
      lifePanel(),
      row([
        TextButton.icon(
          onPressed: () => go('themes'),
          icon: const Icon(Icons.palette_outlined),
          label: Text(t('Temalar', 'Themes')),
        ),
        TextButton.icon(
          onPressed: () => go('settings'),
          icon: const Icon(Icons.tune),
          label: Text(t('Ayarlar', 'Settings')),
        ),
      ]),
      friendButton(),
    ],
  );
  Widget lifePanel() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: const Color(0xff151b35),
      borderRadius: BorderRadius.circular(22),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        row([
          label(t('Ekstra can', 'Extra lives'), 21),
          label('♥ ${wallet.lives}/5', 21, pink),
        ]),
        meter(
          t(
            'Sonraki cana ${1000 - wallet.credit} puan',
            '${1000 - wallet.credit} points to next life',
          ),
          wallet.credit,
          1000,
          pink,
        ),
        Text(
          t(
            'Blok puanları ve ilk parkur zaferleri sayılır. Can yalnızca devam etmek için kullanılır.',
            'Block points and first course wins count. Lives are only for continues.',
          ),
          style: const TextStyle(color: dim, fontSize: 14),
        ),
        if (wallet.lives < 5)
          adChoice(t('Reklam izle • +1 can', 'Watch ad • +1 life'), () {
            reward(0, gift: 1);
            refresh();
          }, creditOnEarn: true),
        meter(t('Günlük • +1 can', 'Daily • +1 life'), progress, 5, mint),
        meter(t('Haftalık • +2 can', 'Weekly • +2 lives'), weekly, 25, violet),
        Text(
          t(
            'Her puanlı meydan okuma, silinen satır veya yeni parkur bir adım. Seviye başına +1 can. En fazla 5.',
            'One step per scoring challenge, cleared row or new course. +1 life per level. Max 5.',
          ),
          style: const TextStyle(color: dim, fontSize: 14),
        ),
      ],
    ),
  );
  Widget guide() => Padding(
    padding: const EdgeInsets.all(14),
    child: Column(
      children: [
        top(name(r.mode)),
        SizedBox(
          height: 36,
          child: Center(
            child: label(
              demo ? t('Harika! Hazırsın.', 'Nice! You’re ready.') : hint,
              20,
              mint,
            ),
          ),
        ),
        Expanded(
          child: ValueListenableBuilder<int>(
            valueListenable: frame,
            builder: (_, _, _) => board(),
          ),
        ),
        SizedBox(
          height: 32,
          child: Center(
            child: label(
              t('Serbest deneme • Süre işlemez', 'Free practice • No timer'),
              14,
              dim,
            ),
          ),
        ),
        button(t('Başla', 'Start'), start),
      ],
    ),
  );
  List<Widget> sensitivity() => [
    label(t('Eğim hassasiyeti', 'Tilt sensitivity'), 16, blue),
    Wrap(
      alignment: WrapAlignment.center,
      spacing: 6,
      children: [
        for (int i = 0; i < 3; i++)
          ChoiceChip(
            selected: (p.getInt('sense') ?? 1) == i,
            label: Text(
              [
                t('Düşük', 'Low'),
                t('Normal', 'Normal'),
                t('Yüksek', 'High'),
              ][i],
            ),
            onSelected: (_) {
              p.setInt('sense', i);
              refresh();
            },
          ),
      ],
    ),
  ];
  Widget relaxGuide(bool block) => list([
    top(block ? 'Block Rush' : t('Topu Deliğe Sok', 'Tilt Ball')),
    Center(
      child: SizedBox(
        width: 148,
        height: 132,
        child: GestureDetector(
          onTap: () {
            demo = !demo;
            refresh();
          },
          child: AnimatedRotation(
            turns: demo ? 0.25 : 0,
            duration: Duration(milliseconds: lite ? 0 : 260),
            child: CustomPaint(painter: Emblem(block ? 1 : 2)),
          ),
        ),
      ),
    ),
    pad(
      Text(
        block
            ? t(
                'Oklarla taşı. Döndürmek için ↻, anında bırakmak için ⇊. Tam satırlar silinir.',
                'Use arrows to move. Tap ↻ to turn, ⇊ to drop. Fill rows to clear them.',
              )
            : t(
                'Telefonu rahat tut, Başla ile kalibre et. Yeşil ✓ hedefe git, × deliklerinden kaçın. Parmağınla da sürebilirsin.',
                'Hold still and press Start to calibrate. Reach ✓ and avoid ×. Drag anywhere to steer.',
              ),
        style: const TextStyle(fontSize: 17, height: 1.4),
        textAlign: TextAlign.center,
      ),
    ),
    if (block) ...[
      label(
        '${t("Rekor", "Best")}  ${wallet.blockHigh}   •   ♥ +1 / 1000',
        16,
        violet,
      ),
      const SizedBox(height: 15),
      button(
        wallet.board != null && !blocks.over
            ? t('Devam et', 'Resume')
            : t('Başla', 'Start'),
        newBlocks,
        violet,
      ),
    ] else ...[
      label(
        '${t("Puan", "Score")} ${wallet.ballScore}    •    ${wallet.cleared.length}/50',
        17,
        blue,
      ),
      pad(
        label(
          t("Günlük • Yeni parkur +20 XP", "Daily • New course +20 XP") +
              (wallet.missions[tkey] == 1 ? ' ✓' : ''),
          15,
          mint,
        ),
      ),
      button(
        '${t("Başla", "Start")}  •  ${min(50, wallet.cleared.length + 1)}',
        () => newBall(min(50, wallet.cleared.length + 1)),
        blue,
      ),
      const SizedBox(height: 14),
      ...sensitivity(),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          for (int i = 1; i <= 50; i++)
            SizedBox(
              width: 50,
              height: 50,
              child: TextButton(
                onPressed: i <= wallet.cleared.length + 1
                    ? () => newBall(i)
                    : null,
                child: Text(
                  '$i',
                  style: TextStyle(
                    color: wallet.cleared.contains(i) ? mint : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    ],
    const SizedBox(height: 16),
    lifePanel(),
  ]);
  void newBlocks() {
    if (wallet.board == null || blocks.over) {
      wallet.board = Blocks();
      persist();
    }
    fall = 0;
    flash = 0;
    beginRelax('blocks');
  }

  void newBall(int level) {
    tilt = Tilt(level);
    beginRelax('ball');
  }

  void beginRelax(String target) {
    go(target);
    lastTick = song = rolling = 0;
    if (target == 'ball') {
      sensor = calibrated = false;
      if (defaultTargetPlatform == TargetPlatform.android && !kIsWeb) {
        readings = const EventChannel('rush/gravity')
            .receiveBroadcastStream()
            .listen(
              (value) {
                if (page != 'ball' || value is! List || value.length < 2)
                  return;
                raw = Vec(
                  (value[0] as num).toDouble(),
                  (value[1] as num).toDouble(),
                );
                if (!calibrated) {
                  tilt.calibrate(raw);
                  calibrated = sensor = true;
                  refresh();
                }
                if (!touching)
                  force = tilt.sensor(
                    raw,
                    [.68, 1.0, 1.45][(p.getInt('sense') ?? 1).clamp(0, 2)],
                    value.length > 2 ? (value[2] as num).toDouble() : .02,
                  );
              },
              onError: (Object e) {
                sensor = false;
                refresh();
              },
            );
      }
    }
    ticker.start();
  }

  void pauseRelax() {
    paused = page;
    go('pause');
  }

  Widget pauseMenu() => list([
    top(t('Duraklatıldı', 'Paused')),
    const SizedBox(height: 24),
    button(t('Devam et', 'Resume'), () => beginRelax(paused)),
    if (paused == 'ball') ...sensitivity(),
    TextButton(
      onPressed: () => go('home'),
      child: Text(t('Kaydet ve çık', 'Save & exit')),
    ),
  ]);
  void relaxTick(int now) {
    final dt = min(150, now - lastTick);
    lastTick = now;
    if (now >= song) {
      song = now + 1250;
      if (enabled('musicOn') &&
          volume('music') > 0 &&
          defaultTargetPlatform == TargetPlatform.android &&
          !kIsWeb) {
        native.invokeMethod<void>('beat', [(chime++) % 8, volume('music'), 0]);
      }
    }
    if (page == 'blocks') {
      fall += dt;
      if (fall >= blocks.delay) {
        fall -= blocks.delay;
        drop();
      }
      if (flash > 0) {
        flash = max(0, flash - dt);
        frame.value++;
      }
    } else {
      final prev = tilt.pos;
      tilt.step(dt / 1000, force);
      if (tilt.pos != prev) {
        frame.value++;
        if (now >= rolling &&
            tilt.velocity.magnitude > 1 &&
            enabled('sound') &&
            volume('fx') > 0 &&
            defaultTargetPlatform == TargetPlatform.android &&
            !kIsWeb) {
          rolling = now + 280;
          native.invokeMethod<void>('roll', [volume('fx')]);
        }
      }
      if (tilt.status != 0) {
        if (tilt.status > 0) {
          final v = wallet.win(tilt.level);
          earned = v;
          if (v > 0) {
            final before = xp;
            reward(25 + tilt.level ~/ 2, score: v, ball: 1);
            ballXp = xp - before;
            add('points3', v);
            record('Tilt Ball  #${tilt.level}', v);
          }
        } else {
          earned = 0;
        }
        sound(tilt.status > 0 ? 2 : 0);
        ads.relaxRounds += tilt.status > 0 ? 1 : 0;
        go('endBall');
      }
    }
  }

  void record(String label, int score) {
    p.setStringList(
      'records3',
      [
        '$day  •  $label  •  $score',
        ...?p.getStringList('records3'),
      ].take(50).toList(),
    );
  }

  void drop([bool hard = false]) {
    if (page != 'blocks') return;
    final b = blocks, delta = b.down(hard);
    if (delta > 0) {
      fall = 0;
      wallet.blocks++;
      final count = b.cleared.length;
      wallet.rows += count;
      if (count > 1) wallet.chains++;
      if (count > 0) {
        flash = lite ? 0 : 420;
        sound(2);
      } else {
        sound(1);
      }
      if (b.rescued) {
        wallet.helpHigh = max(wallet.helpHigh, b.score);
      } else {
        wallet.blockHigh = max(wallet.blockHigh, b.score);
      }
      add('points3', delta);
      reward(1 + count * 6, score: delta, lines: count);
      refresh();
    }
    changedBlock();
  }

  void changedBlock() {
    if (blocks.over) {
      if (!blocks.rescued) ads.relaxRounds++;
      record(blocks.rescued ? 'Block Rush +' : 'Block Rush', blocks.score);
      go('over');
      return;
    }
    flush ??= Timer(const Duration(milliseconds: 250), persist);
    frame.value++;
  }

  void exitRelax() {
    go('home');
    ads.breakTime(relax: true);
  }

  Widget blockOver() => list([
    top('Block Rush'),
    pad(label(t('Alan doldu', 'Board full'), 26)),
    label('${blocks.score}', 72, violet),
    label(
      '${t("Rekor", "Best")} ${wallet.blockHigh}   •   ${t("Destekli", "Assisted")} ${wallet.helpHigh}',
    ),
    if (!blocks.rescued)
      adChoice(
        t('Reklam izle • Üst 5 satırı aç', 'Watch ad • Clear top 5 rows'),
        () {
          if (blocks.rescue()) {
            wallet.helpHigh = max(wallet.helpHigh, blocks.score);
            persist();
            beginRelax('blocks');
          }
        },
      ),
    button(t('Tekrar', 'Replay'), newBlocks, violet),
    TextButton(onPressed: exitRelax, child: Text(t('Ana menü', 'Home'))),
    lifePanel(),
  ]);
  Widget ballResult() => list([
    top(t('Parkur', 'Course') + ' ${tilt.level}'),
    TweenAnimationBuilder<double>(
      tween: Tween(begin: .6, end: 1),
      duration: Duration(milliseconds: lite ? 0 : 450),
      builder: (_, v, _) => Transform.scale(
        scale: v,
        child: Icon(
          tilt.status > 0 ? Icons.check_circle : Icons.replay_circle_filled,
          size: 112,
          color: tilt.status > 0 ? mint : pink,
        ),
      ),
    ),
    pad(
      label(
        tilt.status > 0
            ? t('Başardın!', 'Well done!')
            : t('Bir daha dene', 'Try again'),
        32,
      ),
    ),
    if (tilt.status > 0)
      pad(
        label(
          earned > 0
              ? '+$earned  •  +${ballXp} XP'
              : t('Tamamlanmış parkur', 'Already cleared'),
          20,
          blue,
        ),
      ),
    if (tilt.status > 0 && tilt.level < 50)
      button(
        t('Sonraki parkur', 'Next course'),
        () => newBall(tilt.level + 1),
        mint,
      ),
    pad(button(t('Tekrar', 'Replay'), () => newBall(tilt.level), blue)),
    TextButton(onPressed: exitRelax, child: Text(t('Ana menü', 'Home'))),
    lifePanel(),
  ]);
  Widget playfield() {
    final block = page == 'blocks';
    final b = block ? blocks : null;
    final hue = block ? violet : blue;
    return LayoutBuilder(
      builder: (_, box) {
        final compact = box.maxHeight < 420;
        Widget tool(IconData icon, String tip, VoidCallback cb) => Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Material(
              color: const Color(0xff222949),
              borderRadius: BorderRadius.circular(15),
              child: IconButton(
                tooltip: tip,
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: cb,
                icon: Icon(icon, color: hue, size: 26),
              ),
            ),
          ),
        );
        final controls = Row(
          children: [
            tool(Icons.arrow_back_rounded, t('Sol', 'Left'), () {
              b!.move(-1);
              changedBlock();
            }),
            tool(Icons.rotate_right, t('Döndür', 'Turn'), () {
              b!.rotate();
              changedBlock();
            }),
            tool(Icons.arrow_forward_rounded, t('Sağ', 'Right'), () {
              b!.move(1);
              changedBlock();
            }),
            tool(Icons.arrow_downward, t('Aşağı', 'Down'), () => drop()),
            tool(
              Icons.keyboard_double_arrow_down,
              t('Bırak', 'Drop'),
              () => drop(true),
            ),
          ],
        );
        final head = SizedBox(
          height: 48,
          child: row([
            IconButton(
              tooltip: t('Duraklat', 'Pause'),
              onPressed: pauseRelax,
              icon: const Icon(Icons.pause_circle_outline, size: 30),
            ),
            label(
              block ? 'Block Rush' : t('Topu Deliğe Sok', 'Tilt Ball'),
              19,
              hue,
            ),
            label(block ? '${b!.score}' : '#${tilt.level} / 50', 22),
            label('♥ ${wallet.lives}', 18, pink),
          ]),
        );
        Widget boardView() => block
            ? RepaintBoundary(
                child: ValueListenableBuilder<int>(
                  valueListenable: frame,
                  builder: (_, _, _) => CustomPaint(
                    painter: BoardArt(
                      b,
                      tilt,
                      accent,
                      read('skin'),
                      flash,
                      p.getBool('marks') == true,
                    ),
                    size: Size.infinite,
                  ),
                ),
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  RepaintBoundary(
                    child: CustomPaint(
                      isComplex: true,
                      painter: BoardArt(
                        null,
                        tilt,
                        accent,
                        read('skin'),
                        0,
                        false,
                      ),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (_, dims) {
                      final u = dims.maxWidth / 10;
                      return Flow(
                        delegate: RollPosition(tilt, frame, u),
                        children: [
                          RepaintBoundary(
                            child: CustomPaint(
                              size: Size.square(u),
                              painter: Marble(accent),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              );
        final field = Center(
          child: AspectRatio(
            aspectRatio: block ? 9 / 15 : 10 / 14,
            child: block
                ? boardView()
                : GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onPanStart: (_) {
                      touching = true;
                    },
                    onPanUpdate: (d) {
                      force = Vec(
                        (force.x + d.delta.dx / 38).clamp(-1, 1),
                        (force.y + d.delta.dy / 38).clamp(-1, 1),
                      );
                    },
                    onPanEnd: (_) {
                      touching = false;
                      force = const Vec(0, 0);
                    },
                    onPanCancel: () {
                      touching = false;
                      force = const Vec(0, 0);
                    },
                    child: boardView(),
                  ),
          ),
        );
        Widget info() => block
            ? ValueListenableBuilder<int>(
                valueListenable: frame,
                builder: (_, _, _) => SizedBox(
                  height: 59,
                  child: row([
                    Expanded(
                      child: TextButton(
                        onPressed: b!.swapped
                            ? null
                            : () {
                                b.hold();
                                changedBlock();
                              },
                        child: row([
                          label(
                            t('Sakla', 'Hold'),
                            14,
                            b.swapped ? dim : violet,
                          ),
                          mini(b.held),
                        ]),
                      ),
                    ),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          label('${t("Satır", "Lines")}  ${b.lines}', 15),
                          label(
                            '${t("Rekor", "Best")}  ${b.rescued ? wallet.helpHigh : wallet.blockHigh}',
                            13,
                            dim,
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: row([
                        label(t('Sırada', 'Next'), 14, dim),
                        mini(b.next),
                      ]),
                    ),
                  ]),
                ),
              )
            : TextButton.icon(
                onPressed: sensor
                    ? () {
                        tilt.calibrate(raw);
                        force = const Vec(0, 0);
                        sound(1);
                      }
                    : null,
                icon: Icon(sensor ? Icons.screen_rotation : Icons.touch_app),
                label: Text(
                  sensor
                      ? t('Kalibre et', 'Calibrate')
                      : t('Sürükleyerek oyna', 'Drag to steer'),
                ),
              );
        final foot = SizedBox(
          height: block ? 54 : 26,
          child: block
              ? controls
              : label(
                  t(
                    'Yeşil ✓ hedefe git  •  × deliklerden kaçın',
                    'Reach ✓  •  Avoid ×',
                  ),
                  15,
                  dim,
                ),
        );
        final meterLine = SizedBox(
          height: 28,
          child: Center(
            child: label(
              t(
                '♥  Sonraki cana ${1000 - wallet.credit} puan',
                '♥  ${1000 - wallet.credit} points to next life',
              ),
              14,
              pink,
            ),
          ),
        );
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 9),
          child: compact
              ? Row(
                  children: [
                    Expanded(flex: 2, child: field),
                    Expanded(
                      flex: 3,
                      child: ListView(
                        children: [head, info(), foot, meterLine],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    head,
                    info(),
                    Expanded(child: field),
                    meterLine,
                    foot,
                    const SizedBox(height: 8),
                  ],
                ),
        );
      },
    );
  }

  Widget mini(int n) => SizedBox(
    width: 38,
    height: 32,
    child: n < 0
        ? const Icon(Icons.add, size: 18)
        : CustomPaint(painter: PieceArt(n, read('skin'))),
  );
}

const palette = [
  mint,
  violet,
  gold,
  blue,
  pink,
  Color(0xff87f299),
  Color(0xffff8e59),
];
void gem(
  Canvas canvas,
  Rect rect,
  Color color, {
  bool ghost = false,
  bool mark = false,
}) {
  final r = RRect.fromRectAndRadius(rect, Radius.circular(rect.width * .22));
  if (ghost) {
    canvas.drawRRect(
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4
        ..color = color.withValues(alpha: .7),
    );
    return;
  }
  canvas.drawRRect(r, Paint()..color = Color.lerp(color, ink, .32)!);
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromLTRB(
        rect.left,
        rect.top,
        rect.right,
        rect.bottom - rect.height * .13,
      ),
      Radius.circular(rect.width * .22),
    ),
    Paint()..color = color,
  );
  canvas.drawLine(
    Offset(rect.left + rect.width * .22, rect.top + rect.height * .16),
    Offset(rect.right - rect.width * .22, rect.top + rect.height * .16),
    Paint()
      ..color = Colors.white54
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round,
  );
  if (mark)
    canvas.drawCircle(rect.center, rect.width * .13, Paint()..color = ink);
}

void sphere(Canvas c, Offset p, double r, Color hue) {
  c.drawCircle(p + Offset(0, r * .3), r, Paint()..color = Colors.black54);
  c.drawCircle(
    p,
    r,
    Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.4, -.5),
        radius: .8,
        colors: [Colors.white, hue, Color.lerp(hue, ink, .56)!],
      ).createShader(Rect.fromCircle(center: p, radius: r)),
  );
  c.drawCircle(
    p - Offset(r * .28, r * .36),
    r * .19,
    Paint()..color = Colors.white,
  );
}

class Emblem extends CustomPainter {
  final int id;
  Emblem(this.id);
  @override
  void paint(Canvas c, Size s) {
    c.translate(s.width * .5, s.height * .5);
    c.scale(min(s.width, s.height) / 110);
    c.rotate(id == 2 ? -.24 : .14);
    if (id == 0) {
      for (int i = 0; i < 3; i++) {
        c.drawArc(
          Rect.fromCircle(center: Offset.zero, radius: 32 + i * 8),
          -2,
          4.5,
          false,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3
            ..color = ink.withValues(alpha: .23 + i * .18),
        );
      }
      c.drawPath(
        Path()
          ..moveTo(14, -42)
          ..lineTo(-32, 6)
          ..lineTo(-5, 6)
          ..lineTo(-16, 41)
          ..lineTo(30, -10)
          ..lineTo(6, -10)
          ..close(),
        Paint()..color = ink,
      );
    } else if (id == 1) {
      for (final (x, y, n) in [
        (-2, 0, 0),
        (-2, 1, 0),
        (-1, 1, 0),
        (0, 1, 2),
        (1, 1, 2),
        (1, 0, 2),
        (-1, -2, 1),
        (0, -2, 1),
        (1, -2, 1),
        (0, -1, 1),
      ]) {
        gem(c, Rect.fromLTWH(x * 21.0, y * 21.0, 19, 19), palette[n]);
      }
    } else {
      c.drawCircle(const Offset(24, -21), 20, Paint()..color = mint);
      c.drawCircle(const Offset(24, -21), 15, Paint()..color = ink);
      for (int i = 0; i < 5; i++) {
        c.drawCircle(
          Offset(6.0 + i * 3, -1 - i * 2.5),
          1.5,
          Paint()..color = Colors.white70,
        );
      }
      sphere(c, const Offset(-19, 19), 24, blue);
    }
  }

  @override
  bool shouldRepaint(Emblem old) => id != old.id;
}

class PieceArt extends CustomPainter {
  final int id, skin;
  PieceArt(this.id, this.skin);
  @override
  void paint(Canvas c, Size s) {
    for (final a in Blocks.form(id, 0)) {
      gem(
        c,
        Rect.fromLTWH(a.x * 9.0, a.y * 9.0, 8, 8),
        palette[(id + skin) % 7],
      );
    }
  }

  @override
  bool shouldRepaint(PieceArt old) => old.id != id || old.skin != skin;
}

class BoardArt extends CustomPainter {
  final Blocks? block;
  final Tilt tilt;
  final Color hue;
  final int skin, flash;
  final bool marks;
  BoardArt(this.block, this.tilt, this.hue, this.skin, this.flash, this.marks);
  @override
  void paint(Canvas c, Size s) {
    final b = block;
    final base = Color.alphaBlend(
      hue.withValues(alpha: .07),
      const Color(0xff10162e),
    );
    final rim = RRect.fromRectAndRadius(
      Offset.zero & s,
      const Radius.circular(13),
    );
    c.drawRRect(rim, Paint()..color = base);
    c.drawRRect(
      rim,
      Paint()
        ..color = hue.withValues(alpha: .36)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.3,
    );
    c.clipRRect(rim);
    if (b != null) {
      final u = s.width / Blocks.w;
      void draw(int x, int y, int id, [bool ghost = false]) => gem(
        c,
        Rect.fromLTWH(u * x, u * y, u, u).deflate(1.2),
        palette[(id + skin) % 7],
        ghost: ghost,
        mark: marks,
      );
      final dots = Paint()..color = Colors.white12;
      for (int i = 0; i < b.grid.length; i++) {
        final x = i % Blocks.w, y = i ~/ Blocks.w;
        if (b.grid[i] > 0) {
          draw(x, y, b.grid[i] - 1);
        } else {
          c.drawCircle(Offset((x + .5) * u, (y + .5) * u), 1.15, dots);
        }
      }
      final floor = b.landing;
      for (final a in b.active) {
        draw(b.x + a.x, floor + a.y, b.piece, true);
        draw(b.x + a.x, b.y + a.y, b.piece);
      }
      if (flash > 0) {
        final t = flash / 420;
        for (final j in b.cleared) {
          c.drawRect(
            Rect.fromLTWH(0, j * u, s.width, u),
            Paint()..color = mint.withValues(alpha: t * .68),
          );
          for (int i = 0; i < 26; i++) {
            c.drawCircle(
              Offset(
                (i + .5) * s.width / 26,
                (j + .5) * u + sin(i * 7) * (1 - t) * 46,
              ),
              3 * t,
              Paint()..color = palette[i % 7],
            );
          }
        }
      }
    } else {
      final u = s.width / 10;
      Offset at(Vec a) => Offset(a.x * u, a.y * u);
      final dots = Paint()..color = Colors.white10;
      for (int i = 0; i < 140; i++) {
        c.drawCircle(Offset((i % 10 + .5) * u, (i ~/ 10 + .5) * u), 1, dots);
      }
      for (final w in tilt.walls) {
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(w.left * u, w.top * u, w.width * u, w.height * u),
            Radius.circular(u * .11),
          ),
          Paint()..color = Color.lerp(hue, Colors.white, .25)!,
        );
      }
      for (final a in [...tilt.holes, tilt.goal]) {
        final p = at(a), yes = a == tilt.goal;
        final col = yes ? const Color(0xff51fb92) : const Color(0xffff5266);
        c.drawCircle(
          p,
          (yes ? 0.68 : .54) * u,
          Paint()..color = col.withValues(alpha: .19),
        );
        c.drawCircle(p, (yes ? 0.55 : .45) * u, Paint()..color = col);
        c.drawCircle(
          p,
          (yes ? 0.46 : .38) * u,
          Paint()..color = const Color(0xff050719),
        );
        final pen = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4
          ..strokeCap = StrokeCap.round
          ..color = col;
        final q = u * .16;
        if (yes) {
          c.drawPath(
            Path()
              ..moveTo(p.dx - q, p.dy)
              ..relativeLineTo(q, q)
              ..relativeLineTo(1.5 * q, -2 * q),
            pen,
          );
        } else {
          c.drawLine(p - Offset(q, q), p + Offset(q, q), pen);
          c.drawLine(p + Offset(-q, q), p + Offset(q, -q), pen);
        }
      }
    }
  }

  @override
  bool shouldRepaint(BoardArt old) =>
      block != null || old.block != null || old.tilt != tilt || old.hue != hue;
}

class RollPosition extends FlowDelegate {
  final Tilt tilt;
  final double unit;
  RollPosition(this.tilt, Listenable signal, this.unit)
    : super(repaint: signal);
  @override
  BoxConstraints getConstraintsForChild(int i, BoxConstraints c) =>
      BoxConstraints.tight(Size.square(unit));
  @override
  void paintChildren(FlowPaintingContext context) {
    final pos = tilt.pos;
    context.paintChild(
      0,
      transform: Matrix4.translationValues(
        (pos.x - .5) * unit,
        (pos.y - .5) * unit,
        0,
      ),
    );
  }

  @override
  bool shouldRepaint(RollPosition old) => old.tilt != tilt || old.unit != unit;
}

class Marble extends CustomPainter {
  final Color color;
  Marble(this.color);
  @override
  void paint(Canvas c, Size s) =>
      sphere(c, s.center(Offset.zero), s.width * Tilt.radius, color);
  @override
  bool shouldRepaint(Marble old) => color != old.color;
}
