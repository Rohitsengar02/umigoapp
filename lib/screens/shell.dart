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
/// The round Go live button sits in the middle and opens a small menu (Go live / Add post).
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

  bool menu = false;

  void _go(int i) {
    if (menu) setState(() => menu = false);
    if (i == tab) {
      if (i == 0) homeReset.value++; // Home again: back to posts, top of the list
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
          // tap outside the Go live menu closes it
          if (menu)
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => setState(() => menu = false),
                child: ColoredBox(color: Colors.black.withValues(alpha: .18)),
              ),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _TabBar(index: tab, dark: tab == 2, bottomInset: pad, onTap: _go, onLive: () => setState(() => menu = !menu), liveOpen: menu),
          ),
          Positioned(
            left: 0,
            right: 0,
            bottom: pad + _barH + 22,
            child: IgnorePointer(
              ignoring: !menu,
              child: AnimatedSlide(
                duration: const Duration(milliseconds: 260),
                curve: Curves.easeOutBack,
                offset: menu ? Offset.zero : const Offset(0, .25),
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 180),
                  opacity: menu ? 1 : 0,
                  child: Center(
                    child: _LiveMenu(
                      onLive: () {
                        setState(() => menu = false);
                        Navigator.pushNamed(context, '/golive');
                      },
                      onPost: () {
                        setState(() => menu = false);
                        Navigator.push(context, umiRoute((_) => const AddPostScreen()));
                      },
                    ),
                  ),
                ),
              ),
            ),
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
  final bool liveOpen;
  const _TabBar({required this.index, required this.dark, required this.bottomInset, required this.onTap, required this.onLive, required this.liveOpen});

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
              label: 'Go live or add a post',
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
                  child: AnimatedRotation(
                    duration: const Duration(milliseconds: 240),
                    turns: liveOpen ? .125 : 0,
                    child: Icon(liveOpen ? Icons.add_rounded : Icons.videocam_rounded, color: Colors.white, size: liveOpen ? 30 : 26),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Small menu above the Go live button.
class _LiveMenu extends StatelessWidget {
  final VoidCallback onLive, onPost;
  const _LiveMenu({required this.onLive, required this.onPost});

  Widget _row(IconData icon, String label, String sub, VoidCallback onTap) => Pressable(
    onTap: onTap,
    label: label,
    scale: .97,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: const BoxDecoration(gradient: UC.brandGradient, shape: BoxShape.circle),
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: ts(15, w: FontWeight.w800, c: UC.ink),
              ),
              Text(
                sub,
                style: ts(11.5, w: FontWeight.w600, c: UC.muted),
              ),
            ],
          ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    width: 220,
    padding: const EdgeInsets.symmetric(vertical: 6),
    decoration: BoxDecoration(
      color: UC.card,
      borderRadius: BorderRadius.circular(22),
      boxShadow: [BoxShadow(color: UC.inkA(.18), blurRadius: 30, offset: const Offset(0, 12))],
    ),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        _row(Icons.videocam_rounded, 'Go live', 'Start a live now', onLive),
        Divider(height: 1, indent: 64, endIndent: 14, color: UC.line),
        _row(Icons.add_photo_alternate_rounded, 'Add post', 'Share a photo', onPost),
      ],
    ),
  );
}
