import 'play_updates.dart';
import "package:flutter/foundation.dart" show defaultTargetPlatform;
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'engine.dart';
import 'ads.dart';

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
  Color get accent => [mint, pink, gold][read('skin')];
  late Random rng;
  int seed = 0;
  final ads = BreakAds();
  late Ticker ticker;
  String page = 'home';
  Mode selected = Mode.rush;
  late Round r;
  List<Mode> queue = [];
  int ms = 0, total = 0, peak = 0, earned = 0, previous = 0, friend = 0;
  bool extended = false;
  int original = 0;
  bool success = true;
  int feedbackUntil = 0;
  String get day => DateTime.now().toIso8601String().substring(0, 10);
  Mode get daily =>
      Mode.values[DateTime.parse(day + 'T00:00:00Z').millisecondsSinceEpoch ~/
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
      ms = elapsed.inMilliseconds - 3000;
      if (ms >= 10000) {
        ticker.stop();
        finish();
      } else {
        setState(() {});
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
    extended = false;
    selected = m;
    if (challenge == 0) seed = Random().nextInt(1 << 30);
    rng = Random(seed);
    friend = challenge;
    total = peak = 0;
    queue = m == Mode.rush
        ? ((Mode.values.take(5).toList()..shuffle(rng)).take(3).toList())
        : [m];
    start();
  }

  void start() {
    r = Round(queue.removeAt(0), Random(seed + queue.length));
    ms = -3000;
    feedbackUntil = 0;
    go('game');
    ticker.start();
  }

  void sound(int n) {
    if (enabled('sound') && defaultTargetPlatform == TargetPlatform.android)
      native.invokeMethod<void>('tone', n);
    if (enabled('haptic')) HapticFeedback.lightImpact();
  }

  void hit(int v) {
    if (ms < 0 || !ticker.isActive) return;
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
    queue = [r.mode];
    start();
  }

  void finish() {
    total += r.score;
    peak = max(peak, r.peak);
    if (queue.isNotEmpty) {
      start();
      return;
    }
    if (extended) {
      earned = min(50, r.score ~/ 2);
      p.setInt('xp', xp + earned);
      go('result');
      return;
    }
    previous = read(best(selected));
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
  Widget row(List<Widget> w) =>
      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: w);
  Widget list(List<Widget> w) =>
      ListView(padding: const EdgeInsets.all(20), children: w);
  Widget home() => list([
    row([
      Expanded(
        child: Align(
          alignment: Alignment.centerLeft,
          child: label('10 SEC RUSH', 26),
        ),
      ),
      label('LV ${1 + xp ~/ 200}', 15, accent),
      IconButton(onPressed: () => go('settings'), icon: const Icon(Icons.tune)),
    ]),
    LinearProgressIndicator(
      value: xp % 200 / 200,
      color: accent,
      backgroundColor: Colors.white12,
    ),
    const SizedBox(height: 22),
    GestureDetector(
      onTap: () => play(Mode.rush),
      child: Container(
        height: 183,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(colors: [accent, blue]),
        ),
        child: Stack(
          children: [
            for (int i = 0; i < 4; i++)
              Positioned(
                right: -58 + i * 15,
                top: -56 + i * 15,
                child: Container(
                  width: 266 - i * 30,
                  height: 266 - i * 30,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: ink.withValues(alpha: .17),
                      width: 5,
                    ),
                  ),
                ),
              ),
            const Positioned(
              right: 2,
              top: 4,
              child: Icon(Icons.bolt_rounded, size: 150, color: ink),
            ),
            pad(
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  label(t('3 TUR  /  30 SN', '3 ROUNDS  /  30 S'), 13, ink),
                  label('RUSH', 48, ink),
                  const Spacer(),
                  Chip(
                    backgroundColor: ink,
                    label: label(t('BAŞLA  ›', 'PLAY  ›'), 15),
                  ),
                ],
              ),
              18,
            ),
          ],
        ),
      ),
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
          label(done ? '✓' : '+50 XP', 14, gold),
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
    if (r.mode == Mode.pulse)
      return tile(
        ms >= r.ready ? mint : pink,
        Center(
          child: ms >= r.ready
              ? const Icon(Icons.bolt, size: 150, color: mint)
              : label(t('Bekle…', 'Wait…'), 36, pink),
        ),
        () => hit(0),
      );
    if (r.mode == Mode.orbit)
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
                    duration: const Duration(milliseconds: 350),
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
                ? (success ? '✓' : '−5')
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
    pad(label('$xp XP  /  LV ${1 + xp ~/ 200}', 20, accent)),
    row([
      for (int i = 0; i < 3; i++)
        Expanded(
          child: pad(
            button(
              xp < i * 200
                  ? '${i * 200} XP'
                  : read('skin') == i
                  ? '✓'
                  : '●',
              () {
                if (xp >= i * 200) {
                  p.setInt('skin', i);
                  refresh();
                }
              },
              [mint, pink, gold][i],
            ),
            3,
          ),
        ),
    ]),
    for (final item in [
      (t('İlk puan', 'First points'), xp > 0),
      (t('5 seri', '5 combo'), read('peak') >= 5),
      ('Rush 150', read(best(Mode.rush)) >= 150),
    ])
      ListTile(
        leading: Icon(
          Icons.emoji_events,
          color: item.$2 ? gold : Colors.white24,
        ),
        title: Text(item.$1),
      ),
    label('Rush  •  ${read(best(Mode.rush))}', 18),
    if (p.containsKey('bestScore'))
      label(
        '1.x  •  ${read("bestScore")}  /  Σ ${read("totalScore")}',
        14,
        dim,
      ),
  ]);
  Widget result() => list([
    pad(label(name(selected), 25)),
    pad(
      Icon(
        Icons.emoji_events_rounded,
        size: 84,
        color: total > previous ? gold : accent,
      ),
    ),
    TweenAnimationBuilder<double>(
      duration: const Duration(milliseconds: 600),
      tween: Tween(begin: .4, end: 1.0),
      builder: (_, v, w) => Transform.scale(scale: v, child: w),
      child: label('$total', 90),
    ),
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
    const SizedBox(height: 24),
    if (!extended && friend == 0 && ads.available)
      pad(
        button(
          t('Reklam izle • +10 sn devam et', 'Watch ad • Continue for 10s'),
          () {
            final old = r;
            ads.watch(() {
              if (identical(r, old)) bonusRound();
            });
          },
          gold,
        ),
      ),
    button(t('Tekrar', 'Replay'), () => play(selected)),
    if (!extended && total > 0)
      pad(
        button(
          t('Arkadaşına ver', 'Pass to a friend'),
          () => play(selected, challenge: total),
          violet,
        ),
      ),
    TextButton.icon(
      icon: const Icon(Icons.share),
      onPressed: () {
        final s =
            '10 Sec Rush • ${name(selected)} • $total${extended ? " (+10s bonus)" : ""}';
        if (defaultTargetPlatform == TargetPlatform.android) {
          native.invokeMethod<void>('share', s);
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
          'Her tur 10 saniye. Geri sayımda ipucunu oku. Doğru seri bonus kazandırır. Hata 5 puan götürür. Rush için üç tur oyna.',
          'Each round lasts 10 seconds. Read the hint during countdown. Chain hits for bonus points. A miss costs 5 points. Rush combines three rounds.',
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
          decoration: BoxDecoration(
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
                        'game' => game(),
                        'settings' => settings(),
                        'result' => result(),
                        _ => home(),
                      },
                    ),
                    if (page == 'home') ads.footer(),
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
