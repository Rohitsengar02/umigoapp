import 'dart:async';
import 'dart:math';

import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show Gift;
import '../data/social_data.dart' show Creator, creators;
import '../safety/report_sheet.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/gift_bar.dart';
import '../widgets/pay_sheet.dart' show showPaySheet, showUmiSheet;
import '../widgets/gift_icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';

/// Connect: meet a random stranger on a short video call.
/// Finding a match -> 3 minute call (extend or go premium at 20s left) -> "Nice to meet you".
/// Matching is a demo on this phone until the backend pairs real people.

/// How long one stranger call lasts before it moves on by itself.
const kConnectCallSeconds = 180;

/// With this many seconds left the "time is ending" card offers more time.
const kConnectWarnSeconds = 20;

/// Extending a call adds this many seconds for [kConnectExtendCoins] coins.
const kConnectExtendSeconds = 120;
const kConnectExtendCoins = 20;

/// Connect+ (no time limit), per month.
const kConnectPlusCoins = 499;
const kConnectPlusKey = 'connect-plus';

/// Who Connect should match with (filter on the finding screen).
String connectMatchWith = 'Everyone';

final _rng = Random();
final _seen = <String>[];

/// Demo people with a clear face photo (group and scenery shots don't read as a video call).
const _facePhotos = {'priya', 'kabir', 'zara', 'meera', 'sana', 'rahul'};
List<Creator> get _people => creators.where((c) => _facePhotos.any((f) => c.img.endsWith('/$f.jpg'))).toList();

/// Picks the next stranger, avoiding the last few people and anyone blocked.
Creator _nextStranger() {
  final all = _people.isEmpty ? creators : _people;
  final open = all.where((c) => !AppState.I.isBlocked(c.id)).toList();
  final fresh = open.where((c) => !_seen.contains(c.id)).toList();
  final list = fresh.isNotEmpty ? fresh : (open.isNotEmpty ? open : all);
  final c = list[_rng.nextInt(list.length)];
  _seen.add(c.id);
  if (_seen.length > 3) _seen.removeAt(0);
  return c;
}

/// Opens the Connect flow from Home.
void openConnect(BuildContext context) => Navigator.push(context, umiRoute((_) => const ConnectFindScreen()));

void _replace(BuildContext context, Widget screen) => Navigator.pushReplacement(context, umiRoute((_) => screen));

// ---------------------------------------------------------------------------
// 1. Finding a match
// ---------------------------------------------------------------------------

class ConnectFindScreen extends StatefulWidget {
  const ConnectFindScreen({super.key});
  @override
  State<ConnectFindScreen> createState() => _ConnectFindScreenState();
}

class _ConnectFindScreenState extends State<ConnectFindScreen> with TickerProviderStateMixin {
  late final AnimationController pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat();
  late final AnimationController orbit = AnimationController(vsync: this, duration: const Duration(seconds: 14))..repeat();
  Timer? match;

  @override
  void initState() {
    super.initState();
    _search();
  }

  void _search() {
    match?.cancel();
    match = Timer(Duration(milliseconds: 2600 + _rng.nextInt(1600)), () {
      if (mounted) _replace(context, ConnectCallScreen(stranger: _nextStranger()));
    });
  }

  @override
  void dispose() {
    match?.cancel();
    pulse.dispose();
    orbit.dispose();
    super.dispose();
  }

  void _filters() => showModalBottomSheet(
    context: context,
    builder: (c) => StatefulBuilder(
      builder: (c, set) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Match with', style: ds(22)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: [
                  for (final o in const ['Everyone', 'Women', 'Men'])
                    ChoiceChipX(
                      o,
                      on: connectMatchWith == o,
                      onTap: () {
                        set(() => connectMatchWith = o);
                        setState(() {});
                      },
                    ),
                ],
              ),
              const SizedBox(height: 18),
              PrimaryButton('Done', height: 50, onTap: () => Navigator.pop(c)),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final still = reduceMotion(context);
    final faces = (_people.length >= 4 ? _people : creators).take(4).toList();
    return Scaffold(
      backgroundColor: UC.bg,
      body: SafeArea(
        child: Column(
          children: [
            SizedBox(
              height: 52,
              child: Row(
                children: [
                  IconButton(
                    tooltip: 'Back',
                    icon: Icon(Icons.arrow_back_ios_new_rounded, color: UC.ink, size: 20),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Expanded(
                    child: Text(
                      'Connect',
                      textAlign: TextAlign.center,
                      style: ts(18, w: FontWeight.w800, c: UC.ink),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Match filters',
                    icon: Icon(Icons.tune_rounded, color: UC.ink, size: 22),
                    onPressed: _filters,
                  ),
                ],
              ),
            ),
            Expanded(
              child: LayoutBuilder(
                builder: (_, box) {
                  final s = min(box.maxWidth, box.maxHeight * .62).clamp(240.0, 380.0);
                  return Column(
                    children: [
                      const Spacer(),
                      SizedBox(
                        width: s,
                        height: s,
                        child: AnimatedBuilder(
                          animation: Listenable.merge([pulse, orbit]),
                          builder: (_, _) => Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.center,
                            children: [
                              // soft rings breathing out from the centre
                              for (var i = 0; i < 3; i++) _ring(s, still ? i / 3 : (pulse.value + i / 3) % 1),
                              Container(
                                width: s * .54,
                                height: s * .54,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: UC.primary.withValues(alpha: UC.dark ? .16 : .08),
                                ),
                              ),
                              Container(
                                width: s * .38,
                                height: s * .38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: UC.primary.withValues(alpha: UC.dark ? .22 : .12),
                                ),
                              ),
                              ShuffleOrb(size: s * .26, breathe: !still),
                              // faces drifting round the rings
                              for (final (i, c) in faces.indexed) _face(s, c, i, still ? 0 : orbit.value),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text('Finding a match…', style: ds(26, c: UC.ink)),
                      const SizedBox(height: 8),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 40),
                        child: Text(
                          connectMatchWith == 'Everyone'
                              ? 'Connecting you with a new person\ninstantly and safely.'
                              : 'Looking for ${connectMatchWith.toLowerCase()} to talk to,\ninstantly and safely.',
                          textAlign: TextAlign.center,
                          style: ts(14.5, w: FontWeight.w500, c: UC.muted, h: 1.4),
                        ),
                      ),
                      const Spacer(),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(48, 0, 48, 28),
                        child: Pressable(
                          label: 'Cancel',
                          onTap: () => Navigator.pop(context),
                          child: Container(
                            height: 52,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: UC.primary, width: 1.6),
                            ),
                            child: Text(
                              'Cancel',
                              style: ts(16, w: FontWeight.w800, c: UC.ink),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _ring(double s, double t) {
    final d = s * (.4 + .6 * t);
    return IgnorePointer(
      child: Container(
        width: d,
        height: d,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: UC.primary.withValues(alpha: (1 - t) * (UC.dark ? .14 : .08)),
          border: Border.all(color: UC.primary.withValues(alpha: (1 - t) * .25), width: 1),
        ),
      ),
    );
  }

  Widget _face(double s, Creator c, int i, double t) {
    final r = s * .4;
    final a = -pi * .78 + i * pi / 2 + t * 2 * pi;
    final size = s * (i.isEven ? .25 : .22);
    return Positioned(
      left: s / 2 + cos(a) * r - size / 2,
      top: s / 2 + sin(a) * r - size / 2,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              boxShadow: [BoxShadow(color: UC.primary.withValues(alpha: .25), blurRadius: 16, offset: const Offset(0, 6))],
            ),
            child: Avatar(img: c.img, size: size, border: UC.card, borderW: 3),
          ),
          Positioned(
            right: size * .04,
            bottom: size * .04,
            child: Container(
              width: size * .17,
              height: size * .17,
              decoration: BoxDecoration(
                color: UC.green,
                shape: BoxShape.circle,
                border: Border.all(color: UC.card, width: 2),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Gradient disc with the shuffle arrows and a soft halo that breathes in and out.
/// Used on the Home Connect banner and in the middle of the finding screen.
class ShuffleOrb extends StatefulWidget {
  final double size;
  final bool breathe;

  /// true on top of the gradient banner: a white halo instead of a rose one.
  final bool onBrand;
  const ShuffleOrb({super.key, this.size = 40, this.breathe = true, this.onBrand = false});
  @override
  State<ShuffleOrb> createState() => _ShuffleOrbState();
}

class _ShuffleOrbState extends State<ShuffleOrb> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900));

  @override
  void initState() {
    super.initState();
    if (widget.breathe) c.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(ShuffleOrb old) {
    super.didUpdateWidget(old);
    if (widget.breathe && !c.isAnimating) c.repeat(reverse: true);
    if (!widget.breathe) c.stop();
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.size;
    final still = reduceMotion(context) || !widget.breathe;
    return SizedBox(
      width: s,
      height: s,
      child: AnimatedBuilder(
        animation: c,
        builder: (_, _) {
          final t = still ? .5 : Curves.easeInOut.transform(c.value);
          final halo = widget.onBrand ? Colors.white : UC.primary;
          // the disc gently shifts between rose and coral while the halo swells
          // on the banner the disc is a brighter pink-to-orange so it reads as its own button
          final from = widget.onBrand ? Color.lerp(const Color(0xFFFF3D84), const Color(0xFFFF4F7B), t)! : Color.lerp(const Color(0xFFE0507A), UC.primary, t)!;
          final to = widget.onBrand ? Color.lerp(const Color(0xFFFF8A4C), const Color(0xFFFF7A52), t)! : Color.lerp(UC.accent, const Color(0xFFF07A6A), t)!;
          return Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Transform.scale(
                scale: 1.08 + .32 * t,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: halo.withValues(alpha: (widget.onBrand ? .30 : .20) * (1.15 - t)),
                  ),
                ),
              ),
              Transform.scale(
                scale: .98 + .04 * t,
                child: Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [from, to]),
                    border: widget.onBrand ? Border.all(color: Colors.white.withValues(alpha: .55), width: 1.2) : null,
                    boxShadow: [
                      BoxShadow(
                        color: UC.primary.withValues(alpha: .18 + .17 * t),
                        blurRadius: s * .35,
                        offset: Offset(0, s * .08),
                      ),
                    ],
                  ),
                  alignment: Alignment.center,
                  child: SizedBox(
                    width: s * .52,
                    height: s * .52,
                    child: CustomPaint(painter: widget.onBrand ? const TwoHeartsPainter() : const CurvedShufflePainter(Colors.white)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Two outlined hearts, the front one overlapping the back one down to the right.
/// Used on the Home Connect banner.
class TwoHeartsPainter extends CustomPainter {
  const TwoHeartsPainter();

  /// A heart with soft lobes and a rounded tip, filling [r].
  static Path _heart(Rect r) {
    double x(double v) => r.left + r.width * v;
    double y(double v) => r.top + r.height * v;
    return Path()
      ..moveTo(x(.5), y(.2))
      ..cubicTo(x(.42), y(.06), x(.33), y(0), x(.24), y(0))
      ..cubicTo(x(.1), y(0), x(0), y(.13), x(0), y(.31))
      ..cubicTo(x(0), y(.58), x(.22), y(.78), x(.5), y(1))
      ..cubicTo(x(.78), y(.78), x(1), y(.58), x(1), y(.31))
      ..cubicTo(x(1), y(.13), x(.9), y(0), x(.76), y(0))
      ..cubicTo(x(.67), y(0), x(.58), y(.06), x(.5), y(.2))
      ..close();
  }

  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final line = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .09
      ..strokeJoin = StrokeJoin.round;
    final back = _heart(Rect.fromLTWH(w * .045, h * .11, w * .62, h * .57));
    final front = _heart(Rect.fromLTWH(w * .335, h * .32, w * .62, h * .57));
    // the back heart stops where the front one covers it
    c.save();
    c.clipPath(
      Path()
        ..fillType = PathFillType.evenOdd
        ..addRect(Rect.fromLTWH(-w, -h, w * 3, h * 3))
        ..addPath(front, Offset.zero),
    );
    c.drawPath(back, line..color = Colors.white);
    c.restore();
    c.drawPath(front, line..color = Colors.white);
  }

  @override
  bool shouldRepaint(TwoHeartsPainter o) => false;
}

/// Shuffle arrows drawn as two soft S-curves that cross in the middle,
/// each ending in an open arrowhead on the right.
class CurvedShufflePainter extends CustomPainter {
  final Color color;
  const CurvedShufflePainter(this.color);
  @override
  void paint(Canvas c, Size s) {
    final w = s.width, h = s.height;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = w * .1
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final top = h * .3, bot = h * .7, x0 = w * .1, x1 = w * .84;
    // top-left, curving down to bottom-right
    c.drawPath(
      Path()
        ..moveTo(x0, top)
        ..lineTo(w * .26, top)
        ..cubicTo(w * .48, top, w * .5, bot, w * .72, bot)
        ..lineTo(x1, bot),
      p,
    );
    // bottom-left, curving up to top-right
    c.drawPath(
      Path()
        ..moveTo(x0, bot)
        ..lineTo(w * .26, bot)
        ..cubicTo(w * .48, bot, w * .5, top, w * .72, top)
        ..lineTo(x1, top),
      p,
    );
    final a = w * .13;
    for (final y in [top, bot]) {
      c.drawPath(
        Path()
          ..moveTo(x1 - a, y - a)
          ..lineTo(x1 + w * .02, y)
          ..lineTo(x1 - a, y + a),
        p,
      );
    }
  }

  @override
  bool shouldRepaint(CurvedShufflePainter o) => o.color != color;
}

// ---------------------------------------------------------------------------
// 2. Stranger call (3 minutes, extendable)
// ---------------------------------------------------------------------------

class _Line {
  final bool mine;
  final String text;
  const _Line(this.mine, this.text);
}

class ConnectCallScreen extends StatefulWidget {
  final Creator stranger;
  const ConnectCallScreen({super.key, required this.stranger});
  @override
  State<ConnectCallScreen> createState() => _ConnectCallScreenState();
}

class _ConnectCallScreenState extends State<ConnectCallScreen> with TickerProviderStateMixin {
  /// Seconds this call may last; each extension adds [kConnectExtendSeconds].
  int total = kConnectCallSeconds;
  late final AnimationController clock =
      AnimationController(
          vsync: this,
          duration: const Duration(seconds: kConnectCallSeconds),
        )
        ..addListener(_tick)
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _end();
        });
  late final AnimationController drift = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat(reverse: true);
  LocalVideoTrack? cam;
  bool mic = true, video = true, speaker = true, full = false, ended = false;

  /// The message bar always shows; while it is focused the gift and end call buttons step aside.
  late final FocusNode msgFocus = FocusNode()
    ..addListener(() {
      if (mounted) setState(() {});
    });
  bool get chatOpen => msgFocus.hasFocus;

  /// The "time is ending" card is showing / was closed for this stretch of time.
  bool ending = false, endingClosed = false;
  final lines = <_Line>[];
  final draft = TextEditingController();

  Creator get s => widget.stranger;
  bool get plus => AppState.I.isUnlocked(kConnectPlusKey) || AppState.I.isPremium;
  int get left => (total * (1 - clock.value)).ceil();

  @override
  void initState() {
    super.initState();
    if (!plus) clock.forward();
    _openCamera();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted && !ended) setState(() => lines.add(_Line(false, 'Hey! 👋 ${_hello[_rng.nextInt(_hello.length)]}')));
    });
  }

  static const _hello = ['Where are you from?', 'How’s your day going?', 'Nice to meet you!', 'What are you up to?'];

  void _tick() {
    if (!ending && !endingClosed && !ended && left <= kConnectWarnSeconds) {
      setState(() {
        ending = true;
      });
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  Future<void> _openCamera() async {
    try {
      final t = await LocalVideoTrack.createCameraTrack(const CameraCaptureOptions(cameraPosition: CameraPosition.front));
      if (!mounted || ended) {
        await t.stop();
        return;
      }
      setState(() => cam = t);
    } catch (_) {
      // no camera (or denied): the "You" tile shows your photo instead
    }
  }

  @override
  void dispose() {
    clock.dispose();
    drift.dispose();
    draft.dispose();
    msgFocus.dispose();
    cam?.stop();
    super.dispose();
  }

  void _stopCall() {
    ended = true;
    clock.stop();
    cam?.stop();
    cam = null;
  }

  int get _talked => (total * clock.value).round();
  final _started = DateTime.now();

  void _end() {
    if (ended || !mounted) return;
    final secs = plus ? DateTime.now().difference(_started).inSeconds : _talked;
    _stopCall();
    _replace(context, ConnectDoneScreen(stranger: s, seconds: secs));
  }

  void _next() {
    if (ended) return;
    _stopCall();
    _replace(context, const ConnectFindScreen());
  }

  /// Adds time to the call for coins (two minutes for [kConnectExtendCoins] by default).
  void _extend({int seconds = kConnectExtendSeconds, int coins = kConnectExtendCoins}) {
    if (!AppState.I.spend(coins)) {
      toast(context, 'You need $coins coins for that');
      Navigator.pushNamed(context, '/coins');
      return;
    }
    _addTime(seconds);
    toast(context, '+${seconds ~/ 60} minutes with ${s.name.split(' ').first}');
  }

  void _addTime(int seconds) {
    final gone = clock.value * total;
    total += seconds;
    clock.duration = Duration(seconds: total);
    clock.value = gone / total;
    clock.forward();
    setState(() {
      ending = false;
      endingClosed = false;
    });
  }

  /// Asks the other person to add the time instead. The demo stranger says yes once.
  bool asked = false;
  void _askForTime() {
    if (asked) return;
    asked = true;
    setState(() => lines.add(const _Line(true, 'asked for 2 more minutes ⏱️')));
    toast(context, 'Request sent');
    Future.delayed(const Duration(milliseconds: 2500), () {
      if (!mounted || ended) return;
      lines.add(const _Line(false, 'Sure! Added 2 minutes 😊'));
      _addTime(kConnectExtendSeconds);
    });
  }

  /// Connect+: no time limit on calls.
  Future<void> _premium() async {
    final ok = await showPaySheet(
      context,
      title: 'Connect+',
      sub: 'Talk as long as you like with everyone you meet.',
      price: kConnectPlusCoins,
      period: 'month',
      icon: Icons.workspace_premium_rounded,
      cta: 'Go Premium',
      perks: const ['Unlimited call time', 'Match filters', 'Premium badge on Connect', 'No ads'],
      pay: () => AppState.I.unlock(kConnectPlusKey, kConnectPlusCoins),
    );
    if (!mounted || ended) return;
    if (ok || plus) {
      clock.stop();
      setState(() => ending = false);
      toast(context, 'Connect+ is on. No time limit.');
    }
  }

  Future<void> _toggleVideo() async {
    setState(() => video = !video);
    try {
      video ? await cam?.unmute() : await cam?.mute();
    } catch (_) {}
  }

  void _send() {
    final t = draft.text.trim();
    if (t.isEmpty) return;
    draft.clear();
    setState(() => lines.add(_Line(true, t)));
    Future.delayed(Duration(milliseconds: 1200 + _rng.nextInt(1200)), () {
      if (mounted && !ended) setState(() => lines.add(const _Line(false, 'Haha nice 😄')));
    });
  }

  bool giftsOpen = false;

  bool _sendGift(Gift g) {
    if (!AppState.I.spend(g.price)) {
      toast(context, 'Not enough coins for ${g.name}');
      return false;
    }
    setState(() => lines.add(_Line(true, 'sent a ${g.name} 🎁')));
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final kb = keyboardInset(context);
    // hanging up or going back ends the call on Nice to meet you
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _end();
      },
      child: Scaffold(
        backgroundColor: UC.dark ? UC.bg : Colors.white,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // the keyboard pushes both videos up, so the message box stays right above it
            AnimatedPadding(
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOut,
              padding: EdgeInsets.fromLTRB(8, pad.top + 6, 8, kb > 0 ? kb + 6 : max(pad.bottom, 8) + 4),
              child: Column(
                children: [
                  Expanded(child: _strangerTile()),
                  if (!full) ...[const SizedBox(height: 6), Expanded(child: _meTile())],
                ],
              ),
            ),
            if (ending) Positioned.fill(child: _endingCard()),
          ],
        ),
      ),
    );
  }

  Widget _tile({required Widget child, required String tag, Widget? lead, List<Widget> actions = const []}) => ClipRRect(
    borderRadius: BorderRadius.circular(22),
    child: Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: UC.night, child: child),
        // soft shade so the chips stay readable on bright video
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment(0, -.4), colors: [Color(0x55000000), Color(0x00000000)]),
            ),
          ),
        ),
        Positioned(
          left: 12,
          top: 12,
          child: Container(
            padding: const EdgeInsets.fromLTRB(9, 5, 11, 5),
            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .38), borderRadius: BorderRadius.circular(99)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                ?lead,
                if (lead != null) const SizedBox(width: 6),
                Text(tag, style: ts(13, c: Colors.white)),
              ],
            ),
          ),
        ),
        Positioned(right: 10, top: 10, child: Row(children: actions)),
      ],
    ),
  );

  Widget _round(IconData i, String label, VoidCallback onTap, {bool on = true, double size = 34}) => Padding(
    padding: const EdgeInsets.only(left: 6),
    child: Pressable(
      label: label,
      onTap: onTap,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: on ? Colors.black.withValues(alpha: .38) : Colors.white,
          border: Border.all(color: Colors.white.withValues(alpha: .5), width: 1.2),
        ),
        child: Icon(i, color: on ? Colors.white : UC.night, size: size * .52),
      ),
    ),
  );

  /// Tiny see-through time chip on the side of the stranger's video.
  Widget _timeChip() => AnimatedBuilder(
    animation: clock,
    builder: (_, _) {
      final l = plus ? 0 : left;
      final low = !plus && l <= kConnectWarnSeconds;
      final text = plus ? '∞' : '${l ~/ 60}:${(l % 60).toString().padLeft(2, '0')}';
      return Semantics(
        label: plus ? 'No time limit' : '${l ~/ 60} minutes ${l % 60} seconds left',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .22), borderRadius: BorderRadius.circular(99)),
          child: Text(
            text,
            style: ts(11, w: FontWeight.w700, c: low ? const Color(0xFFFFB3C6) : Colors.white.withValues(alpha: .9)),
          ),
        ),
      );
    },
  );

  Widget _chatLines() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      for (final l in lines.skip(max(0, lines.length - (chatOpen ? 2 : 4))))
        Container(
          margin: const EdgeInsets.only(top: 5),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(color: Colors.black.withValues(alpha: .42), borderRadius: BorderRadius.circular(14)),
          child: Text.rich(
            TextSpan(
              children: [
                TextSpan(
                  text: l.mine ? 'You  ' : 'Stranger  ',
                  style: ts(12, c: l.mine ? UC.accent : const Color(0xFFFFB3C6)),
                ),
                TextSpan(
                  text: l.text,
                  style: ts(13, w: FontWeight.w600, c: Colors.white),
                ),
              ],
            ),
          ),
        ),
    ],
  );

  Widget _strangerTile() => _tile(
    tag: 'Stranger',
    lead: Container(
      width: 9,
      height: 9,
      decoration: const BoxDecoration(color: UC.green, shape: BoxShape.circle),
    ),
    actions: [
      _round(Icons.info_outline_rounded, 'Report', () => showContentReport(context, kind: 'user', userId: s.id, userName: 'this stranger', onBlocked: _next)),
      _round(full ? Icons.fullscreen_exit_rounded : Icons.fullscreen_rounded, full ? 'Exit full screen' : 'Full screen', () => setState(() => full = !full)),
    ],
    child: Stack(
      fit: StackFit.expand,
      children: [
        // demo stranger: their photo with a slow drift, standing in for remote video
        AnimatedBuilder(
          animation: drift,
          builder: (_, child) => Transform.scale(scale: 1.04 + drift.value * .05, alignment: const Alignment(0, -.3), child: child),
          child: Image.asset(s.img, fit: BoxFit.cover),
        ),
        // time left, small on the right side under the top buttons
        Positioned(right: 12, top: 54, child: _timeChip()),
        // chat lines float over the stranger
        if (lines.isNotEmpty && !full) Positioned(left: 10, right: 60, bottom: 10, child: _chatLines()),
        // in full screen your own tile is hidden, so the controls move onto the stranger
        if (full) ...[
          if (lines.isNotEmpty) Positioned(left: 10, right: 60, bottom: (giftsOpen ? 146 : 66), child: _chatLines()),
          Positioned(left: 10, right: 10, bottom: 10, child: _overlayControls()),
        ],
      ],
    ),
  );

  Widget _meTile() => _tile(
    tag: 'You',
    lead: const Text('🇮🇳', style: TextStyle(fontSize: 13)),
    // mic, camera and speaker sit small at the top, leaving the bottom for the message bar
    actions: [
      _round(mic ? Icons.mic_none_rounded : Icons.mic_off_rounded, mic ? 'Mute' : 'Unmute', () => setState(() => mic = !mic), on: mic),
      _round(video ? Icons.videocam_rounded : Icons.videocam_off_rounded, video ? 'Camera off' : 'Camera on', _toggleVideo, on: video),
      _round(
        speaker ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        speaker ? 'Speaker off' : 'Speaker on',
        () => setState(() => speaker = !speaker),
        on: speaker,
      ),
    ],
    child: Stack(
      fit: StackFit.expand,
      children: [
        if (cam != null && video)
          VideoTrackRenderer(cam!, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.mirror)
        else if (video)
          Image.asset('assets/img/me.jpg', fit: BoxFit.cover)
        else
          Center(
            child: Avatar(img: 'assets/img/me.jpg', size: 86, border: Colors.white24, borderW: 3),
          ),
        // on your own video: add time, message, gift and end call in one see-through row
        Positioned(left: 10, right: 10, bottom: 10, child: _overlayControls()),
      ],
    ),
  );

  Widget _overlayControls() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      if (giftsOpen && !chatOpen) ...[GiftCarouselBar(onSend: _sendGift), const SizedBox(height: 6)],
      _bottomBar(),
    ],
  );

  /// See-through dark glass, so the video stays visible behind the controls.
  static final _glass = Colors.black.withValues(alpha: .30);
  static final _glassEdge = Border.all(color: Colors.white.withValues(alpha: .45), width: 1.2);

  /// Add time · message · gift · end call. While typing, only add time and the message box show.
  Widget _bottomBar() => Row(
    children: [
      _barButton('Add more time', _addTimeSheet, const Icon(Icons.add_rounded, color: Colors.white, size: 26), gradient: UC.brandGradient),
      const SizedBox(width: 6),
      Expanded(child: _messageBox()),
      if (!chatOpen) ...[
        const SizedBox(width: 6),
        _barButton(giftsOpen ? 'Hide gifts' : 'Gifts', () => setState(() => giftsOpen = !giftsOpen), const GiftIcon('giftbox', size: 23)),
        const SizedBox(width: 6),
        Pressable(
          label: 'End call',
          onTap: _end,
          child: Container(
            width: 56,
            height: 44,
            decoration: BoxDecoration(
              color: UC.red.withValues(alpha: .38),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: UC.red.withValues(alpha: .8), width: 1.2),
            ),
            child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 24),
          ),
        ),
      ],
    ],
  );

  Widget _barButton(String label, VoidCallback onTap, Widget icon, {Gradient? gradient}) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: gradient == null ? _glass : null,
        gradient: gradient,
        shape: BoxShape.circle,
        border: gradient == null ? _glassEdge : null,
      ),
      child: icon,
    ),
  );

  /// Buy more minutes with this person: (minutes, coins).
  static const _timePacks = [(5, kConnectExtendCoins * 2 + 5), (10, kConnectExtendCoins * 4 + 10), (20, kConnectExtendCoins * 8 + 15)];

  void _addTimeSheet() {
    FocusManager.instance.primaryFocus?.unfocus();
    showUmiSheet(
      context,
      (ctx) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('More time with ${s.name.split(' ').first}', style: ts(20, w: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(
              plus ? 'You have Connect+, so this call has no time limit.' : 'Pick how long to add. Diamonds are spent once, right away.',
              style: ts(13, w: FontWeight.w500, c: UC.muted, h: 1.35),
            ),
            const SizedBox(height: 14),
            if (!plus)
              for (final (mins, coins) in _timePacks)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Pressable(
                    label: 'Add $mins minutes for $coins diamonds',
                    onTap: () {
                      Navigator.pop(ctx);
                      _extend(seconds: mins * 60, coins: coins);
                    },
                    child: Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: UC.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: UC.line),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.timer_outlined, color: UC.primary, size: 24),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('+$mins minutes', style: ts(16, w: FontWeight.w800)),
                                Text(
                                  'Spends $coins diamonds',
                                  style: ts(12, w: FontWeight.w500, c: UC.muted),
                                ),
                              ],
                            ),
                          ),
                          const CoinDot(size: 16),
                          const SizedBox(width: 5),
                          Text(
                            '$coins',
                            style: ts(15, w: FontWeight.w800, c: UC.coinText),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            if (!plus)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Pressable(
                  label: 'Ask them to add 2 minutes',
                  onTap: () {
                    Navigator.pop(ctx);
                    asked ? toast(context, 'You already asked in this call') : _askForTime();
                  },
                  child: Container(
                    height: 52,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: UC.soft, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        const Icon(Icons.front_hand_outlined, color: UC.primary, size: 21),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text('Request 2 minutes from ${s.name.split(' ').first}', style: ts(14.5, w: FontWeight.w800)),
                        ),
                        Text(
                          asked ? 'Asked' : 'Free',
                          style: ts(13, w: FontWeight.w800, c: UC.primary),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            Row(
              children: [
                const CoinDot(size: 14),
                const SizedBox(width: 5),
                Text(
                  'You have ${AppState.I.coins} diamonds',
                  style: ts(13, w: FontWeight.w600, c: UC.muted),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _messageBox() => Container(
    height: 44,
    padding: EdgeInsets.only(left: 16, right: chatOpen ? 4 : 12),
    decoration: BoxDecoration(color: _glass, borderRadius: BorderRadius.circular(16), border: _glassEdge),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: draft,
            focusNode: msgFocus,
            textInputAction: TextInputAction.send,
            onEditingComplete: () {}, // keep the keyboard open for the next message
            onSubmitted: (_) => _send(),
            style: ts(14.5, w: FontWeight.w600, c: Colors.white),
            cursorColor: Colors.white,
            decoration: InputDecoration(
              hintText: 'Say hi…',
              hintStyle: ts(14.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .85)),
            ),
          ),
        ),
        // Phone browsers drop the focus as soon as a finger lands outside the text box. That
        // used to remove this button before the finger lifted, so nothing was sent. The tap
        // region makes the button count as part of the text box.
        if (chatOpen)
          TextFieldTapRegion(
            child: Pressable(
              label: 'Send',
              onTap: _send,
              child: Container(
                width: 34,
                height: 34,
                decoration: const BoxDecoration(shape: BoxShape.circle, color: UC.primary),
                child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 19),
              ),
            ),
          ),
      ],
    ),
  );

  /// Shown with 20 seconds left: go premium, extend two minutes for coins, or end.
  Widget _endingCard() => Material(
    color: Colors.black.withValues(alpha: .45),
    child: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 22),
            padding: const EdgeInsets.fromLTRB(22, 12, 22, 16),
            constraints: const BoxConstraints(maxWidth: 380),
            decoration: BoxDecoration(color: const Color(0xFF2A2024), borderRadius: BorderRadius.circular(30)),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Close',
                    icon: const Icon(Icons.close_rounded, color: Colors.white, size: 24),
                    onPressed: () => setState(() {
                      ending = false;
                      endingClosed = true;
                    }),
                  ),
                ),
                AnimatedBuilder(
                  animation: clock,
                  builder: (_, _) {
                    final l = left.clamp(0, kConnectWarnSeconds);
                    return SizedBox(
                      width: 150,
                      height: 150,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          CustomPaint(painter: _RingPainter(l / kConnectWarnSeconds)),
                          Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Semantics(
                                label: '$l seconds left',
                                child: Text('00:${l.toString().padLeft(2, '0')}', style: ds(34, c: Colors.white)),
                              ),
                              Text(
                                'Left',
                                style: ts(14, w: FontWeight.w600, c: Colors.white.withValues(alpha: .8)),
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),
                Text(
                  'Enjoying the conversation?',
                  textAlign: TextAlign.center,
                  style: ts(18, w: FontWeight.w800, c: Colors.white),
                ),
                const SizedBox(height: 6),
                Text(
                  'Continue with this person.',
                  textAlign: TextAlign.center,
                  style: ts(14, w: FontWeight.w500, c: Colors.white.withValues(alpha: .8)),
                ),
                const SizedBox(height: 20),
                Pressable(
                  label: 'Go Premium',
                  onTap: _premium,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(gradient: UC.brandGradient, borderRadius: BorderRadius.circular(18)),
                    child: Row(
                      children: [
                        const Icon(Icons.workspace_premium_rounded, color: Color(0xFFFFD36B), size: 32),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Go Premium',
                                style: ts(16.5, w: FontWeight.w800, c: Colors.white),
                              ),
                              Text(
                                'Unlimited time & more.',
                                style: ts(12.5, w: FontWeight.w500, c: Colors.white.withValues(alpha: .9)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Pressable(
                  label: 'Extend 2 minutes for $kConnectExtendCoins coins',
                  onTap: _extend,
                  child: Container(
                    constraints: const BoxConstraints(minHeight: 62),
                    padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: UC.primary, width: 2),
                    ),
                    child: Row(
                      children: [
                        const CoinDot(size: 30),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Extend +2 Minutes',
                                style: ts(16, w: FontWeight.w800, c: UC.night),
                              ),
                              Row(
                                children: [
                                  const CoinDot(size: 13),
                                  const SizedBox(width: 4),
                                  Text(
                                    '$kConnectExtendCoins Coins',
                                    style: ts(13, w: FontWeight.w700, c: UC.primary),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  onPressed: _end,
                  child: Text(
                    'End Conversation',
                    style: ts(14.5, w: FontWeight.w600, c: Colors.white),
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

/// Countdown ring for the time-ending card: a faint track with a rose-to-coral arc.
class _RingPainter extends CustomPainter {
  final double v;
  const _RingPainter(this.v);
  @override
  void paint(Canvas c, Size s) {
    final r = Rect.fromLTWH(6, 6, s.width - 12, s.height - 12);
    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..color = Colors.white.withValues(alpha: .12);
    c.drawArc(r, 0, 2 * pi, false, track);
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..shader = const SweepGradient(colors: [UC.primary, UC.accent, UC.primary], transform: GradientRotation(-pi / 2)).createShader(r);
    c.drawArc(r, -pi / 2, 2 * pi * v.clamp(0, 1), false, arc);
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v;
}

// ---------------------------------------------------------------------------
// 3. Nice to meet you
// ---------------------------------------------------------------------------

class ConnectDoneScreen extends StatefulWidget {
  final Creator stranger;
  final int seconds;
  const ConnectDoneScreen({super.key, required this.stranger, this.seconds = 0});
  @override
  State<ConnectDoneScreen> createState() => _ConnectDoneScreenState();
}

class _ConnectDoneScreenState extends State<ConnectDoneScreen> with SingleTickerProviderStateMixin {
  late final AnimationController pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  final st = AppState.I;
  Creator get s => widget.stranger;

  @override
  void initState() {
    super.initState();
    st.addListener(_changed);
  }

  void _changed() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    st.removeListener(_changed);
    pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final following = st.isFollowing(s.id), fav = st.favHosts.contains(s.id);
    final first = s.name.split(' ').first;
    return Scaffold(
      backgroundColor: UC.bg,
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconButton(
                tooltip: 'Back to Home',
                icon: Icon(Icons.arrow_back_ios_new_rounded, color: UC.ink, size: 20),
                onPressed: () => Navigator.pop(context),
              ),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                children: [
                  SizedBox(
                    height: 190,
                    child: _MeetArt(anim: pop, stranger: s),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Nice to meet you!',
                    textAlign: TextAlign.center,
                    style: ds(30, c: UC.ink),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    widget.seconds > 0 ? 'You talked with $first for ${widget.seconds}s. What next?' : 'What would you like to do next?',
                    textAlign: TextAlign.center,
                    style: ts(14.5, w: FontWeight.w500, c: UC.muted),
                  ),
                  const SizedBox(height: 26),
                  PrimaryButton(
                    'Continue Chat',
                    icon: Icons.chat_bubble_outline_rounded,
                    height: 58,
                    onTap: () => Navigator.push(context, umiRoute((_) => ChatScreen(creator: s))),
                  ),
                  const SizedBox(height: 12),
                  Pressable(
                    label: 'Next Person',
                    onTap: () => _replace(context, const ConnectFindScreen()),
                    child: Container(
                      height: 54,
                      decoration: BoxDecoration(
                        color: UC.card,
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(color: UC.primary, width: 1.6),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(width: 22, height: 22, child: CustomPaint(painter: CurvedShufflePainter(UC.primary))),
                          const SizedBox(width: 8),
                          Text(
                            'Next Person',
                            style: ts(16, w: FontWeight.w800, c: UC.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  _row(
                    Icons.person_add_alt_1_outlined,
                    following ? 'Following $first' : 'Follow',
                    () => st.toggleFollow(s.id, s.name),
                    trail: _addDot(following),
                  ),
                  _row(
                    fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                    fav ? 'In your favourites' : 'Favourite',
                    () {
                      st.toggleIn(st.favHosts, s.id);
                      toast(context, st.favHosts.contains(s.id) ? '$first added to favourites' : '$first removed from favourites');
                    },
                    iconColor: fav ? UC.primary : null,
                    trail: _addDot(fav, heart: true),
                  ),
                  _row(
                    Icons.block_rounded,
                    'Report / Block',
                    () => showContentReport(
                      context,
                      kind: 'user',
                      userId: s.id,
                      userName: first,
                      onBlocked: () {
                        if (mounted) _replace(context, const ConnectFindScreen());
                      },
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _addDot(bool done, {bool heart = false}) => AnimatedContainer(
    duration: const Duration(milliseconds: 220),
    width: 26,
    height: 26,
    decoration: BoxDecoration(shape: BoxShape.circle, gradient: done ? null : UC.brandGradient, color: done ? UC.soft : null),
    child: Icon(done ? Icons.check_rounded : (heart ? Icons.favorite_rounded : Icons.add_rounded), color: done ? UC.primary : Colors.white, size: 16),
  );

  Widget _row(IconData i, String label, VoidCallback onTap, {Widget? trail, Color? iconColor}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Pressable(
      label: label,
      scale: .98,
      onTap: onTap,
      child: Container(
        height: 58,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        decoration: BoxDecoration(
          color: UC.card,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: UC.line),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: UC.dark ? 0 : .04),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Row(
          children: [
            Icon(i, color: iconColor ?? UC.ink, size: 23),
            const SizedBox(width: 16),
            Expanded(
              child: Text(label, style: ts(15.5, c: UC.ink)),
            ),
            trail ?? Icon(Icons.chevron_right_rounded, color: UC.ink, size: 24),
          ],
        ),
      ),
    ),
  );
}

/// Two faces leaning in with a heart and a little confetti burst.
class _MeetArt extends StatelessWidget {
  final Animation<double> anim;
  final Creator stranger;
  const _MeetArt({required this.anim, required this.stranger});

  static const _dots = [
    (-.82, -.7, UC.primary),
    (.78, -.62, UC.accent),
    (-.62, .25, UC.accent),
    (.9, .1, UC.primary),
    (-.35, -.95, UC.gold),
    (.4, -.92, UC.primary),
    (-.95, -.15, UC.gold),
    (.62, .55, UC.gold),
  ];

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: anim,
    builder: (_, _) {
      final a = Curves.easeOutBack.transform(Interval(0, .55).transform(anim.value).clamp(0, 1));
      final h = Curves.elasticOut.transform(const Interval(.35, 1).transform(anim.value));
      final burst = Curves.easeOut.transform(const Interval(.3, .9).transform(anim.value));
      return Stack(
        alignment: Alignment.center,
        children: [
          for (final (x, y, c) in _dots)
            Align(
              alignment: Alignment(x * burst, y * burst + .1),
              child: Opacity(
                opacity: burst,
                child: Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(color: c, shape: BoxShape.circle),
                ),
              ),
            ),
          Transform.translate(
            offset: Offset(-46 * a, 22),
            child: Avatar(img: stranger.img, size: 108, border: UC.card, borderW: 4),
          ),
          Transform.translate(
            offset: Offset(46 * a, 22),
            child: Avatar(img: 'assets/img/me.jpg', size: 108, border: UC.card, borderW: 4),
          ),
          Transform.translate(
            offset: const Offset(0, -62),
            child: Transform.scale(
              scale: h,
              child: ShaderMask(
                shaderCallback: (r) => UC.brandGradient.createShader(r),
                child: const Icon(Icons.favorite_rounded, size: 44, color: Colors.white),
              ),
            ),
          ),
        ],
      );
    },
  );
}
