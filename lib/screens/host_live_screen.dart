import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../live/fx.dart';
import '../live/live_session.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/fx_sheet.dart';
import '../widgets/live_widgets.dart';
import '../data/social_data.dart' show LiveAccess;
import '../widgets/ui.dart';
import '../widgets/mod_widgets.dart';

/// The host's own live: camera, viewers, incoming chat and gifts, PK bar, earnings.
class HostLiveScreen extends StatefulWidget {
  final String title, tag;
  final bool pk;
  final LiveSetup? setup;
  const HostLiveScreen({super.key, required this.title, required this.tag, this.pk = false, this.setup});
  @override
  State<HostLiveScreen> createState() => _HostLiveScreenState();
}

class _HostLiveScreenState extends State<HostLiveScreen> {
  late final LiveSession s = LiveSession.host(title: widget.title, tag: widget.tag, setup: widget.setup);
  Timer? _tick;
  final draft = TextEditingController();
  int theirs = 12920;
  int pkLeft = 300;
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    s.start();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (widget.pk && pkLeft > 0) {
          pkLeft--;
          if (_rnd.nextDouble() < .3) theirs += [1, 5, 10, 49, 299][_rnd.nextInt(5)];
        }
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    s.dispose();
    super.dispose();
  }

  void _say() {
    final why = s.sendChat(draft.text);
    if (why != null) toast(context, why);
    if (why == null || why.startsWith('Some words')) draft.clear();
  }

  String _clock(Duration d) =>
      '${d.inHours > 0 ? '${d.inHours}:' : ''}${(d.inMinutes % 60).toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  Future<void> _end() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text('End your live?', style: ts(19, w: FontWeight.w800)),
        content: Text(
          'You earned ${fmtIn(s.diamondsEarned)} diamonds from ${s.giftersCount} gifters in ${_clock(s.elapsed)}.',
          style: ts(14, w: FontWeight.w600, c: UC.muted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(
              'Keep going',
              style: ts(14, w: FontWeight.w800, c: UC.deep),
            ),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            style: FilledButton.styleFrom(backgroundColor: UC.primary),
            child: Text(
              'End live',
              style: ts(14, w: FontWeight.w800, c: Colors.white),
            ),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _end();
      },
      child: Scaffold(
        backgroundColor: UC.night,
        body: ListenableBuilder(
          listenable: Listenable.merge([s, LiveFx.I]),
          builder: (context, _) {
            final mine = 18640 + s.diamondsEarned * 2;
            final pct = mine / (mine + theirs);
            return Stack(
              children: [
                Positioned.fill(
                  child: LiveFx.I.preview(LiveVideo(track: s.localVideo, fallbackImg: 'assets/img/ava.jpg', mirror: s.camFront)),
                ),
                const Positioned.fill(child: ShadeOverlay()),
                if (s.videoBlocked) const Positioned.fill(child: VideoBlockedOverlay(host: true)),
                // top left: me, viewers, diamonds, goal
                Positioned(
                  top: pad.top + 10,
                  left: 14,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Pressable(
                        label: 'Live details',
                        onTap: () => toast(context, '${widget.title.isEmpty ? 'My live' : widget.title} · ${_clock(s.elapsed)}'),
                        child: Avatar(img: 'assets/img/me.jpg', size: 40, border: Colors.white.withValues(alpha: .7), borderW: 1.5),
                      ),
                      const SizedBox(height: 12),
                      _count(Icons.visibility_outlined, fmtIn(s.viewers)),
                      const SizedBox(height: 8),
                      Pressable(
                        label: 'Earnings',
                        onTap: () => toast(
                          context,
                          'This live: ${fmtIn(s.diamondsEarned)} diamonds ≈ ₹${fmtIn(s.diamondsEarned ~/ 10)} · ${s.giftersCount} gifters · ${fmtK(s.likes)} likes',
                        ),
                        child: _count(Icons.diamond_outlined, fmtIn(s.diamondsEarned), more: true),
                      ),
                      if (s.setup.goalOn) ...[const SizedBox(height: 14), _goal()],
                      if (s.setup.isPrivate) ...[
                        const SizedBox(height: 10),
                        GlassPill(
                          child: Row(
                            children: [
                              Icon(s.setup.access == LiveAccess.paid ? Icons.lock_rounded : Icons.workspace_premium_rounded, size: 13, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                s.setup.access == LiveAccess.paid ? 'Private · ${s.setup.entryFee} coins' : 'Subscribers · ${s.setup.subPrice}/mo',
                                style: ts(11.5, w: FontWeight.w800, c: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                // top right: LIVE · minimize · share · close
                Positioned(
                  top: pad.top + 8,
                  right: 6,
                  child: Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: UC.primary, shape: BoxShape.circle),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'LIVE',
                        style: ts(14, w: FontWeight.w800, c: Colors.white, ls: .5),
                      ),
                      const SizedBox(width: 6),
                      _topIcon(Icons.close_fullscreen_rounded, 'Minimize', () => toast(context, 'Picture in picture arrives with the next app update')),
                      _topIcon(Icons.reply_rounded, 'Share', () => toast(context, 'Share link copied: umigo.app/live/${s.roomName}'), flip: true),
                      _topIcon(Icons.close_rounded, 'End live', _end),
                    ],
                  ),
                ),
                if (widget.pk) Positioned(top: pad.top + 64, left: 120, right: 12, child: _pkBar(mine, pct)),
                Positioned(
                  left: 0,
                  right: 0,
                  top: pad.top + (s.setup.goalOn ? 250 : 190),
                  child: GiftOverlay(gifts: s.gifts),
                ),
                Positioned(
                  right: 24,
                  bottom: 200 + pad.bottom,
                  child: FloatingHearts(taps: s.likeTaps),
                ),
                Positioned(
                  left: 10,
                  width: 280,
                  bottom: 200 + pad.bottom,
                  height: 220,
                  child: ChatFeed(events: s.events, onTap: (e) => showViewerActions(context, s, e)),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: pad.top + 100,
                  child: ModNoticeBanner(notices: s.notices),
                ),
                // bottom: status line, "Say something…", tool row
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: pad.bottom + 8,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.demo
                            ? 'Demo mode · simulated viewers. Lives are checked by Umi Guard.'
                            : s.error != null
                            ? 'Server error: ${s.error}'
                            : s.connecting
                            ? 'Connecting to your live server…'
                            : 'You are live. Umi Guard keeps chat and video safe.',
                        maxLines: 2,
                        style: ts(12.5, w: FontWeight.w600, c: s.error != null ? UC.gold : Colors.white.withValues(alpha: .9), h: 1.35),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 50,
                        padding: const EdgeInsets.only(left: 18, right: 5),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(99)),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: draft,
                                onSubmitted: (_) => _say(),
                                style: ts(15, w: FontWeight.w600, c: Colors.white),
                                cursorColor: Colors.white,
                                decoration: InputDecoration(
                                  hintText: 'Say something…',
                                  hintStyle: ts(15, w: FontWeight.w500, c: Colors.white.withValues(alpha: .6)),
                                ),
                              ),
                            ),
                            ListenableBuilder(
                              listenable: draft,
                              builder: (_, _) => draft.text.trim().isEmpty
                                  ? const SizedBox.shrink()
                                  : RoundGlassButton(Icons.send_rounded, tooltip: 'Send', size: 40, gradient: UC.brandGradient, onTap: _say),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _tool(s.micOn ? Icons.mic_none_rounded : Icons.mic_off_outlined, s.micOn ? 'Mic' : 'Muted', s.toggleMic),
                          _tool(Icons.flip_camera_ios_outlined, 'Flip', s.flipCamera),
                          _tool(Icons.auto_awesome_outlined, 'Effects', () => showFxSheet(context), on: LiveFx.I.settings.any),
                          _tool(Icons.shield_outlined, 'Guard', () => showModPanel(context, s), on: s.guardActive || s.demo),
                          _tool(Icons.settings_outlined, 'Settings', () => showModPanel(context, s)),
                        ],
                      ),
                    ],
                  ),
                ),
                if (s.endReason != null) Positioned.fill(child: LiveEndedCard(text: s.endReason!)),
              ],
            );
          },
        ),
      ),
    );
  }

  /// White icon + number on the video (viewers, diamonds).
  Widget _count(IconData icon, String v, {bool more = false}) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(
        icon,
        size: 20,
        color: Colors.white,
        shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
      ),
      const SizedBox(width: 10),
      Text(
        v,
        style: ts(16, w: FontWeight.w700, c: Colors.white, h: 1),
      ),
      if (more) Icon(Icons.chevron_right_rounded, size: 18, color: Colors.white.withValues(alpha: .85)),
    ],
  );

  /// Gift goal: label, thin bar, coins collected / target.
  Widget _goal() {
    final g = s.setup;
    final v = g.goalCoins == 0 ? 0.0 : (s.goalProgress / g.goalCoins).clamp(0.0, 1.0);
    return SizedBox(
      width: 180,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            v >= 1 ? 'Goal reached!' : g.goalLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(15, w: FontWeight.w700, c: Colors.white),
          ),
          const SizedBox(height: 8),
          Container(
            height: 5,
            decoration: BoxDecoration(color: Colors.white.withValues(alpha: .35), borderRadius: BorderRadius.circular(9)),
            alignment: Alignment.centerLeft,
            child: TweenAnimationBuilder<double>(
              tween: Tween(end: v),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutCubic,
              builder: (_, x, _) => FractionallySizedBox(
                widthFactor: max(x, .04),
                child: Container(
                  decoration: BoxDecoration(gradient: UC.coinGradient, borderRadius: BorderRadius.circular(9)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              const CoinDot(size: 14, onMedia: true),
              const SizedBox(width: 6),
              Text(
                '${fmtIn(s.goalProgress)} / ${fmtIn(g.goalCoins)}',
                style: ts(12.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .9)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _topIcon(IconData icon, String label, VoidCallback onTap, {bool flip = false}) {
    Widget i = Icon(
      icon,
      size: 28,
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
    );
    if (flip) i = Transform.flip(flipX: true, child: i);
    return IconButton(tooltip: label, onPressed: onTap, icon: i);
  }

  /// Bottom tool: white outline icon with a label (pink when switched on).
  Widget _tool(IconData icon, String label, VoidCallback onTap, {bool on = false}) => Pressable(
    label: label,
    onTap: onTap,
    child: SizedBox(
      width: 60,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 28,
            color: on ? const Color(0xFFFF8FAE) : Colors.white,
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: ts(12.5, w: FontWeight.w700, c: Colors.white),
          ),
        ],
      ),
    ),
  );

  Widget _pkBar(int mine, double pct) => Column(
    children: [
      Row(
        children: [
          Avatar(img: 'assets/img/ava.jpg', size: 26, border: UC.primary),
          const SizedBox(width: 6),
          Text(
            'You',
            style: ts(12, w: FontWeight.w800, c: Colors.white),
          ),
          const Spacer(),
          GlassPill(
            child: Text(
              'PK ${_clock(Duration(seconds: pkLeft))}',
              style: ts(11.5, w: FontWeight.w800, c: UC.gold),
            ),
          ),
          const Spacer(),
          Text(
            'Kabir_v',
            style: ts(12, w: FontWeight.w800, c: Colors.white),
          ),
          const SizedBox(width: 6),
          Avatar(img: 'assets/img/kabir.jpg', size: 26, border: UC.deep),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(99),
        child: SizedBox(
          height: 22,
          child: Row(
            children: [
              Expanded(
                flex: (pct * 1000).round(),
                child: Container(
                  color: UC.primary,
                  padding: const EdgeInsets.only(left: 8),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    fmtIn(mine),
                    style: ts(11.5, w: FontWeight.w800, c: Colors.white),
                  ),
                ),
              ),
              Expanded(
                flex: ((1 - pct) * 1000).round(),
                child: Container(
                  color: UC.deep,
                  padding: const EdgeInsets.only(right: 8),
                  alignment: Alignment.centerRight,
                  child: Text(
                    fmtIn(theirs),
                    style: ts(11.5, w: FontWeight.w800, c: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    ],
  );
}
