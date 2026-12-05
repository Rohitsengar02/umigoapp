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

/// Bottom bar at the very bottom of the screen: Home, Following | Go live | Reels, Chat.
/// The round camera button sits in the middle and opens the Create sheet (Add post, Story, Go live).
class Shell extends StatefulWidget {
  const Shell({super.key});
  @override
  State<Shell> createState() => _ShellState();
}

const _tabs = [
  (Icons.home_rounded, Icons.home_outlined, 'Home'),
  (Icons.favorite_rounded, Icons.favorite_border_rounded, 'Following'),
  (Icons.play_circle_rounded, Icons.play_circle_outline_rounded, 'Reels'),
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
    final pages = [const HomeScreen(), const LiveListScreen(kind: LiveListKind.following, asTab: true), const ReelsScreen(), const MessagesScreen()];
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
            child: _TabBar(index: tab, dark: tab == 2, bottomInset: pad, onTap: _go, onLive: () => showCreateSheet(context)),
          ),
        ],
      ),
    );
  }
}

const _barH = 62.0;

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
    Widget icon = Icon(on ? _tabs[i].$1 : _tabs[i].$2, size: 26, color: on ? Colors.white : idle);
    // active tab: icon (and label) in the brand pink gradient; inactive stay plain
    Widget label = Text(
      _tabs[i].$3,
      style: ts(10.5, w: on ? FontWeight.w800 : FontWeight.w600, c: on ? Colors.white : idle),
    );
    if (on) {
      icon = ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (r) => UC.brandGradient.createShader(r), child: icon);
      label = ShaderMask(blendMode: BlendMode.srcIn, shaderCallback: (r) => UC.brandGradient.createShader(r), child: label);
    }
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
                AnimatedScale(duration: const Duration(milliseconds: 260), curve: Curves.easeOutBack, scale: on ? 1.08 : 1, child: icon),
                const SizedBox(height: 3),
                ExcludeSemantics(child: label),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tint = dark ? const Color(0xE6111111) : UC.glassStrong;
    const r = BorderRadius.vertical(top: Radius.circular(26));
    return SizedBox(
      height: _barH + bottomInset + 24,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.bottomCenter,
        children: [
          // the bar itself, flush with the bottom edge (safe area is inside it)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Glass(
              tint: tint,
              radius: r,
              child: Padding(
                padding: EdgeInsets.only(bottom: bottomInset),
                child: SizedBox(
                  height: _barH,
                  child: Row(children: [_tab(0), _tab(1), const SizedBox(width: 84), _tab(2), _tab(3)]),
                ),
              ),
            ),
          ),
          // Go live: same round gradient button, raised in the centre
          Positioned(
            top: 0,
            child: Pressable(
              onTap: onLive,
              label: 'Create: add post, story or go live',
              child: Container(
                width: 66,
                height: 66,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: dark ? const Color(0xFF111111) : UC.card,
                  shape: BoxShape.circle,
                  boxShadow: [BoxShadow(color: UC.inkA(.12), blurRadius: 14, offset: const Offset(0, -2))],
                ),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: UC.brandGradient,
                    shape: BoxShape.circle,
                    boxShadow: [BoxShadow(color: UC.primary.withValues(alpha: .4), blurRadius: 14, offset: const Offset(0, 5))],
                  ),
                  child: const Icon(Icons.videocam_rounded, color: Colors.white, size: 26),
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
