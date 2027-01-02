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
import '../data/social_data.dart' show Creator, LiveAccess, creators;
import '../widgets/pay_sheet.dart' show showUmiSheet;
import '../widgets/skeleton.dart' show fadeInAsset;
import '../widgets/ui.dart';
import '../widgets/mod_widgets.dart';
import '../widgets/tip_menu_card.dart' show tipEmoji;
import '../live/live_setup.dart' show TipItem;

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
  late final FocusNode sayFocus = FocusNode()
    ..addListener(() {
      if (mounted) setState(() {});
    });
  int theirs = 12920;
  int pkLeft = 300;
  // PK is only between me and my co-hosts, so it never starts on its own
  bool pk = false;
  Creator? pkRival;

  /// Co-hosts on screen (max 3) and invites still waiting for an answer.
  final coHosts = <Creator>[];
  final invited = <String>{};
  static const maxCoHosts = 3;
  final _rnd = Random();

  @override
  void initState() {
    super.initState();
    s.start();
    if (widget.pk) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        toast(context, 'Invite a co-host, then start the PK battle from Games');
        _inviteSheet();
      });
    }
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (pk && pkLeft > 0) {
          pkLeft--;
          if (_rnd.nextDouble() < .3) theirs += [1, 5, 10, 49, 299][_rnd.nextInt(5)];
        }
      });
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    draft.dispose();
    sayFocus.dispose();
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
    // writing a comment: only the comment box stays, right above the keyboard
    final typing = sayFocus.hasFocus && MediaQuery.viewInsetsOf(context).bottom > 0;
    final lift = keyboardInset(context) - MediaQuery.viewInsetsOf(context).bottom; // the Scaffold handles the rest
    final chatBottom = typing ? 72 + lift : 200 + pad.bottom;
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
                // top: me, viewers, diamonds, LIVE and buttons; goal and PK under it
                Positioned(
                  top: pad.top + 8,
                  left: 12,
                  right: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // one row that fits any width: me, viewers, diamonds on the left
                      // (they shrink if space runs out), LIVE and the top buttons on the right
                      Row(
                        children: [
                          Pressable(
                            label: 'Live details',
                            onTap: () => toast(context, '${widget.title.isEmpty ? 'My live' : widget.title} · ${_clock(s.elapsed)}'),
                            child: Avatar(img: 'assets/img/me.jpg', size: 36, border: Colors.white.withValues(alpha: .7), borderW: 1.5),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  children: [
                                    _count(Icons.visibility_outlined, fmtIn(s.viewers)),
                                    const SizedBox(width: 10),
                                    Pressable(
                                      label: 'Earnings',
                                      onTap: () => toast(
                                        context,
                                        'This live: ${fmtIn(s.diamondsEarned)} diamonds ≈ ₹${fmtIn(s.diamondsEarned ~/ 10)} · ${s.giftersCount} gifters · ${fmtK(s.likes)} likes',
                                      ),
                                      child: _count(Icons.diamond_outlined, fmtIn(s.diamondsEarned), more: true),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(color: UC.primary, shape: BoxShape.circle),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            'LIVE',
                            style: ts(13, w: FontWeight.w800, c: Colors.white, ls: .5),
                          ),
                          const SizedBox(width: 2),
                          _topIcon(Icons.close_fullscreen_rounded, 'Minimize', () => toast(context, 'Picture in picture arrives with the next app update')),
                          _topIcon(Icons.reply_rounded, 'Share', () => toast(context, 'Share link copied: umigo.app/live/${s.roomName}'), flip: true),
                          _topIcon(Icons.more_vert_rounded, 'Live menu', _liveMenu),
                          _topIcon(Icons.close_rounded, 'End live', _end),
                        ],
                      ),
                      if (pk) ...[const SizedBox(height: 10), _pkBar(mine, pct)],
                      if (s.setup.goalOn) ...[const SizedBox(height: 12), _goal()],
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
                if (coHosts.isNotEmpty)
                  Positioned(
                    right: 10,
                    top: pad.top + (pk ? 84 : 58),
                    child: Column(children: [for (final c in coHosts) _coHostTile(c)]),
                  ),
                Positioned(
                  left: 0,
                  right: 0,
                  top: pad.top + (s.setup.goalOn ? 250 : 190),
                  child: GiftOverlay(gifts: s.gifts),
                ),
                Positioned(
                  right: 24,
                  bottom: chatBottom,
                  child: FloatingHearts(taps: s.likeTaps),
                ),
                Positioned(
                  left: 10,
                  width: 280,
                  bottom: chatBottom,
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
                  bottom: pad.bottom + 8 + lift,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!typing) ...[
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
                      ],
                      Container(
                        key: const ValueKey('say'), // keeps the focus when the rows around it hide
                        height: 50,
                        padding: const EdgeInsets.only(left: 18, right: 5),
                        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(99)),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: draft,
                                focusNode: sayFocus,
                                textInputAction: TextInputAction.send,
                                onEditingComplete: () {}, // keep the keyboard open for the next comment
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
                                  : TextFieldTapRegion(
                                      child: RoundGlassButton(Icons.send_rounded, tooltip: 'Send', size: 40, gradient: UC.brandGradient, onTap: _say),
                                    ),
                            ),
                          ],
                        ),
                      ),
                      if (!typing) ...[
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(child: _tool(Icons.person_add_alt_outlined, 'Invite', _inviteSheet, on: coHosts.isNotEmpty)),
                            Flexible(child: _tool(Icons.emoji_emotions_outlined, 'Stickers', _goalSheet, on: s.setup.goalOn)),
                            Flexible(child: _tool(Icons.sports_esports_outlined, 'Games', _gamesSheet, on: pk)),
                            Flexible(child: _tool(Icons.workspace_premium_outlined, 'Premium', _premiumSheet, on: s.setup.isPrivate)),
                            Flexible(child: _tool(Icons.receipt_long_outlined, 'Tip menu', _tipMenuSheet, on: s.setup.tipsOn && s.setup.tips.isNotEmpty)),
                            Flexible(child: _tool(Icons.settings_outlined, 'Settings', _settingsSheet)),
                          ],
                        ),
                      ],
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

  // ---------------- bottom tools ----------------

  Widget _sheetHead(String title, String sub) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: ts(20, w: FontWeight.w800)),
        const SizedBox(height: 4),
        Text(
          sub,
          style: ts(13, w: FontWeight.w500, c: UC.muted, h: 1.35),
        ),
      ],
    ),
  );

  Widget _chip(String label, bool on, VoidCallback onTap) => Pressable(
    label: label,
    onTap: onTap,
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(color: on ? UC.ink : UC.surface, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: ts(13.5, w: FontWeight.w700, c: on ? UC.card : UC.ink),
      ),
    ),
  );

  Widget _sheetButton(String label, VoidCallback? onTap, {bool quiet = false, double h = 52}) => Pressable(
    label: label,
    onTap: onTap ?? () {},
    child: Container(
      height: 52,
      alignment: Alignment.center,
      decoration: BoxDecoration(color: quiet ? UC.surface : (onTap == null ? UC.ink.withValues(alpha: .25) : UC.ink), borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: ts(15.5, w: FontWeight.w800, c: quiet ? UC.ink : UC.card),
      ),
    ),
  );

  /// Invite: up to 3 people join the live as co-hosts.
  void _inviteSheet() {
    showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final full = coHosts.length + invited.length >= maxCoHosts;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead('Invite to your live', 'Up to $maxCoHosts people can join you on screen. ${coHosts.length} of $maxCoHosts on now.'),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final c in creators)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Avatar(img: c.img, size: 44),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.name, style: ts(15, w: FontWeight.w700)),
                                  Text(
                                    '@${c.handle}',
                                    style: ts(12.5, w: FontWeight.w500, c: UC.muted),
                                  ),
                                ],
                              ),
                            ),
                            _inviteButton(c, full, () => set(() {})),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _inviteButton(Creator c, bool full, VoidCallback refresh) {
    final on = coHosts.any((x) => x.id == c.id);
    final waiting = invited.contains(c.id);
    final label = on
        ? 'Remove'
        : waiting
        ? 'Invited'
        : 'Invite';
    final enabled = on || (!waiting && !full);
    return Pressable(
      label: '$label ${c.name}',
      onTap: () {
        if (!enabled) return;
        if (on) {
          setState(() => coHosts.removeWhere((x) => x.id == c.id));
          refresh();
          return;
        }
        setState(() => invited.add(c.id));
        refresh();
        // demo: the invite is accepted after a moment
        Future.delayed(const Duration(milliseconds: 1600), () {
          if (!mounted || !invited.remove(c.id)) return;
          setState(() {
            if (coHosts.length < maxCoHosts) coHosts.add(c);
          });
          toast(context, '${c.name.split(' ').first} joined your live');
        });
      },
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on || waiting ? UC.surface : (enabled ? UC.ink : UC.ink.withValues(alpha: .2)),
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(
          label,
          style: ts(13, w: FontWeight.w800, c: on || waiting ? UC.ink : UC.card),
        ),
      ),
    );
  }

  Widget _coHostTile(Creator c) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: SizedBox(
      width: 92,
      height: 124,
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(borderRadius: BorderRadius.circular(12), child: fadeInAsset(c.photos.isNotEmpty ? c.photos.first : c.img)),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: Pressable(
              label: 'Remove ${c.name}',
              onTap: () => setState(() => coHosts.removeWhere((x) => x.id == c.id)),
              child: Container(
                width: 22,
                height: 22,
                decoration: const BoxDecoration(color: Color(0x88000000), shape: BoxShape.circle),
                child: const Icon(Icons.close_rounded, size: 14, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    ),
  );

  /// Stickers: put a gift goal on screen.
  void _goalSheet() {
    final label = TextEditingController(text: s.setup.goalOn ? s.setup.goalLabel : '');
    var coins = s.setup.goalOn ? s.setup.goalCoins : 1000;
    showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead('Add a goal', 'A goal sticker sits on your live. The bar fills as viewers send gifts.'),
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(16)),
                child: TextField(
                  controller: label,
                  maxLength: 30,
                  style: ts(15.5, w: FontWeight.w700),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: 'What is it for? e.g. New phone',
                    hintStyle: ts(15, w: FontWeight.w500, c: UC.muted),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text('Target', style: ts(13.5, w: FontWeight.w800)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final v in [500, 1000, 2500, 5000, 10000, 25000]) _chip('${fmtIn(v)} coins', v == coins, () => set(() => coins = v)),
                ],
              ),
              const SizedBox(height: 18),
              _sheetButton(s.setup.goalOn ? 'Update goal' : 'Add goal', () {
                final l = label.text.trim();
                s.setGoal(l.isEmpty ? 'Tonight’s goal' : l, coins);
                Navigator.pop(ctx);
              }),
              if (s.setup.goalOn) ...[
                const SizedBox(height: 8),
                _sheetButton('Remove goal', () {
                  s.clearGoal();
                  Navigator.pop(ctx);
                }, quiet: true),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Games: PK battle, only between me and my co-hosts. Pick a length, then a co-host.
  void _gamesSheet() {
    final q = TextEditingController();
    var mins = 5;
    showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final list = coHosts.where((c) => c.name.toLowerCase().contains(q.text.trim().toLowerCase())).toList();
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _sheetHead('PK battle', pk ? 'A battle is on. ${_clock(Duration(seconds: pkLeft))} left.' : 'Battle one of your co-hosts. Most gifts wins.'),
              if (pk)
                _sheetButton('End battle', () {
                  setState(() => pk = false);
                  Navigator.pop(ctx);
                })
              else if (coHosts.isEmpty) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 18),
                  child: Column(
                    children: [
                      Icon(Icons.group_add_outlined, size: 36, color: UC.muted),
                      const SizedBox(height: 8),
                      Text(
                        'Invite a co-host first. PK battles happen only between you and your co-hosts.',
                        textAlign: TextAlign.center,
                        style: ts(13.5, w: FontWeight.w600, c: UC.muted),
                      ),
                    ],
                  ),
                ),
                _sheetButton('Invite co-hosts', () {
                  Navigator.pop(ctx);
                  _inviteSheet();
                }),
              ] else ...[
                // search
                Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(14)),
                  child: Row(
                    children: [
                      Icon(Icons.search_rounded, size: 20, color: UC.muted),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: q,
                          onChanged: (_) => set(() {}),
                          style: ts(14.5, w: FontWeight.w600, c: UC.ink),
                          cursorColor: UC.primary,
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            hintText: 'Search co-hosts',
                            hintStyle: ts(14.5, w: FontWeight.w500, c: UC.muted),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Battle length',
                  style: ts(13, w: FontWeight.w800, c: UC.ink),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 36,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final m in const [3, 5, 10, 15, 20, 30])
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => set(() => mins = m),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: mins == m ? UC.primary : UC.surface, borderRadius: BorderRadius.circular(99)),
                              child: Text(
                                '$m min',
                                style: ts(13, w: FontWeight.w700, c: mins == m ? Colors.white : UC.ink),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      'No co-host matches "${q.text.trim()}"',
                      textAlign: TextAlign.center,
                      style: ts(13.5, w: FontWeight.w600, c: UC.muted),
                    ),
                  ),
                for (final c in list)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Avatar(img: c.img, size: 44),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: ts(15, w: FontWeight.w700)),
                              Text(
                                'Co-host · on your live',
                                style: ts(12.5, w: FontWeight.w500, c: UC.muted),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(
                          width: 88,
                          child: _sheetButton('Battle', () {
                            Navigator.pop(ctx);
                            _startPk(c, mins);
                          }, h: 36),
                        ),
                      ],
                    ),
                  ),
              ],
            ],
          );
        },
      ),
    );
  }

  /// Tip menu: what the host does for each tip. Turn it on or off, add or remove lines.
  void _tipMenuSheet() {
    showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) {
          final g = s.setup;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(child: _sheetHead('Tip menu', 'Viewers tip these amounts and you do the action live.')),
                  Switch(
                    value: g.tipsOn,
                    activeTrackColor: UC.primary,
                    activeThumbColor: Colors.white,
                    onChanged: (v) {
                      set(() => g.tipsOn = v);
                      s.pushSetup();
                      setState(() {});
                    },
                  ),
                ],
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final t in [...g.tips])
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.fromLTRB(12, 6, 4, 6),
                        decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(16)),
                        child: Row(
                          children: [
                            Text(tipEmoji(t.label), style: const TextStyle(fontSize: 22)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(t.label, style: ts(14.5, w: FontWeight.w700)),
                            ),
                            const CoinDot(size: 15),
                            const SizedBox(width: 4),
                            Text(
                              '${t.coins}',
                              style: ts(14, w: FontWeight.w800, c: UC.coinText),
                            ),
                            IconButton(
                              tooltip: 'Remove ${t.label}',
                              onPressed: () {
                                set(() => g.tips.remove(t));
                                s.pushSetup();
                              },
                              icon: Icon(Icons.close_rounded, size: 18, color: UC.muted),
                            ),
                          ],
                        ),
                      ),
                    if (g.tips.isEmpty)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'No tip lines yet',
                          textAlign: TextAlign.center,
                          style: ts(13.5, w: FontWeight.w600, c: UC.muted),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              _sheetButton('Add a tip line', () async {
                final t = await _askTip(ctx);
                if (t == null) return;
                set(() => g.tips.add(t));
                s.pushSetup();
              }, quiet: true),
            ],
          );
        },
      ),
    );
  }

  Future<TipItem?> _askTip(BuildContext ctx) async {
    final label = TextEditingController(), coins = TextEditingController();
    final r = await showDialog<TipItem>(
      context: ctx,
      builder: (d) => AlertDialog(
        title: Text('New tip line', style: ts(18, w: FontWeight.w800)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: label,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'What you do, e.g. Sing a song'),
            ),
            TextField(
              controller: coins,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(hintText: 'Coins'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d), child: const Text('Cancel')),
          TextButton(
            onPressed: () {
              final c = int.tryParse(coins.text.trim()) ?? 0;
              if (label.text.trim().isEmpty || c <= 0) return;
              Navigator.pop(d, TipItem(label.text.trim(), c));
            },
            child: const Text('Add'),
          ),
        ],
      ),
    );
    label.dispose();
    coins.dispose();
    return r;
  }

  void _startPk(Creator c, [int mins = 5]) {
    setState(() {
      pk = true;
      pkRival = c;
      pkLeft = mins * 60;
      theirs = 0;
    });
    toast(context, 'PK battle with ${c.name.split(' ').first} started');
  }

  /// Premium: turn this live into a private room with a minimum gift to enter.
  void _premiumSheet() {
    var fee = s.setup.access == LiveAccess.paid ? s.setup.entryFee : 199;
    showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead(
              'Premium room',
              s.setup.isPrivate
                  ? 'Your live is private. New viewers send at least ${s.setup.entryFee} coins to enter.'
                  : 'Switch to a private room. New viewers send a minimum gift to enter. You keep 50% as diamonds.',
            ),
            Text('Minimum gift to enter', style: ts(13.5, w: FontWeight.w800)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final v in [49, 99, 199, 499, 999, 1999]) _chip('${fmtIn(v)} coins', v == fee, () => set(() => fee = v)),
              ],
            ),
            const SizedBox(height: 18),
            _sheetButton(s.setup.isPrivate ? 'Update entry' : 'Go premium', () {
              s.setup
                ..access = LiveAccess.paid
                ..entryFee = fee;
              s.pushSetup();
              Navigator.pop(ctx);
              toast(context, 'Premium room on · $fee coins to enter');
            }),
            if (s.setup.isPrivate) ...[
              const SizedBox(height: 8),
              _sheetButton('Back to public', () {
                s.setup.access = LiveAccess.public;
                s.pushSetup();
                Navigator.pop(ctx);
              }, quiet: true),
            ],
          ],
        ),
      ),
    );
  }

  /// Settings: camera, mic, effects, moderation, end.
  void _settingsSheet() {
    showUmiSheet(
      context,
      (ctx) => ListenableBuilder(
        listenable: s,
        builder: (ctx, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead('Live settings', widget.title.isEmpty ? 'My live · ${_clock(s.elapsed)}' : '${widget.title} · ${_clock(s.elapsed)}'),
            GroupedList(
              children: [
                GroupedRow(
                  icon: s.micOn ? Icons.mic_none_rounded : Icons.mic_off_outlined,
                  title: s.micOn ? 'Mute mic' : 'Unmute mic',
                  onTap: s.toggleMic,
                  chevron: false,
                ),
                GroupedRow(icon: Icons.flip_camera_ios_outlined, title: 'Flip camera', onTap: s.flipCamera, chevron: false),
                GroupedRow(
                  icon: Icons.auto_awesome_outlined,
                  title: 'Filters & masks',
                  onTap: () {
                    Navigator.pop(ctx);
                    showFxSheet(context);
                  },
                ),
                GroupedRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Edit tip menu',
                  meta: s.setup.tipsOn ? '${s.setup.tips.length} lines' : 'Off',
                  onTap: () {
                    Navigator.pop(ctx);
                    _tipMenuSheet();
                  },
                ),
                GroupedRow(
                  icon: Icons.shield_outlined,
                  title: 'Umi Guard & chat rules',
                  onTap: () {
                    Navigator.pop(ctx);
                    showModPanel(context, s);
                  },
                ),
                GroupedRow(
                  icon: Icons.close_rounded,
                  title: 'End live',
                  tint: UC.red,
                  onTap: () {
                    Navigator.pop(ctx);
                    _end();
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Top-right menu: quick ways into the tip menu, goal, filters and the rest.
  void _liveMenu() {
    void go(BuildContext ctx, VoidCallback open) {
      Navigator.pop(ctx);
      open();
    }

    showUmiSheet(
      context,
      (ctx) => ListenableBuilder(
        listenable: s,
        builder: (ctx, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sheetHead('Live menu', widget.title.isEmpty ? 'My live · ${_clock(s.elapsed)}' : '${widget.title} · ${_clock(s.elapsed)}'),
            GroupedList(
              children: [
                GroupedRow(
                  icon: Icons.receipt_long_outlined,
                  title: 'Edit tip menu',
                  meta: s.setup.tipsOn ? '${s.setup.tips.length} lines' : 'Off',
                  onTap: () => go(ctx, _tipMenuSheet),
                ),
                GroupedRow(icon: Icons.flag_outlined, title: 'Gift goal', meta: s.setup.goalOn ? 'On' : 'Off', onTap: () => go(ctx, _goalSheet)),
                GroupedRow(icon: Icons.auto_awesome_outlined, title: 'Filters & masks', onTap: () => go(ctx, () => showFxSheet(context))),
                GroupedRow(icon: Icons.workspace_premium_outlined, title: 'Premium room', onTap: () => go(ctx, _premiumSheet)),
                GroupedRow(icon: Icons.shield_outlined, title: 'Umi Guard & chat rules', onTap: () => go(ctx, () => showModPanel(context, s))),
                GroupedRow(icon: Icons.settings_outlined, title: 'Live settings', onTap: () => go(ctx, _settingsSheet)),
              ],
            ),
          ],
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
        size: 16,
        color: Colors.white,
        shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
      ),
      const SizedBox(width: 4),
      Text(
        v,
        style: ts(13.5, w: FontWeight.w800, c: Colors.white, h: 1).copyWith(shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)]),
      ),
      if (more) Icon(Icons.chevron_right_rounded, size: 16, color: Colors.white.withValues(alpha: .85)),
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
          Row(
            children: [
              Expanded(
                child: Text(
                  v >= 1 ? 'Goal reached!' : g.goalLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(15, w: FontWeight.w700, c: Colors.white),
                ),
              ),
              Pressable(
                label: 'Remove goal',
                onTap: s.clearGoal,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: const Icon(Icons.delete_outline_rounded, size: 18, color: Color(0xFF111111)),
                ),
              ),
            ],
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
                  decoration: BoxDecoration(color: UC.gold, borderRadius: BorderRadius.circular(9)),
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

  /// Compact white icon for the top row (36 wide so the row fits small phones).
  Widget _topIcon(IconData icon, String label, VoidCallback onTap, {bool flip = false}) {
    Widget i = Icon(
      icon,
      size: 24,
      color: Colors.white,
      shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
    );
    if (flip) i = Transform.flip(flipX: true, child: i);
    return Pressable(
      label: label,
      onTap: onTap,
      child: SizedBox(width: 36, height: 44, child: Center(child: i)),
    );
  }

  /// Bottom tool: white outline icon with a label (pink when switched on).
  Widget _tool(IconData icon, String label, VoidCallback onTap, {bool on = false}) => Pressable(
    label: label,
    onTap: onTap,
    child: SizedBox(
      width: 56,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 26,
            color: on ? const Color(0xFFFF8FAE) : Colors.white,
            shadows: const [Shadow(color: Color(0x66000000), blurRadius: 6)],
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            style: ts(11.5, w: FontWeight.w700, c: Colors.white),
          ),
        ],
      ),
    ),
  );

  /// Slim PK bar: my score | time left | their score. No names.
  Widget _pkBar(int mine, double pct) => ClipRRect(
    borderRadius: BorderRadius.circular(99),
    child: SizedBox(
      height: 16,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                flex: max(1, (pct * 1000).round()),
                child: Container(
                  color: UC.primary,
                  padding: const EdgeInsets.only(left: 8),
                  alignment: Alignment.centerLeft,
                  child: Text(
                    fmtIn(mine),
                    style: ts(9.5, w: FontWeight.w800, c: Colors.white, h: 1),
                  ),
                ),
              ),
              Expanded(
                flex: max(1, ((1 - pct) * 1000).round()),
                child: Container(
                  color: UC.deep,
                  padding: const EdgeInsets.only(right: 8),
                  alignment: Alignment.centerRight,
                  child: Text(
                    fmtIn(theirs),
                    style: ts(9.5, w: FontWeight.w800, c: Colors.white, h: 1),
                  ),
                ),
              ),
            ],
          ),
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .35), borderRadius: BorderRadius.circular(99)),
              child: Text(
                _clock(Duration(seconds: pkLeft)),
                style: ts(9.5, w: FontWeight.w800, c: UC.gold, h: 1.5),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
