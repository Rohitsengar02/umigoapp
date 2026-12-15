import 'dart:async';
import 'dart:math';

import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show gifts;
import '../data/social_data.dart' show Creator, creators;
import '../safety/report_sheet.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/gift_icons.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'chat_screen.dart';

/// Connect: meet a random stranger on a short video call.
/// Finding a match -> 30 second call -> "Nice to meet you" (next, follow, favourite, chat, report).
/// Matching is a demo on this phone until the backend pairs real people.

/// How long one stranger call lasts before it moves on by itself.
const kConnectCallSeconds = 30;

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
          final from = Color.lerp(const Color(0xFFE0507A), UC.primary, t)!;
          final to = Color.lerp(UC.accent, const Color(0xFFF07A6A), t)!;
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
                  child: Icon(Icons.shuffle_rounded, color: Colors.white, size: s * .5),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 2. Stranger call (30 seconds)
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
  late final AnimationController clock =
      AnimationController(
          vsync: this,
          duration: const Duration(seconds: kConnectCallSeconds),
        )
        ..addStatusListener((s) {
          if (s == AnimationStatus.completed) _end();
        })
        ..forward();
  late final AnimationController drift = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat(reverse: true);
  LocalVideoTrack? cam;
  bool mic = true, video = true, speaker = true, chatOpen = false, full = false, ended = false;
  final lines = <_Line>[];
  final draft = TextEditingController();

  Creator get s => widget.stranger;

  @override
  void initState() {
    super.initState();
    _openCamera();
    Future.delayed(const Duration(milliseconds: 2200), () {
      if (mounted && !ended) setState(() => lines.add(_Line(false, 'Hey! 👋 ${_hello[_rng.nextInt(_hello.length)]}')));
    });
  }

  static const _hello = ['Where are you from?', 'How’s your day going?', 'Nice to meet you!', 'What are you up to?'];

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
    cam?.stop();
    super.dispose();
  }

  void _stopCall() {
    ended = true;
    clock.stop();
    cam?.stop();
    cam = null;
  }

  void _end() {
    if (ended || !mounted) return;
    final secs = (clock.value * kConnectCallSeconds).round();
    _stopCall();
    _replace(context, ConnectDoneScreen(stranger: s, seconds: secs));
  }

  void _next() {
    if (ended) return;
    _stopCall();
    _replace(context, const ConnectFindScreen());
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

  void _gift() => showModalBottomSheet(
    context: context,
    builder: (c) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text('Send ${s.name.split(' ').first} a gift', style: ds(21))),
                const CoinDot(size: 16),
                const SizedBox(width: 5),
                Text('${AppState.I.coins}', style: ts(14, c: UC.coinText)),
              ],
            ),
            const SizedBox(height: 14),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                for (final g in gifts.take(8))
                  Pressable(
                    label: 'Send ${g.name}',
                    onTap: () {
                      Navigator.pop(c);
                      if (!AppState.I.spend(g.price)) {
                        toast(context, 'Not enough coins');
                        return;
                      }
                      setState(() => lines.add(_Line(true, 'sent a ${g.name} 🎁')));
                      toast(context, '${g.name} sent');
                    },
                    child: Container(
                      decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(16)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          GiftIcon(g.id, size: 34),
                          const SizedBox(height: 4),
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const CoinDot(size: 11),
                              const SizedBox(width: 3),
                              Text('${g.price}', style: ts(11.5, c: UC.coinText)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    return Scaffold(
      backgroundColor: UC.dark ? UC.bg : Colors.white,
      resizeToAvoidBottomInset: false,
      body: Padding(
        padding: EdgeInsets.fromLTRB(8, pad.top + 6, 8, max(pad.bottom, 8) + 4),
        child: Column(
          children: [
            Expanded(flex: full ? 10 : 1, child: _strangerTile()),
            if (!full) ...[const SizedBox(height: 6), Expanded(child: _meTile(kb))],
            if (full) const SizedBox(height: 6),
            if (kb == 0) _bottomRow(),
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
        // chat lines float over the stranger
        if (lines.isNotEmpty)
          Positioned(
            left: 10,
            right: 60,
            bottom: 10,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final l in lines.length > 4 ? lines.sublist(lines.length - 4) : lines)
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
            ),
          ),
        // time left on this call
        Positioned(
          right: 12,
          bottom: 12,
          child: AnimatedBuilder(
            animation: clock,
            builder: (_, _) {
              final left = (kConnectCallSeconds * (1 - clock.value)).ceil();
              return SizedBox(
                width: 42,
                height: 42,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Container(
                      decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: .38)),
                    ),
                    CircularProgressIndicator(
                      value: 1 - clock.value,
                      strokeWidth: 3,
                      backgroundColor: Colors.white24,
                      valueColor: AlwaysStoppedAnimation(left <= 5 ? UC.accent : Colors.white),
                    ),
                    Semantics(
                      label: '$left seconds left',
                      child: Text('$left', style: ts(14, c: Colors.white)),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    ),
  );

  Widget _meTile(double kb) => _tile(
    tag: 'You',
    lead: const Text('🇮🇳', style: TextStyle(fontSize: 13)),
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
        // call controls sit on the bottom of your own tile
        Positioned(left: 12, right: 12, bottom: 12, child: chatOpen ? _chatInput() : _controls()),
      ],
    ),
  );

  Widget _ctl(IconData on, IconData off, String label, bool state, VoidCallback tap, {Widget? custom}) => Pressable(
    label: label,
    onTap: tap,
    child: Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: state ? Colors.black.withValues(alpha: .42) : Colors.white,
        border: Border.all(color: Colors.white.withValues(alpha: .18)),
      ),
      child: custom ?? Icon(state ? on : off, color: state ? Colors.white : UC.night, size: 23),
    ),
  );

  Widget _controls() => Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      _ctl(Icons.mic_none_rounded, Icons.mic_off_rounded, mic ? 'Mute' : 'Unmute', mic, () => setState(() => mic = !mic)),
      _ctl(Icons.videocam_rounded, Icons.videocam_off_rounded, video ? 'Camera off' : 'Camera on', video, _toggleVideo),
      _ctl(Icons.volume_up_rounded, Icons.volume_off_rounded, speaker ? 'Speaker off' : 'Speaker on', speaker, () => setState(() => speaker = !speaker)),
      _ctl(Icons.chat_bubble_outline_rounded, Icons.chat_bubble_outline_rounded, 'Chat', true, () => setState(() => chatOpen = true)),
      _ctl(Icons.card_giftcard_rounded, Icons.card_giftcard_rounded, 'Gift', true, _gift, custom: const Center(child: GiftIcon('giftbox', size: 26))),
    ],
  );

  Widget _chatInput() => Container(
    height: 50,
    padding: const EdgeInsets.only(left: 16, right: 5),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(99)),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: draft,
            autofocus: true,
            textInputAction: TextInputAction.send,
            onSubmitted: (_) => _send(),
            style: ts(14.5, w: FontWeight.w600, c: UC.night),
            cursorColor: UC.primary,
            decoration: InputDecoration(
              hintText: 'Say hi…',
              hintStyle: ts(14.5, w: FontWeight.w500, c: const Color(0xFF8A8A8A)),
            ),
          ),
        ),
        IconButton(
          tooltip: 'Close chat',
          icon: const Icon(Icons.close_rounded, color: Color(0xFF8A8A8A), size: 20),
          onPressed: () => setState(() => chatOpen = false),
        ),
        Pressable(
          label: 'Send',
          onTap: _send,
          child: Container(
            width: 40,
            height: 40,
            decoration: const BoxDecoration(shape: BoxShape.circle, gradient: UC.brandGradient),
            child: const Icon(Icons.arrow_upward_rounded, color: Colors.white, size: 21),
          ),
        ),
      ],
    ),
  );

  Widget _bottomRow() => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Row(
      children: [
        Expanded(
          child: PrimaryButton('Next Person', icon: Icons.keyboard_double_arrow_right_rounded, height: 56, onTap: _next),
        ),
        const SizedBox(width: 10),
        Pressable(
          label: 'Hang up',
          onTap: _end,
          child: Container(
            width: 78,
            height: 56,
            decoration: BoxDecoration(
              color: UC.card,
              borderRadius: BorderRadius.circular(99),
              border: Border.all(color: UC.line),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 14, offset: const Offset(0, 6))],
            ),
            child: const Icon(Icons.call_end_rounded, color: UC.red, size: 28),
          ),
        ),
      ],
    ),
  );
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
                  PrimaryButton('Next Person', icon: Icons.shuffle_rounded, height: 58, onTap: () => _replace(context, const ConnectFindScreen())),
                  const SizedBox(height: 14),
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
                  _row(Icons.chat_bubble_outline_rounded, 'Continue Chat', () => Navigator.push(context, umiRoute((_) => ChatScreen(creator: s)))),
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
