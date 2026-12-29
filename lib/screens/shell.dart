import 'dart:ui' show ImageFilter, ColorFilter;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/referral.dart';
import '../theme.dart';
import '../widgets/ui.dart';
import 'home_screen.dart';
import 'menu_screens.dart';
import 'messages_screen.dart';
import 'reels_screen.dart';
import 'add_post_screen.dart';
import '../widgets/motion.dart';

/// Floating liquid-glass bottom bar: Home, Following | LIVE | Reels, Messages.
/// The round LIVE button sits in the middle and opens the Create sheet (Add post, Story, Go live).
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

/// Page order: Home, Following (people you follow), Reels, Messages. LIVE sits in the middle.
const _tabs = [
  (Icons.home_rounded, Icons.home_outlined, 'Home'),
  (Icons.people_alt_rounded, Icons.people_alt_outlined, 'Following'),
  (Icons.play_circle_fill_rounded, Icons.play_circle_outline_rounded, 'Reels'),
  (Icons.chat_bubble_rounded, Icons.chat_bubble_outline_rounded, 'Messages'),
];

class _ShellState extends State<Shell> with SingleTickerProviderStateMixin {
  int tab = 0;
  final _seen = <int>{0}; // build a tab the first time it is opened, then keep it alive
  late final AnimationController _in = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  late final Animation<double> _fade = CurvedAnimation(parent: _in, curve: Curves.easeOut);
  late final Animation<Offset> _slide = Tween(begin: const Offset(0, .015), end: Offset.zero).animate(CurvedAnimation(parent: _in, curve: Curves.easeOutCubic));

  void _go(int i) {
    if (i == tab) {
      if (i == 0) homeReset.value++; // Home again: back to the live grid, top of the list
      return;
    }
    HapticFeedback.selectionClick();
    setState(() {
      tab = i;
      _seen.add(i);
    });
    _in.forward(from: 0);
  }

  @override
  void initState() {
    super.initState();
    Referral.sync(); // friends who joined with my code since last time
  }

  @override
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      const HomeScreen(),
      const LiveListScreen(kind: LiveListKind.following, asTab: true),
      ReelsScreen(onBack: () => _go(0)),
      const MessagesScreen(),
    ];
    final pad = MediaQuery.paddingOf(context).bottom;
    return PopScope(
      canPop: tab != 2,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _go(0);
      },
      child: Scaffold(
        drawer: const AppDrawer(),
        extendBody: true,
        // the floating bar stays pinned to the bottom; pages handle the keyboard themselves
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            // Inactive tabs are fully offstage (kept alive, no paint, no ticks); only the
            // tab being opened fades in. A frozen fade used to leave one tab drawn on top.
            for (var i = 0; i < pages.length; i++)
              if (_seen.contains(i))
                Positioned.fill(
                  child: Offstage(
                    offstage: i != tab,
                    child: TickerMode(
                      enabled: i == tab,
                      child: FadeTransition(
                        opacity: i == tab ? _fade : kAlwaysCompleteAnimation,
                        child: SlideTransition(position: i == tab ? _slide : const AlwaysStoppedAnimation(Offset.zero), child: pages[i]),
                      ),
                    ),
                  ),
                ),
            // Reels is full screen: no bottom bar, a glass back button on top instead
            if (tab != 2)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                // tucked away while the keyboard is open (e.g. Home search) instead of riding up with it
                child: _KeyboardHide(
                  child: _TabBar(index: tab, dark: tab == 2, bottomInset: pad, onTap: _go, onLive: () => showCreateSheet(context)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

const _barH = 62.0;

/// Slides the tab bar off the bottom while the keyboard is up, so it never floats above it.
class _KeyboardHide extends StatelessWidget {
  final Widget child;
  const _KeyboardHide({required this.child});
  @override
  Widget build(BuildContext context) {
    final open = MediaQuery.viewInsetsOf(context).bottom > 0;
    return IgnorePointer(
      ignoring: open,
      child: AnimatedSlide(offset: open ? const Offset(0, 1.4) : Offset.zero, duration: const Duration(milliseconds: 180), curve: Curves.easeOut, child: child),
    );
  }
}

/// LIVE button: the Connect banner's rose-to-coral, in a deeper tone (client, 10 Dec 2026).
const _liveGradient = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFF3E7F), Color(0xFFFF7A59)]);

/// Apple-style liquid glass: the page blurs through a clear capsule with a bright
/// rim, and a smaller glass drop slides under the selected tab.
class _TabBar extends StatelessWidget {
  final int index;
  final bool dark;
  final double bottomInset;
  final ValueChanged<int> onTap;
  final VoidCallback onLive;
  const _TabBar({required this.index, required this.dark, required this.bottomInset, required this.onTap, required this.onLive});

  /// Five equal slots; the middle one (2) holds LIVE.
  static int _slot(int tab) => tab < 2 ? tab : tab + 1;

  Widget _tab(int i) {
    final on = i == index;
    final idle = dark ? Colors.white.withValues(alpha: .9) : UC.ink.withValues(alpha: .8);
    final color = on ? UC.primary : idle;
    return Expanded(
      child: Semantics(
        selected: on,
        button: true,
        label: _tabs[i].$3,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => onTap(i),
          child: SizedBox(
            height: _barH,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    AnimatedScale(
                      scale: on ? 1.08 : 1,
                      duration: const Duration(milliseconds: 260),
                      curve: Curves.easeOutBack,
                      child: Icon(on ? _tabs[i].$1 : _tabs[i].$2, size: 23, color: color),
                    ),
                    if (i == 3)
                      Positioned(
                        right: -3,
                        top: -2,
                        child: Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(color: Color(0xFFFF0A8C), shape: BoxShape.circle),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                ExcludeSemantics(
                  child: Text(
                    _tabs[i].$3,
                    maxLines: 1,
                    style: ts(10, w: on ? FontWeight.w800 : FontWeight.w600, c: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottom = bottomInset > 0 ? bottomInset : 10.0;
    // glass tint: barely-there white on light pages, smoky on dark (Reels)
    final tint = dark ? Colors.white.withValues(alpha: .10) : Colors.white.withValues(alpha: .42);
    final rim = Colors.white.withValues(alpha: dark ? .28 : .75);
    return SizedBox(
      height: _barH + bottom + 14,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          Positioned(
            left: 14,
            right: 14,
            bottom: bottom,
            child: Container(
              height: _barH,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .35 : .12),
                    blurRadius: 24,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: BackdropFilter(
                  filter: ImageFilter.compose(outer: ImageFilter.blur(sigmaX: 22, sigmaY: 22), inner: const ColorFilter.matrix(_saturate)),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: tint,
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: rim, width: 1),
                    ),
                    child: LayoutBuilder(
                      builder: (context, c) {
                        final w = c.maxWidth / 5;
                        return Stack(
                          children: [
                            // specular highlight along the top edge, like a water drop
                            Positioned(
                              left: 18,
                              right: 18,
                              top: 1,
                              height: 18,
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(99),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Colors.white.withValues(alpha: dark ? .18 : .55),
                                        Colors.white.withValues(alpha: 0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            // the glass drop under the selected tab
                            AnimatedPositioned(
                              duration: const Duration(milliseconds: 380),
                              curve: Curves.easeOutBack,
                              left: _slot(index) * w + 4,
                              width: w - 8,
                              top: 5,
                              bottom: 5,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: dark ? Colors.white.withValues(alpha: .16) : Colors.white.withValues(alpha: .7),
                                    borderRadius: BorderRadius.circular(99),
                                    border: Border.all(color: Colors.white.withValues(alpha: dark ? .3 : .9)),
                                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .06), blurRadius: 8, offset: const Offset(0, 2))],
                                  ),
                                ),
                              ),
                            ),
                            Row(
                              children: [
                                _tab(0),
                                _tab(1),
                                SizedBox(width: w),
                                _tab(2),
                                _tab(3),
                              ],
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
          ),
          // LIVE: orange-to-pink circle with a glass rim, raised over the bar
          Positioned(
            bottom: bottom + 2,
            child: Pressable(
              onTap: onLive,
              label: 'Create: add post, story or go live',
              child: Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  gradient: _liveGradient,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: .85), width: 2.5),
                  boxShadow: [BoxShadow(color: const Color(0xFFFF3E7F).withValues(alpha: .45), blurRadius: 18, offset: const Offset(0, 6))],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.videocam_rounded, color: Colors.white, size: 22),
                    Text(
                      'LIVE',
                      style: ts(10.5, w: FontWeight.w800, c: Colors.white, ls: .8, h: 1),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Boosts colour saturation behind the glass a little, as Apple's material does.
const _saturate = <double>[
  1.3, -0.25, -0.05, 0, 0, //
  -0.08, 1.15, -0.07, 0, 0, //
  -0.08, -0.25, 1.33, 0, 0, //
  0, 0, 0, 1, 0, //
];

/// Create sheet from the camera button: clean white, no gradients, Cancel to escape.
void showCreateSheet(BuildContext context) {
  HapticFeedback.selectionClick();
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    builder: (ctx) {
      void go(VoidCallback f) {
        Navigator.pop(ctx);
        f();
      }

      return Container(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 12 + MediaQuery.paddingOf(ctx).bottom),
        decoration: BoxDecoration(
          color: UC.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 36,
                height: 4,
                decoration: BoxDecoration(color: UC.line, borderRadius: BorderRadius.circular(9)),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Create',
              textAlign: TextAlign.center,
              style: ts(17, w: FontWeight.w800, c: UC.ink),
            ),
            const SizedBox(height: 10),
            _CreateRow(
              Icons.add_photo_alternate_rounded,
              'Add post',
              'Share a photo to your feed',
              color: UC.accent,
              () => go(() => Navigator.push(context, umiRoute((_) => const AddPostScreen()))),
            ),
            _CreateRow(
              Icons.auto_awesome_rounded,
              'Story',
              'Share a moment for 24 hours',
              color: const Color(0xFFB83CC9),
              () => go(() => Navigator.push(context, umiRoute((_) => const AddPostScreen(story: true)))),
            ),
            _CreateRow(Icons.videocam_rounded, 'Go live', 'Start streaming now', color: UC.primary, () => go(() => Navigator.pushNamed(context, '/golive'))),
            const SizedBox(height: 8),
            Pressable(
              label: 'Cancel',
              scale: .98,
              onTap: () => Navigator.pop(ctx),
              child: Container(
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(14)),
                child: Text(
                  'Cancel',
                  style: ts(15, w: FontWeight.w700, c: UC.ink),
                ),
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _CreateRow extends StatelessWidget {
  final IconData icon;
  final String label, sub;
  final VoidCallback onTap;

  /// Theme colour of the icon; its circle is a soft tint of the same colour.
  final Color color;
  const _CreateRow(this.icon, this.label, this.sub, this.onTap, {required this.color});
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    scale: .98,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.withValues(alpha: UC.dark ? .22 : .13),
              shape: BoxShape.circle,
              border: Border.all(color: color.withValues(alpha: .35)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: ts(16, w: FontWeight.w700, c: UC.ink),
                ),
                const SizedBox(height: 2),
                Text(
                  sub,
                  style: ts(13, w: FontWeight.w500, c: UC.muted),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: UC.muted, size: 22),
        ],
      ),
    ),
  );
}
