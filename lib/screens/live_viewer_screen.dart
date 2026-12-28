import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/watch_thumbs.dart';
import '../live/live_session.dart';
import '../live/rooms_feed.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/live_extras.dart';
import '../widgets/live_widgets.dart';
import '../data/social_data.dart' show LiveAccess;
import '../widgets/mod_widgets.dart';
import '../widgets/skeleton.dart';
import 'gift_sheet.dart';
import '../widgets/gift_bar.dart';
import '../widgets/viewer_panel.dart';
import '../widgets/voice_typing.dart';
import '../widgets/gift_icons.dart';
import '../widgets/tip_menu_card.dart';
import '../widgets/pay_sheet.dart';
import '../data/social_data.dart' show Creator;
import 'creator_profile_screen.dart' show openCreator;

/// Watching someone live: video, chat, likes, gifts.
class LiveViewerScreen extends StatefulWidget {
  final LiveSession Function() create;
  final Host? demoHost;

  /// Called with true while the chat panel is open, so a swipe pager can stop scrolling.
  final ValueChanged<bool>? onLock;
  const LiveViewerScreen._(this.create, this.demoHost, {super.key, this.onLock});

  factory LiveViewerScreen.demo(Host h, {Key? key, ValueChanged<bool>? onLock}) => LiveViewerScreen._(
    () => LiveSession.viewer(roomName: 'demo_${h.id}', hostName: h.name, demoHost: h, title: h.title),
    h,
    key: key,
    onLock: onLock,
  );

  /// [access]/[fee] come from the room list so a private live is covered at once,
  /// before the host's full setup arrives.
  factory LiveViewerScreen.real({
    required String room,
    required String hostName,
    String title = '',
    String access = 'public',
    int fee = 0,
    Key? key,
    ValueChanged<bool>? onLock,
  }) => LiveViewerScreen._(
    () => LiveSession.viewer(
      roomName: room,
      hostName: hostName,
      title: title,
      setup: LiveSetup(access: LiveAccess.values.where((a) => a.name == access).firstOrNull ?? LiveAccess.public, entryFee: fee, tipsOn: false, goalOn: false),
    ),
    null,
    key: key,
    onLock: onLock,
  );

  @override
  State<LiveViewerScreen> createState() => _LiveViewerScreenState();
}

class _LiveViewerScreenState extends State<LiveViewerScreen> {
  late final LiveSession s = widget.create();
  final draft = TextEditingController();

  /// While the chat box is focused, Tip and Super Chat step aside so the box can grow.
  late final FocusNode inputFocus = FocusNode()
    ..addListener(() {
      if (mounted) setState(() {});
    });
  late final voice = VoiceTyping(draft);
  bool showEmojis = false;
  bool showTips = false;
  bool showGifts = false;

  @override
  void initState() {
    super.initState();
    s.start();
    if (!s.demo) {
      AppState.I.addWatched(s.hostIdentity, s.hostName, s.title);
      _keepThumb();
      _thumbTimer = Timer.periodic(const Duration(seconds: 35), (_) => _keepThumb());
    }
  }

  Timer? _thumbTimer;

  /// Saves the live's newest snapshot for Watch history.
  void _keepThumb() {
    final url = RoomsFeed.I.rooms.where((r) => r.name == s.roomName).firstOrNull?.img;
    if (url != null) WatchThumbs.I.capture(s.hostIdentity, url);
  }

  bool get following => AppState.I.isFollowing(s.hostIdentity);

  @override
  void dispose() {
    _thumbTimer?.cancel();
    voice.dispose();
    draft.dispose();
    inputFocus.dispose();
    s.dispose();
    super.dispose();
  }

  void send() {
    final why = s.sendChat(draft.text);
    if (why != null) toast(context, why);
    // keep the text if it was stopped so the viewer can fix it
    if (why == null || why.startsWith('Some words')) {
      draft.clear();
      if (showEmojis) setState(() => showEmojis = false);
    }
  }

  bool panelOpen = false;
  bool chatHidden = false;

  void _setPanel(bool open) {
    setState(() => panelOpen = open);
    widget.onLock?.call(open);
  }

  void toggleChat() => setState(() => chatHidden = !chatHidden);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final size = MediaQuery.sizeOf(context);
    final h = widget.demoHost;
    // when the menu is open the video shrinks to the top and the panel takes the rest
    // the Scaffold shrinks its body for the keyboard; read the keyboard height out here
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    final bodyH = size.height - kb;
    // when the menu is open the video shrinks to the top and the panel takes the rest;
    // with the keyboard up the video becomes a thin strip so the chat input stays visible
    final openVideoH = (size.height * .45).clamp(220.0, 440.0) + pad.top;
    final videoH = !panelOpen
        ? size.height
        : kb > 0
        ? math.min(openVideoH, math.max(pad.top + 64, bodyH * .26))
        : openVideoH;
    const dur = Duration(milliseconds: 280);
    const curve = Curves.easeOutCubic;
    return PopScope(
      canPop: !panelOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _setPanel(false);
      },
      child: Scaffold(
        backgroundColor: UC.night,
        resizeToAvoidBottomInset: true,
        body: ListenableBuilder(
          listenable: Listenable.merge([s, AppState.I]),
          builder: (context, _) => Stack(
            children: [
              AnimatedPositioned(
                duration: dur,
                curve: curve,
                left: 0,
                right: 0,
                top: 0,
                height: videoH,
                child: Stack(
                  children: [
                    Positioned.fill(
                      child: GestureDetector(
                        // tapping the video while the panel is up minimises it
                        onTap: panelOpen ? () => _setPanel(false) : null,
                        onDoubleTap: s.sendLike,
                        child: LiveVideo(track: s.remoteVideo, fallbackImg: h?.img, heroTag: h == null ? null : 'live_${h.id}'),
                      ),
                    ),
                    if (s.videoHidden) const Positioned.fill(child: VideoBlockedOverlay()),
                    const Positioned.fill(child: ShadeOverlay()),
                    if (s.connecting)
                      const Positioned.fill(child: LiveConnectingSkeleton())
                    else if (!s.demo && s.remoteVideo == null)
                      Center(
                        child: Padding(
                          padding: const EdgeInsets.all(30),
                          child: Text(
                            s.error != null
                                ? 'Could not join: ${s.error}'
                                : s.ended
                                ? '${s.hostName} ended the live.'
                                : 'Waiting for ${s.hostName}\'s camera…',
                            textAlign: TextAlign.center,
                            style: ts(15, w: FontWeight.w700, c: Colors.white),
                          ),
                        ),
                      ),
                    Positioned(left: 0, right: 0, top: pad.top + 8, child: _topBar(h)),
                  ],
                ),
              ),
              // overlays that only show on the full-screen video
              ..._overlay(pad, h, hidden: panelOpen),
              // half-bottom panel
              AnimatedPositioned(
                duration: dur,
                curve: curve,
                left: 0,
                right: 0,
                top: panelOpen ? videoH - 16 : size.height,
                bottom: panelOpen ? 0 : -size.height,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                  child: ViewerPanel(
                    s: s,
                    keyboardOpen: kb > 0,
                    host: h,
                    chatHidden: chatHidden,
                    toggleChat: toggleChat,
                    onClose: () => _setPanel(false),
                    onFanClub: (c) => _joinFanClub(c),
                  ),
                ),
              ),
              if (!canWatch(s) && s.endReason == null)
                Positioned.fill(
                  child: PrivateGate(s: s, img: h?.img, onLeave: () => Navigator.pop(context)),
                ),
              if (s.endReason != null) Positioned.fill(child: LiveEndedCard(text: s.endReason!)),
            ],
          ),
        ),
      ),
    );
  }

  /// Tapping the host's photo or name opens their profile page.
  void _openHost(Host? h) {
    final c = liveCreator(s, h);
    if (c == null) return toast(context, '${s.hostName}\'s profile is not available yet');
    openCreator(context, c.id);
  }

  /// Fan Club = the creator's monthly membership, paid in coins.
  Future<void> _joinFanClub(Creator c) async {
    final first = c.name.split(' ').first;
    final price = c.subPrice > 0 ? c.subPrice : 99;
    await showPaySheet(
      context,
      title: 'Join $first\'s Fan Club',
      sub: 'Back $first every month and stand out in their lives.',
      price: price,
      icon: Icons.workspace_premium_rounded,
      img: c.img,
      cta: 'Join for $price coins',
      period: 'month',
      perks: const ['Fan badge next to your name', 'Subscriber-only lives and posts', 'Chat with the creator for free'],
      pay: () => AppState.I.subscribe(c.id, price),
    );
    if (mounted) setState(() {});
  }

  /// Slim header: back, host, Follow, then sound / chat / menu / more.
  Widget _topBar(Host? h) => Padding(
    padding: const EdgeInsets.only(left: 2, right: 8),
    child: Row(
      children: [
        IconButton(
          tooltip: 'Leave live',
          visualDensity: VisualDensity.compact,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: Colors.white),
          onPressed: () => Navigator.maybePop(context),
        ),
        GestureDetector(
          onTap: () => _openHost(h),
          child: SizedBox(
            width: 36,
            height: 42,
            child: Stack(
              clipBehavior: Clip.none,
              alignment: Alignment.topCenter,
              children: [
                Avatar(img: h?.img, name: s.hostName, size: 34, border: UC.primary, borderW: 1.5),
                Positioned(
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                    decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(4)),
                    child: Text(
                      'LIVE',
                      style: ts(7.5, w: FontWeight.w800, c: Colors.white, ls: .4),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 7),
        GestureDetector(
          onTap: () => _openHost(h),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 108),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: Text(
                        s.hostName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, w: FontWeight.w800, c: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 3),
                    const Icon(Icons.verified_rounded, size: 12, color: UC.primary),
                  ],
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.visibility_outlined, size: 11, color: Colors.white.withValues(alpha: .85)),
                    const SizedBox(width: 3),
                    Text(
                      fmtK(s.viewers),
                      style: ts(10.5, w: FontWeight.w700, c: Colors.white.withValues(alpha: .85)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          onTap: () => setState(() => AppState.I.toggleFollow(s.hostIdentity, s.hostName)),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 26,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            alignment: Alignment.center,
            decoration: BoxDecoration(color: following ? Colors.white.withValues(alpha: .2) : UC.primary, borderRadius: BorderRadius.circular(99)),
            child: Text(
              following ? 'Following' : '+ Follow',
              style: ts(11, w: FontWeight.w800, c: Colors.white),
            ),
          ),
        ),
        const Spacer(),
        RoundGlassButton(
          s.soundOff ? Icons.volume_off_rounded : Icons.volume_up_rounded,
          tooltip: s.soundOff ? 'Sound on' : 'Mute sound',
          size: 30,
          onTap: s.toggleSound,
        ),
        const SizedBox(width: 5),
        RoundGlassButton(
          chatHidden ? Icons.speaker_notes_off_outlined : Icons.chat_outlined,
          tooltip: chatHidden ? 'Show chat' : 'Hide chat',
          size: 30,
          onTap: toggleChat,
        ),
        const SizedBox(width: 5),
        Stack(
          clipBehavior: Clip.none,
          children: [
            RoundGlassButton(
              panelOpen ? Icons.close_fullscreen_rounded : Icons.grid_view_rounded,
              tooltip: panelOpen ? 'Back to full video' : 'Chat and options',
              size: 30,
              onTap: () {
                FocusScope.of(context).unfocus();
                _setPanel(!panelOpen);
              },
            ),
            if (!panelOpen)
              Positioned(
                right: 0,
                top: 0,
                child: IgnorePointer(
                  child: Container(
                    width: 7,
                    height: 7,
                    decoration: const BoxDecoration(color: UC.primary, shape: BoxShape.circle),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(width: 5),
        RoundGlassButton(
          Icons.more_vert_rounded,
          tooltip: 'More',
          size: 30,
          onTap: () => showLiveMore(context, s, chatHidden: chatHidden, toggleChat: toggleChat),
        ),
      ],
    ),
  );

  List<Widget> _overlay(EdgeInsets pad, Host? h, {required bool hidden}) {
    Widget fade(Widget w) => AnimatedOpacity(
      opacity: hidden ? 0 : 1,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(ignoring: hidden, child: w),
    );
    // "hide chat" clears everything but the host, the top bar and the bottom bar
    Widget clean(Widget w) => AnimatedOpacity(
      opacity: hidden || chatHidden ? 0 : 1,
      duration: const Duration(milliseconds: 180),
      child: IgnorePointer(ignoring: hidden || chatHidden, child: w),
    );
    final chips = <Widget>[
      if (s.setup.isPrivate)
        GlassPill(
          child: Row(
            children: [
              Icon(s.setup.access == LiveAccess.paid ? Icons.lock_rounded : Icons.workspace_premium_rounded, size: 12, color: UC.gold),
              const SizedBox(width: 4),
              Text(
                s.setup.access == LiveAccess.paid ? 'Private' : 'Subs',
                style: ts(10.5, w: FontWeight.w800, c: Colors.white),
              ),
            ],
          ),
        ),
    ];
    return [
      Positioned(
        left: 10,
        top: pad.top + 56,
        child: clean(
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [for (final c in chips) Padding(padding: const EdgeInsets.only(right: 6), child: c)],
              ),
              if (s.setup.goalOn) ...[const SizedBox(height: 6), GestureDetector(onTap: () => setState(() => showTips = true), child: GoalBar(s))],
            ],
          ),
        ),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: pad.top + (s.setup.goalOn ? 180 : 100),
        child: clean(ModNoticeBanner(notices: s.notices)),
      ),
      Positioned(
        left: 0,
        right: 0,
        top: pad.top + 250,
        child: clean(GiftOverlay(gifts: s.gifts)),
      ),
      Positioned(
        right: 12,
        bottom: 78 + pad.bottom,
        child: fade(FloatingHearts(taps: s.likeTaps)),
      ),
      if (!chatHidden)
        Positioned(
          left: 8,
          width: 215,
          bottom:
              (showGifts
                  ? 150
                  : showEmojis
                  ? 122
                  : 72) +
              pad.bottom,
          height: 170,
          child: fade(
            ChatFeed(
              compact: true,
              hideMod: true,
              events: s.events,
              onTap: (e) => showReportSheet(context, s, target: e),
            ),
          ),
        ),
      if (showEmojis && !chatHidden)
        Positioned(
          left: 10,
          right: 10,
          bottom: pad.bottom + 70,
          child: fade(EmojiStrip(onPick: (e) => insertAtCursor(draft, e))),
        ),
      // see-through gift row over the video; tap a gift to send it
      if (showGifts)
        Positioned(
          left: 4,
          right: 4,
          bottom: pad.bottom + 68,
          child: fade(
            GiftCarouselBar(
              onSend: (g) {
                if (s.sendGift(g, 1)) return true;
                toast(context, 'Not enough coins for ${g.name}');
                Navigator.pushNamed(context, '/coins');
                return false;
              },
              onMore: () => showGiftSheet(context, s),
            ),
          ),
        ),
      // tip menu slides up when opened and slides back down once a tip is sent
      if (!chatHidden)
        Positioned(
          right: 10,
          bottom: pad.bottom + 74,
          width: (MediaQuery.sizeOf(context).width * .66).clamp(240.0, 300.0),
          child: fade(
            IgnorePointer(
              ignoring: !showTips,
              child: AnimatedSlide(
                offset: showTips ? Offset.zero : const Offset(0, .35),
                duration: const Duration(milliseconds: 260),
                curve: showTips ? Curves.easeOutCubic : Curves.easeInCubic,
                child: AnimatedOpacity(
                  opacity: showTips ? 1 : 0,
                  duration: const Duration(milliseconds: 200),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .55),
                    child: TipMenuCard(s: s, onClose: () => setState(() => showTips = false), onTipped: () => setState(() => showTips = false)),
                  ),
                ),
              ),
            ),
          ),
        ),
      // bottom bar: input (emoji, text, mic, send) + Gift + Tip + Super Chat
      Positioned(
        left: 10,
        right: 10,
        bottom: pad.bottom + 10,
        child: fade(
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 9),
                  child: GlassPill(
                    expand: true,
                    height: 42,
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ListenableBuilder(
                      listenable: Listenable.merge([voice, draft]),
                      builder: (context, _) => Row(
                        children: [
                          _inputIcon(
                            showEmojis ? Icons.keyboard_rounded : Icons.emoji_emotions_outlined,
                            showEmojis ? 'Hide emojis' : 'Emojis',
                            () => setState(() {
                              showEmojis = !showEmojis;
                              if (showEmojis) showGifts = false;
                            }),
                            color: showEmojis ? UC.gold : Colors.white,
                          ),
                          Expanded(
                            child: TextField(
                              controller: draft,
                              focusNode: inputFocus,
                              onSubmitted: (_) => send(),
                              textInputAction: TextInputAction.send,
                              style: ts(13, w: FontWeight.w600, c: Colors.white),
                              cursorColor: Colors.white,
                              enabled: !s.chatMuted,
                              decoration: InputDecoration(
                                hintText: s.chatMuted
                                    ? 'You are muted for now'
                                    : voice.listening
                                    ? 'Listening…'
                                    : s.slowModeSec > 0
                                    ? 'Slow mode: ${s.slowModeSec}s'
                                    : 'Say something…',
                                hintStyle: ts(13, w: FontWeight.w600, c: Colors.white.withValues(alpha: .75)),
                              ),
                            ),
                          ),
                          _inputIcon(
                            voice.listening ? Icons.stop_circle_rounded : Icons.mic_none_rounded,
                            voice.listening ? 'Stop voice typing' : 'Voice typing',
                            () async {
                              final why = await voice.toggle();
                              if (why != null && mounted) toast(this.context, why);
                            },
                            color: voice.listening ? UC.primary : Colors.white,
                          ),
                          // Super Chat lives only in the round button on the right (Rohit, 15 Dec 2026)
                          if (draft.text.trim().isNotEmpty)
                            RoundGlassButton(Icons.send_rounded, tooltip: 'Send comment', size: 34, color: Colors.white, onTap: send),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              _labeled(
                'giftbox',
                'Gift',
                UC.primary,
                () => setState(() {
                  showGifts = !showGifts;
                  if (showGifts) {
                    showEmojis = false;
                    showTips = false;
                  }
                }),
                on: showGifts,
              ),
              if (!inputFocus.hasFocus) ...[
                _labeled('tiphand', 'Tip', const Color(0xFFFF3D7F), () => setState(() => showTips = !showTips), on: showTips),
                _labeled('superchat', 'Super Chat', UC.gold, () => showSuperChat(context, s)),
              ],
            ],
          ),
        ),
      ),
    ];
  }

  Widget _inputIcon(IconData icon, String label, VoidCallback onTap, {Color color = Colors.white}) => Tooltip(
    message: label,
    child: InkResponse(
      onTap: onTap,
      radius: 20,
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Icon(icon, size: 22, color: color),
      ),
    ),
  );

  /// Colourful icon in a dark glass circle with a thin ring, label underneath.
  Widget _labeled(String svg, String label, Color ring, VoidCallback onTap, {bool on = false}) => Semantics(
    button: true,
    label: label,
    child: GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: SizedBox(
        width: 56,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .35),
                shape: BoxShape.circle,
                border: Border.all(color: ring, width: on ? 2.5 : 1.5),
                boxShadow: on ? [BoxShadow(color: ring.withValues(alpha: .6), blurRadius: 14)] : null,
              ),
              child: GiftIcon(svg, size: 26),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: ts(9.5, w: FontWeight.w700, c: Colors.white),
            ),
          ],
        ),
      ),
    ),
  );
}
