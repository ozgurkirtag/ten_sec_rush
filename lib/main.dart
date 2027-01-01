import 'play_updates.dart';
import "package:flutter/foundation.dart" show defaultTargetPlatform, kIsWeb;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';
import 'ads.dart';
import 'dart:async';
import 'relax.dart';
part 'playfield.dart';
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
const en = ['Flash', 'Twins', 'Sum Up', 'Orbit', 'Echo', 'Shuffle'];
const tur = ['Şimşek', 'İkizler', 'Topla', 'Yörünge', 'Yankı', 'Karışık'];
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
  bool fast = false;
  int countdown = 3000;
  String recordKey = '', notice = '';
  late Wallet wallet;
  Tilt tilt = Tilt(1);
  Blocks get blocks => wallet.board ??= Blocks();
  int ballXp = 0;
  int lastTick = 0, fall = 0, song = 0, chime = 0, flash = 0, rolling = 0;
  Vec force = const Vec(0, 0), raw = const Vec(0, 0);
  bool touching = false,
      sensor = false,
      calibrated = false,
      practice = false,
      demo = false;
  StreamSubscription<dynamic>? readings;
  Timer? flush;
  String paused = '';
  int epoch = 0;
  Duration? origin;
  int get level => min(50, 1 + xp ~/ 200);
  bool get calm =>
      p.getBool('calm') ??
      WidgetsBinding
          .instance
          .platformDispatcher
          .accessibilityFeatures
          .disableAnimations;
  String get title => name(selected);
  int volume(String key) => p.getInt(key) ?? (key == 'music' ? 30 : 70);
  late Random rng;
  int seed = 0;
  final viewKey = GlobalKey<ScaffoldState>();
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
    wallet = restoreWallet();
    ticker = createTicker((elapsed) {
      if (page == 'blocks' || page == 'ball') {
        relaxTick(elapsed.inMilliseconds);
        return;
      }
      final prev = ms;
      ms = elapsed.inMilliseconds - countdown;
      origin =
          SchedulerBinding.instance.currentSystemFrameTimeStamp -
          elapsed +
          Duration(milliseconds: countdown);
      if (practice) {
        if (ms >= 10000) {
          r = Round(r.mode, Random(seed));
          ticker.stop();
          ticker.start();
          ms = 0;
        }
        frame.value++;
        return;
      }
      if (ms >= 10000) {
        ticker.stop();
        finish();
      } else if (ms < 0
          ? prev ~/ 1000 != ms ~/ 1000
          : prev < 0 ||
                r.mode == Mode.orbit ||
                prev ~/ 50 != ms ~/ 50 ||
                prev < r.ready && ms >= r.ready) {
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
    if (mounted) {
      ads.width = min(
        500,
        (MediaQueryData.fromView(View.of(context)).size.width).floor(),
      );
      ads.start(refresh, () => page == 'home');
    }
  }

  void refresh() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    readings?.cancel();
    flush?.cancel();
    if (flush != null) persist();
    ticker.dispose();
    frame.dispose();
    ads.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) return;
    if (page == 'blocks' || page == 'ball') {
      pauseRelax();
    } else if (page == 'game') {
      go('home');
    }
    persist();
  }

  void go(String s) {
    if (!mounted) return;
    epoch++;
    if (page == 'blocks' || page == 'ball') persist();
    if (page == 'ball') {
      readings?.cancel();
      readings = null;
      touching = false;
      force = const Vec(0, 0);
    }
    ticker.stop();
    practice = false;
    setState(() => page = s);
    if (s == 'home') ads.onHome();
  }

  void instruct(Mode mode, {int challenge = 0}) {
    if (challenge == 0) seed = Random().nextInt(1 << 30);
    selected = mode;
    friend = challenge;
    extended = false;
    rng = Random(seed);
    queue = mode == Mode.rush
        ? ((Mode.values.take(5).toList()..shuffle(rng)).take(3).toList())
        : [mode];
    total = peak = classicHits = classicErrors = 0;
    recordKey = best(mode);
    tutorial();
  }

  void tutorial() {
    go('guide');
    r = Round(queue.first, Random(seed + queue.length - 1));
    ms = countdown = 0;
    practice = true;
    demo = false;
    ticker.start();
  }

  void play(Mode m, {int challenge = 0}) {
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
    if (enabled('sound') &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.android) {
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
    if (page != 'game' && !practice || ms < 0 || !ticker.isActive) return;
    if (practice) {
      final ok = r.tap(v, ms);
      if (ok == true) {
        demo = true;
        sound(1);
        refresh();
      }
      r.score = r.mistakes = 0;
      return;
    }
    final ok = r.tap(v, ms);
    if (ok == null) return;
    success = ok;
    feedbackUntil = ms + 200;
    sound(ok ? 1 : 0);
    refresh();
  }

  void bonusRound({bool life = false}) {
    if (!mounted ||
        page != 'result' ||
        extended ||
        friend != 0 ||
        life && wallet.lives < 1)
      return;
    extended = true;
    original = total;
    queue = [r.mode];
    start();
    if (life && ticker.isActive) {
      wallet.spend();
      persist();
    }
  }

  void finish() {
    if (!extended) {
      classicHits += r.hits;
      classicErrors += r.mistakes;
    }
    total += r.score;
    peak = max(peak, r.peak);
    if (queue.isNotEmpty) {
      tutorial();
      return;
    }
    if (extended) {
      saveBonus();
      earned = min(50, r.score ~/ 2);
      reward(earned);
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
    if (classicHits >= 7 && classicErrors == 0) add('clean', 1);
    if (bonus) add('dailyWin', 1);
    if (total > 0) wallet.plays++;
    reward(earned, challenge: total > 0 ? 1 : 0);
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
      label(t('Meydan Okuma', 'Challenge'), 25),
      IconButton(onPressed: () => go('home'), icon: const Icon(Icons.close)),
    ]),
    button(
      t('Karışık • 3 × 10 sn', 'Shuffle • 3 × 10s'),
      () => instruct(Mode.rush),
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
      () => instruct(daily),
    ),
    friendButton(),
    row([
      Flexible(child: label(t('Tek tur', 'Quick play'), 23)),
      label('10 s', 16, dim),
    ]),
    const SizedBox(height: 12),
    GridView.count(
      crossAxisCount: 2,
      mainAxisExtent: 126,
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
            () => instruct(m),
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

  Widget game() => Padding(
    padding: const EdgeInsets.fromLTRB(14, 2, 14, 8),
    child: Column(
      children: [
        row([
          IconButton(
            onPressed: () => go('classic'),
            icon: const Icon(Icons.close),
          ),
          label(name(r.mode), 19),
          if (selected == Mode.rush && !extended)
            label('${3 - queue.length}/3'),
          label(
            '${(Round.left(max(ms, 0)) / 1000).toStringAsFixed(1)} s',
            19,
            mint,
          ),
          label('${total + r.score}', 22, gold),
        ]),
        LinearProgressIndicator(
          value: Round.left(max(ms, 0)) / 10000,
          color: ms > 7500 ? pink : accent,
          minHeight: 5,
        ),
        SizedBox(
          height: 36,
          child: Center(
            child: label(
              ms >= 0 && ms < feedbackUntil
                  ? (success ? '✓  ×${r.combo}' : '−5')
                  : hint,
              17,
              ms < feedbackUntil && !success ? pink : dim,
            ),
          ),
        ),
        Expanded(
          child: ms < 0
              ? Center(child: label('${(-ms / 1000).ceil()}', 116, accent))
              : board(),
        ),
      ],
    ),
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
    for (final k in ['tr', 'sound', 'musicOn', 'haptic'])
      SwitchListTile(
        title: Text(
          k == 'tr'
              ? 'Türkçe'
              : k == 'musicOn'
              ? t('Müzik', 'Music')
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
    SwitchListTile(
      title: Text(t("Hafif efektler", "Light effects")),
      value: p.getBool("light") ?? false,
      onChanged: (v) {
        p.setBool('light', v);
        refresh();
      },
    ),
    SwitchListTile(
      title: Text(t("Renk işaretleri", "Color markers")),
      value: p.getBool("marks") ?? false,
      onChanged: (v) {
        p.setBool('marks', v);
        refresh();
      },
    ),
    ...sensitivity(),
    if (ads.diagnostic.isNotEmpty)
      pad(Text(ads.status(tr), textAlign: TextAlign.center)),
    ...collection(),
    label('${name(Mode.rush)}  •  ${read(best(Mode.rush))}', 18),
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
    if (!extended && friend == 0) ...[
      if (wallet.lives > 0)
        button(
          t('♥ 1 can kullan • +10 sn', '♥ Use 1 life • +10s'),
          () => bonusRound(life: true),
          pink,
        ),
      adChoice(
        t('Reklam izle • +10 sn', 'Watch ad • +10s'),
        () => bonusRound(),
      ),
    ],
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
      canPop: page == 'home',
      onPopInvokedWithResult: (pop, _) {
        if (!pop) {
          if (page == 'blocks' || page == 'ball') {
            pauseRelax();
          } else {
            go('home');
          }
        }
      },
      child: Scaffold(
        key: viewKey,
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
                        'guide' => guide(),
                        'blockGuide' => relaxGuide(true),
                        'ballGuide' => relaxGuide(false),
                        'blocks' || 'ball' => playfield(),
                        'pause' => pauseMenu(),
                        'over' => blockOver(),
                        'endBall' => ballResult(),
                        'themes' => list([
                          top(t('Temalar', 'Themes')),
                          ...collection(),
                        ]),

                        'game' => RepaintBoundary(
                          child: ValueListenableBuilder<int>(
                            valueListenable: frame,
                            builder: (_, _, _) => game(),
                          ),
                        ),

                        'classic' => classics(),
                        'settings' => settings(),
                        'result' => result(),
                        _ => home(),
                      },
                    ),
                    if (BreakAds.active &&
                        MediaQuery.sizeOf(context).width >= 320)
                      SafeBanner(ads),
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
