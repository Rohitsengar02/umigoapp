import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/ui.dart';
import 'home_screen.dart';
import 'menu_screens.dart';
import 'messages_screen.dart';
import 'reels_screen.dart';
import 'add_post_screen.dart';
import '../widgets/motion.dart';

/// Floating white bottom bar: For You, Explore | LIVE | Connect, Chat.
/// The round LIVE button sits in the middle and opens the Create sheet (Add post, Story, Go live).
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

/// For You = Home, Explore = Reels, Connect = people you follow, Chat = messages.
const _tabs = [
  (Icons.home_rounded, Icons.home_outlined, 'For You'),
  (Icons.explore_rounded, Icons.explore_outlined, 'Explore'),
  (Icons.people_alt_rounded, Icons.people_alt_outlined, 'Connect'),
  (Icons.chat_bubble_rounded, Icons.chat_bubble_outline_rounded, 'Chat'),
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
  void dispose() {
    _in.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [const HomeScreen(), const ReelsScreen(), const LiveListScreen(kind: LiveListKind.following, asTab: true), const MessagesScreen()];
    final pad = MediaQuery.paddingOf(context).bottom;
    return Scaffold(
      drawer: const AppDrawer(),
      extendBody: true,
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
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _TabBar(index: tab, dark: tab == 1, bottomInset: pad, onTap: _go, onLive: () => showCreateSheet(context)),
          ),
        ],
      ),
    );
  }
}

const _barH = 58.0;

/// Orange-to-pink of the LIVE button.
const _liveGradient = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0xFFFF8A00), Color(0xFFFF0A8C)]);

class _TabBar extends StatelessWidget {
  final int index;
  final bool dark;
  final double bottomInset;
  final ValueChanged<int> onTap;
  final VoidCallback onLive;
  const _TabBar({required this.index, required this.dark, required this.bottomInset, required this.onTap, required this.onLive});

  Widget _tab(int i) {
    final on = i == index;
    final idle = dark ? Colors.white.withValues(alpha: .85) : UC.ink;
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
                    Icon(on ? _tabs[i].$1 : _tabs[i].$2, size: 22, color: color),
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
                    style: ts(10.5, w: on ? FontWeight.w800 : FontWeight.w600, c: color),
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
    final fill = dark ? const Color(0xF0181818) : UC.card;
    final bottom = bottomInset > 0 ? bottomInset : 10.0;
    return SizedBox(
      height: _barH + bottom + 16,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // floating rounded bar with a soft shadow
          Positioned(
            left: 12,
            right: 12,
            bottom: bottom,
            child: Container(
              height: _barH,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(99),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? .3 : .10),
                    blurRadius: 20,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(children: [_tab(0), _tab(1), const SizedBox(width: 76), _tab(2), _tab(3)]),
            ),
          ),
          // LIVE: big orange-to-pink circle with a soft pink glow, raised over the bar
          Positioned(
            bottom: bottom - 2,
            child: Pressable(
              onTap: onLive,
              label: 'Create: add post, story or go live',
              child: Container(
                width: 70,
                height: 70,
                decoration: BoxDecoration(
                  gradient: _liveGradient,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: const Color(0xFFFF0A8C).withValues(alpha: .35), blurRadius: 18, offset: const Offset(0, 6))],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.videocam_rounded, color: Colors.white, size: 24),
                    Text(
                      'LIVE',
                      style: ts(11, w: FontWeight.w800, c: Colors.white, ls: .8, h: 1),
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
              Icons.add_box_outlined,
              'Add post',
              'Share a photo to your feed',
              () => go(() => Navigator.push(context, umiRoute((_) => const AddPostScreen()))),
            ),
            _CreateRow(
              Icons.add_circle_outline_rounded,
              'Story',
              'Share a moment for 24 hours',
              () => go(() => Navigator.push(context, umiRoute((_) => const AddPostScreen(story: true)))),
            ),
            _CreateRow(Icons.videocam_outlined, 'Go live', 'Start streaming now', () => go(() => Navigator.pushNamed(context, '/golive'))),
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
  const _CreateRow(this.icon, this.label, this.sub, this.onTap);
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
            decoration: BoxDecoration(color: UC.surface, shape: BoxShape.circle),
            child: Icon(icon, color: UC.ink, size: 24),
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
