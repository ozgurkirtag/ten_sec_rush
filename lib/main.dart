import 'play_updates.dart';
import "package:flutter/foundation.dart" show defaultTargetPlatform;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';
import 'ads.dart';
import 'arcade.dart';
part 'arena.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(Rush(await SharedPreferences.getInstance()));
}

const mint = Color(0xff50ffd5),
    pink = Color(0xffff639e),
    gold = Color(0xffffce63),
    violet = Color(0xffad92ff),
    blue = Color(0xff58caff),
    ink = Color(0xff090d21),
    dim = Color(0xffbac2e3);
const colors = [
  mint,
  pink,
  gold,
  blue,
  violet,
  Colors.white,
  Colors.orange,
  Colors.lime,
  Colors.indigoAccent,
];
const icons = [
  Icons.bolt_rounded,
  Icons.category_rounded,
  Icons.calculate_rounded,
  Icons.adjust,
  Icons.grid_view_rounded,
  Icons.shuffle_rounded,
  Icons.star,
  Icons.favorite,
  Icons.diamond,
];
const en = ['Flash', 'Twins', 'Sum Up', 'Orbit', 'Echo', 'Rush'];
const tur = ['Şimşek', 'İkizler', 'Topla', 'Yörünge', 'Yankı', 'Rush'];
const native = MethodChannel('rush/audio');

class Rush extends StatefulWidget {
  final SharedPreferences prefs;
  const Rush(this.prefs, {super.key});
  @override
  State<Rush> createState() => RushState();
}

class RushState extends State<Rush>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  SharedPreferences get p => widget.prefs;
  int read(String k) => p.getInt(k) ?? 0;
  bool enabled(String k) => p.getBool(k) ?? true;
  bool get tr =>
      p.getBool('tr') ??
      WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr';
  String t(String a, String b) => tr ? a : b;
  String name(Mode m) => (tr ? tur : en)[m.index];
  int get xp => read('xp');
  Color get accent => skins[read('skin').clamp(0, 20)];
  CircuitRun? run;
  bool fast = false;
  // Keep unchanged pad widgets out of the per-frame layout/build path.
  final padCache = <int, (Record, Widget)>{};
  final beatClock = BeatClock();
  int countdown = 3000, lastBeat = -1, warningStage = 0;
  String recordKey = '', runDay = '', notice = '';
  List<int> trace = [];
  int get level => min(50, 1 + xp ~/ 200);
  bool get calm =>
      p.getBool('calm') ??
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;
  String get title => run == null ? name(selected) : circuitName(run!.kind);
  int volume(String key) => p.getInt(key) ?? (key == 'music' ? 30 : 70);
  late Random rng;
  int seed = 0;
  final ads = BreakAds();
  late Ticker ticker;
  // Keep frame updates inside the playfield. Do not rebuild the application,
  // navigator, scaffold, theme or menu on each tick.
  final frame = ValueNotifier<int>(0);
  String page = 'home';
  Mode selected = Mode.rush;
  late Round r;
  List<Mode> queue = [];
  int ms = 0, total = 0, peak = 0, earned = 0, previous = 0, friend = 0;
  bool extended = false;
  int classicHits = 0, classicErrors = 0;
  int original = 0;
  bool success = true;
  int feedbackUntil = 0;
  String get day => DateTime.now().toIso8601String().substring(0, 10);
  Mode get daily =>
      Mode.values[DateTime.parse('${day}T00:00:00Z').millisecondsSinceEpoch ~/
          86400000 %
          5];
  bool get done => p.getString('daily') == day;
  String best(Mode m) => 'best.${m.name}';
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    if (!p.containsKey('intro')) page = 'intro';
    ticker = createTicker((elapsed) {
      ms = elapsed.inMilliseconds - countdown;
      if (run != null) {
        beatClock.sync(
          SchedulerBinding.instance.currentSystemFrameTimeStamp,
          elapsed,
          countdown,
        );
        if (ms >= 0) advance(run!);
        if (run!.remaining == 0) {
          ticker.stop();
          if (run!.chaos && run!.stage < 3 && !extended) {
            go('draft');
          } else {
            finishRun(run!);
          }
        } else {
          frame.value++;
        }
        return;
      }
      if (ms >= 10000) {
        ticker.stop();
        finish();
      } else {
        frame.value++;
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        PlayUpdates.start(tr);
        if (page == 'home') startAds();
      }
    });
  }

  bool _adsStarted = false;
  Future<void> startAds() async {
    if (_adsStarted) return;
    _adsStarted = true;
    await PlayUpdates.start(tr);
    if (mounted) ads.start(refresh, () => page == 'home');
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    ticker.dispose();
    frame.dispose();
    ads.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && ticker.isActive) {
      ticker.stop();
      go('home');
    }
  }

  void go(String s) {
    ticker.stop();
    setState(() => page = s);
    if (s == 'home') ads.onHome();
  }

  void play(Mode m, {int challenge = 0}) {
    run = null;
    extended = false;
    classicHits = classicErrors = 0;
    selected = m;
    if (challenge == 0) seed = Random().nextInt(1 << 30);
    rng = Random(seed);
    friend = challenge;
    total = peak = 0;
    queue = m == Mode.rush
        ? ((Mode.values.take(5).toList()..shuffle(rng)).take(3).toList())
        : [m];
    recordKey = best(m);
    start();
  }

  void start() {
    r = Round(queue.removeAt(0), Random(seed + queue.length));
    countdown = fast ? 450 : 3000;
    fast = false;
    ms = -countdown;
    feedbackUntil = 0;
    go('game');
    ticker.start();
  }

  void sound(int n) {
    if (enabled('sound') && defaultTargetPlatform == TargetPlatform.android) {
      native.invokeMethod<void>('tone', [n, volume('fx')]);
    }
    if (enabled('haptic')) {
      if (p.getBool('strong') == true) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.lightImpact();
      }
    }
  }

  void hit(int v) {
    if (run != null || ms < 0 || !ticker.isActive) return;
    final ok = r.tap(v, ms);
    if (ok == null) return;
    success = ok;
    feedbackUntil = ms + 200;
    sound(ok ? 1 : 0);
    refresh();
  }

  void bonusRound() {
    if (!mounted || page != 'result' || extended || friend != 0) return;
    extended = true;
    original = total;
    if (run != null) {
      run = CircuitRun(run!.kind, seed + 104729);
      startRun();
      return;
    }
    queue = [r.mode];
    start();
  }

  void finish() {
    if (!extended) {
      classicHits += r.hits;
      classicErrors += r.mistakes;
    }
    total += r.score;
    peak = max(peak, r.peak);
    if (queue.isNotEmpty) {
      start();
      return;
    }
    if (extended) {
      saveBonus();
      earned = min(50, r.score ~/ 2);
      p.setInt('xp', xp + earned);
      go('result');
      return;
    }
    previous = read(best(selected));
    add('classicHits', classicHits);
    stats(classicHits, classicErrors);
    if (total > previous) p.setInt(best(selected), total);
    final bonus = selected == daily && !done && total >= 40;
    if (bonus) p.setString('daily', day);
    earned = min(100, total ~/ 2) + (bonus ? 50 : 0);
    p.setInt('xp', xp + earned);
    p.setInt('peak', max(read('peak'), peak));
    if (total > 0) sound(2);
    ads.rounds++;
    go('result');
  }

  Widget label(String s, [double size = 16, Color c = Colors.white]) =>
      FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          s,
          style: TextStyle(
            fontSize: size,
            fontWeight: FontWeight.w800,
            color: c,
            letterSpacing: size > 26 ? -1 : .2,
          ),
        ),
      );
  Widget pad(Widget w, [double n = 12]) =>
      Padding(padding: EdgeInsets.all(n), child: w);
  Widget button(String s, VoidCallback f, [Color? c]) => SizedBox(
    height: 56,
    width: double.infinity,
    child: FilledButton(
      onPressed: f,
      style: FilledButton.styleFrom(
        backgroundColor: c ?? accent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      child: label(s, 18, ink),
    ),
  );
  Widget tile(Color c, Widget child, VoidCallback f) => Material(
    clipBehavior: Clip.antiAlias,
    color: Color.alphaBlend(c.withValues(alpha: .09), const Color(0xff12172f)),
    shape: RoundedRectangleBorder(
      side: BorderSide(color: c.withValues(alpha: .26)),
      borderRadius: BorderRadius.circular(22),
    ),
    child: InkWell(onTap: f, child: child),
  );
  Widget row(List<Widget> w) => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      for (final child in w)
        child is FittedBox ? Flexible(child: child) : child,
    ],
  );
  Widget list(List<Widget> w) =>
      ListView(padding: const EdgeInsets.all(20), children: w);
  Widget classics() => list([
    row([
      label('Classic', 26),
      IconButton(onPressed: () => go('home'), icon: const Icon(Icons.close)),
    ]),
    button(
      t('Karışık • 3 × 10 sn', 'Shuffle • 3 × 10s'),
      () => play(Mode.rush),
    ),
    const SizedBox(height: 14),
    tile(
      gold,
      pad(
        row([
          const Icon(Icons.local_fire_department, color: gold),
          Expanded(
            child: label(
              '${t("Günlük", "Daily")}  ·  ${name(daily)}  ≥ 40',
              15,
            ),
          ),
          label(done ? 'OK' : '+50 XP', 14, gold),
        ]),
      ),
      () => play(daily),
    ),
    const SizedBox(height: 24),
    row([
      Flexible(child: label(t('Tek tur', 'Quick play'), 23)),
      label('10 s', 16, dim),
    ]),
    const SizedBox(height: 12),
    GridView.count(
      crossAxisCount: 2,
      childAspectRatio: 1.35,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 12,
      crossAxisSpacing: 12,
      children: [
        for (final m in Mode.values.take(5))
          tile(
            colors[m.index],
            pad(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: FittedBox(
                        child: Icon(
                          icons[m.index],
                          size: 38,
                          color: colors[m.index],
                        ),
                      ),
                    ),
                  ),
                  Flexible(child: label(name(m), 21)),
                  Flexible(
                    child: label(
                      '${t("Rekor", "Best")}  ${read(best(m))}',
                      14,
                      dim,
                    ),
                  ),
                ],
              ),
            ),
            () => play(m),
          ),
        tile(
          accent,
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.emoji_events, color: accent, size: 34),
              label(t('Rozetler', 'Badges')),
            ],
          ),
          () => go('settings'),
        ),
      ],
    ),
  ]);
  String get hint => (tr
      ? [
          'Şimşek çıkınca dokun',
          'Aynı simgeyi bul',
          'Doğru toplamı seç',
          'Çizgi ortadayken dokun',
          'Sırayı izle ve tekrarla',
        ]
      : [
          'Tap when the bolt appears',
          'Find the matching icon',
          'Pick the sum',
          'Tap inside the center zone',
          'Watch and repeat in order',
        ])[r.mode.index];
  Widget board() {
    final c = colors[r.mode.index];
    if (r.mode == Mode.pulse) {
      return tile(
        ms >= r.ready ? mint : pink,
        Center(
          child: ms >= r.ready
              ? const Icon(Icons.bolt, size: 150, color: mint)
              : label(t('Bekle…', 'Wait…'), 36, pink),
        ),
        () => hit(0),
      );
    }
    if (r.mode == Mode.orbit) {
      return tile(
        c,
        LayoutBuilder(
          builder: (_, s) => Stack(
            children: [
              Positioned(
                left: s.maxWidth * (.5 - r.radius),
                width: s.maxWidth * r.radius * 2,
                top: 0,
                bottom: 0,
                child: Container(color: blue.withValues(alpha: .4)),
              ),
              Positioned(
                left: (s.maxWidth - 6) * r.position(ms),
                width: 6,
                top: 30,
                bottom: 30,
                child: Container(color: Colors.white),
              ),
            ],
          ),
        ),
        () => hit(0),
      );
    }
    final mem = r.mode == Mode.memory, math = r.mode == Mode.math;
    final values = mem ? List.generate(6, (i) => i) : r.cells;
    final n = math ? 2 : 3;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: math
                ? label('${r.a} + ${r.b}', 60)
                : mem
                ? label(
                    ms < r.ready
                        ? t('İzle', 'Watch')
                        : '${r.index} / ${r.cells.length}',
                    32,
                    c,
                  )
                : Icon(icons[r.target], color: colors[r.target], size: 76),
          ),
        ),
        for (int i = 0; i < values.length; i += n)
          Expanded(
            child: Row(
              children: [
                for (final v in values.skip(i).take(n))
                  Expanded(
                    child: pad(
                      SizedBox.expand(
                        child: tile(
                          mem && r.lit(ms) == v ? violet : dim,
                          Center(
                            child: math
                                ? label('$v', 34)
                                : mem
                                ? Icon(
                                    Icons.circle,
                                    size: 36,
                                    color: r.lit(ms) == v
                                        ? violet
                                        : Colors.white12,
                                  )
                                : Icon(icons[v], size: 42, color: colors[v]),
                          ),
                          () => hit(v),
                        ),
                      ),
                      4,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }

  Widget game() => pad(
    Column(
      children: [
        row([
          IconButton(
            onPressed: () => go('home'),
            icon: const Icon(Icons.close),
          ),
          Flexible(child: label(name(r.mode), 24)),
          label(
            selected == Mode.rush ? '${3 - queue.length}/3' : '10 s',
            16,
            dim,
          ),
        ]),
        const SizedBox(height: 15),
        LinearProgressIndicator(
          value: Round.left(max(ms, 0)) / 10000,
          color: ms > 7500 ? pink : accent,
          minHeight: 7,
          borderRadius: BorderRadius.circular(6),
        ),
        pad(
          row([
            label(
              (Round.left(max(ms, 0)) / 1000).toStringAsFixed(1),
              29,
              accent,
            ),
            label('×${r.combo}', 20, gold),
            label('${total + r.score}', 32),
          ]),
        ),
        pad(label(hint, 20)),
        Expanded(
          child: ms < 0
              ? Center(
                  child: TweenAnimationBuilder<double>(
                    key: ValueKey(ms.abs() ~/ 1000),
                    duration: Duration(milliseconds: calm ? 0 : 350),
                    tween: Tween(begin: .6, end: 1.0),
                    builder: (_, v, child) =>
                        Transform.scale(scale: v, child: child),
                    child: label('${(-ms / 1000).ceil()}', 130, accent),
                  ),
                )
              : board(),
        ),
        pad(
          label(
            ms >= 0 && ms < feedbackUntil
                ? (success ? 'OK' : '−5')
                : 'LV ${r.tier + 1}',
            22,
            success ? accent : pink,
          ),
        ),
      ],
    ),
    20,
  );
  Widget settings() => list([
    row([
      label(t('Profil', 'Profile'), 30),
      IconButton(onPressed: () => go('home'), icon: const Icon(Icons.close)),
    ]),
    for (final k in ['calm', 'strong'])
      SwitchListTile(
        title: Text(
          k == 'calm'
              ? t('Azaltılmış hareket', 'Reduced motion')
              : t('Güçlü titreşim', 'Strong vibration'),
        ),
        value: k == 'calm' ? calm : p.getBool(k) ?? false,
        onChanged: (v) {
          p.setBool(k, v);
          refresh();
        },
      ),
    for (final k in ['fx', 'music'])
      row([
        label(k == 'fx' ? t('Efekt', 'Effects') : t('Müzik', 'Music')),
        Expanded(
          child: Slider(
            value: volume(k) / 100,
            onChanged: (v) {
              p.setInt(k, (v * 100).round());
              refresh();
            },
          ),
        ),
        label('${volume(k)}%'),
      ]),
    for (final k in ['tr', 'sound', 'haptic'])
      SwitchListTile(
        title: Text(
          k == 'tr'
              ? 'Türkçe'
              : k == 'sound'
              ? t('Ses', 'Sound')
              : t('Titreşim', 'Haptics'),
        ),
        value: k == 'tr' ? tr : enabled(k),
        onChanged: (v) {
          p.setBool(k, v);
          refresh();
        },
      ),
    if (defaultTargetPlatform == TargetPlatform.android)
      TextButton(
        onPressed: () => native.invokeMethod<void>('privacy'),
        child: Text(t('Gizlilik politikası', 'Privacy policy')),
      ),
    if (ads.privacy)
      TextButton(
        onPressed: ads.options,
        child: Text(t('Gizlilik tercihleri', 'Privacy choices')),
      ),
    ExpansionTile(
      title: Text(t('Nasıl oynanır?', 'How to play')),
      children: [
        pad(
          Text(
            t(
              'Vuruş başına bir hedef. Çizgi altındayken elmasa, diğer zamanlarda daireye dokun. × ve çizgiden kaçın. Seri 2 saniye içinde devam eder. 4 ve 8 vuruşta alev başlar. Kasa riskteki puanları korur ve seriyi bitirir. Enerjiyi tur başına bir kez süre veya puana dönüştür.',
              'One target per beat. Tap the diamond on gold or the circle for safety. Avoid × and dash. Keep hits within 2 seconds. Blaze starts at 4 and 8. Banking protects points and ends your chain. Spend energy once per round on time or points.',
            ),
          ),
        ),
      ],
    ),
    ...collection(),
    label('Rush  •  ${read(best(Mode.rush))}', 18),
    if (p.containsKey('bestScore'))
      label(
        '1.x  •  ${read("bestScore")}  /  Σ ${read("totalScore")}',
        14,
        dim,
      ),
  ]);
  Widget result() => list([
    row([
      Icon(
        Icons.emoji_events_rounded,
        color: total > previous ? gold : accent,
        size: 38,
      ),
      label(title, 25),
      IconButton(
        icon: const Icon(Icons.close),
        onPressed: () {
          go('home');
          ads.breakTime();
        },
      ),
    ]),
    TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: calm ? 0 : 600),
      tween: Tween(begin: .4, end: 1.0),
      builder: (_, v, w) => Transform.scale(scale: v, child: w),
      child: label('$total', 90),
    ),
    button(t('Tekrar', 'Replay'), () {
      fast = true;
      replay(0);
    }),
    const SizedBox(height: 14),
    if (extended)
      label(
        t(
          'Bonus dahil • Normal skor: $original',
          'With bonus • Base score: $original',
        ),
        18,
        gold,
      )
    else
      label(
        total > previous
            ? t('Yeni rekor!', 'New best!')
            : '${t("Rekor", "Best")}  $previous',
        24,
        gold,
      ),
    pad(label('×$peak    /    +$earned XP', 20, accent)),
    if (friend > 0)
      pad(
        label(
          '${t("Arkadaş", "Friend")}  $friend    •    Δ ${total - friend}',
          19,
        ),
      ),
    if (!extended) ...[
      LinearProgressIndicator(
        value: total / (max(previous, total) + 1),
        color: accent,
        minHeight: 6,
      ),
      pad(
        label(
          t(
            'Rekor ${max(previous, total)}   •   Geçmek için +${max(previous, total) + 1 - total}',
            'Best ${max(previous, total)}   •   To beat +${max(previous, total) + 1 - total}',
          ),
          16,
          dim,
        ),
      ),
      if (notice.isNotEmpty) label(notice, 16, gold),
    ] else
      label('${t("Bonus rekoru", "Bonus best")}  ${read("bonus.$recordKey")}'),
    if (!extended && friend == 0 && ads.available)
      pad(
        button(
          t('Reklam izle • +10 sn devam et', 'Watch ad • Continue for 10s'),
          () {
            final old = run ?? r;
            ads.watch(() {
              if (identical(run ?? r, old)) bonusRound();
            });
          },
          gold,
        ),
      ),

    if (!extended && total > 0)
      SelectableText(invite, textAlign: TextAlign.center),
    if (!extended && total > 0)
      pad(
        button(
          t('Arkadaşına ver', 'Pass to a friend'),
          () => replay(total),
          violet,
        ),
      ),
    TextButton.icon(
      icon: const Icon(Icons.share),
      onPressed: () {
        final s =
            '10 Sec Rush • $title • $total${extended || total == 0 ? "" : " • $invite"}${extended ? " (+10s bonus)" : ""}';
        if (defaultTargetPlatform == TargetPlatform.android) {
          native.invokeMethod<void>('card', [
            extended ? "$title +10s" : title,
            total.toString(),
            s,
            tr ? 'Skorumu geç!' : 'Beat my score!',
          ]);
        } else {
          Clipboard.setData(ClipboardData(text: s));
        }
      },
      label: Text(t('Paylaş', 'Share')),
    ),
    TextButton(
      onPressed: () {
        go('home');
        ads.breakTime();
      },
      child: Text(t('Ana menü', 'Home')),
    ),
  ]);
  Widget intro() => list([
    const SizedBox(height: 60),
    Icon(Icons.bolt_rounded, size: 128, color: accent),
    label('10 SEC RUSH', 40),
    pad(
      Text(
        t(
          'Rush’ta her ritimde bir kez dokun. Daire güvenli, çarpı tuzak. Daha çok puan için çizgi altın alandayken elmasa dokun. Kasa ile puanını koru. Classic’te hata −5.',
          'Tap once per beat. Circle is safe. Avoid the cross. For extra points, tap the diamond when the line enters gold. Bank points before a miss. Classic misses cost 5.',
        ),
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 20, height: 1.6),
      ),
    ),
    button(t('Başla', 'Get started'), () {
      p.setBool('intro', true);
      go('home');
      startAds();
    }),
    TextButton(
      onPressed: () {
        p.setBool('tr', !tr);
        refresh();
      },
      child: Text(tr ? 'English' : 'Türkçe'),
    ),
  ]);
  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: ThemeData.dark().copyWith(
      scaffoldBackgroundColor: ink,
      colorScheme: ColorScheme.fromSeed(
        seedColor: accent,
        brightness: Brightness.dark,
      ),
    ),
    home: PopScope(
      canPop: page == 'home' || page == 'intro',
      onPopInvokedWithResult: (pop, _) {
        if (!pop) go('home');
      },
      child: Scaffold(
        body: Container(
          decoration: page == 'game'
              ? const BoxDecoration(color: ink)
              : BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment.topRight,
                    radius: 1.4,
                    colors: [accent.withValues(alpha: .11), ink],
                  ),
                ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 500),
                child: Column(
                  children: [
                    Expanded(
                      child: switch (page) {
                        'intro' => intro(),
                        'game' => RepaintBoundary(
                          child: ValueListenableBuilder<int>(
                            valueListenable: frame,
                            builder: (_, _, _) =>
                                run == null ? game() : arena(run!),
                          ),
                        ),
                        'draft' => draft(run!),
                        'classic' => classics(),
                        'settings' => settings(),
                        'result' => result(),
                        _ => home(),
                      },
                    ),
                    if (page == 'home' &&
                        MediaQuery.sizeOf(context).width -
                                MediaQuery.paddingOf(context).horizontal >=
                            320)
                      ads.footer(),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
