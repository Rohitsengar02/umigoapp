import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show fmtK;
import '../data/social_data.dart' show creatorById;
import '../live/token_api.dart';
import '../live/rooms_feed.dart';
import '../screens/live_swipe_screen.dart';
import '../theme.dart';
import 'common.dart';
import 'skeleton.dart';
import 'motion.dart';
import 'ui.dart';

/// Opens a live as a viewer, inside a vertical pager of every live (swipe for the next one).
void openLive(BuildContext context, LiveRoomInfo r) {
  final all = RoomsFeed.I.withDemo;
  var i = all.indexWhere((x) => x.name == r.name);
  final list = i < 0 ? [r, ...all] : all;
  if (i < 0) i = 0;
  Navigator.push(context, umiRoute((_) => LiveSwipeScreen(rooms: list, start: i)));
}

/// How long a live has been on, short enough for a card chip: "now", "4m", "1h 5m".
String startedAgo(int startedAt) {
  if (startedAt <= 0) return 'now';
  final m = DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(startedAt)).inMinutes;
  if (m < 1) return 'now';
  if (m < 60) return '${m}m';
  final h = m ~/ 60;
  return m % 60 == 0 ? '${h}h' : '${h}h ${m % 60}m';
}

/// Stable gradient per host so every real live gets its own colour.
LinearGradient hostGradient(String key) {
  const sets = [
    [UC.primary, UC.accent],
    [Color(0xFF2B2B2B), UC.primary],
    [Color(0xFFE5677F), Color(0xFFFF9F80)],
    [Color(0xFFB8325E), Color(0xFF3A3A3A)],
    [Color(0xFFE5677F), Color(0xFFFFC46B)],
  ];
  final c = sets[key.hashCode.abs() % sets.length];
  return LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: c);
}

String _initial(String n) => n.isEmpty ? '?' : n.characters.first.toUpperCase();

/// Minimal grid card: photo, a small LIVE tag, then name and viewers at the bottom. Nothing else.
class LiveGridCard extends StatelessWidget {
  final LiveRoomInfo r;

  /// Shows when the live started instead of the viewer count (New tab).
  final bool showAge;
  final double radius;

  /// Home look: rose LIVE badge, host colour behind cards without a photo, soft coloured shadow.
  final bool colorful;

  /// Shows a ✕ that takes the card off this page.
  final VoidCallback? onRemove;
  const LiveGridCard(this.r, {super.key, this.showAge = false, this.radius = 10, this.colorful = false, this.onRemove});
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: () => openLive(context, r),
    scale: .97,
    label: 'Watch ${r.hostName} live',
    child: Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: colorful ? [BoxShadow(color: hostGradient(r.hostId).colors.first.withValues(alpha: .18), blurRadius: 10, offset: const Offset(0, 4))] : null,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          r.img != null
              ? fadeInAsset(r.img!)
              : DecoratedBox(
                  decoration: colorful ? BoxDecoration(gradient: hostGradient(r.hostId)) : BoxDecoration(color: UC.surface),
                  child: Center(
                    child: Text(_initial(r.hostName), style: ds(56, c: colorful ? Colors.white.withValues(alpha: .35) : UC.muted.withValues(alpha: .5))),
                  ),
                ),
          // light scrim at the bottom only, so the name stays readable on any photo
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 64,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x73000000)]),
              ),
            ),
          ),
          Positioned(
            left: 8,
            top: 8,
            child: Row(
              children: [
                colorful ? const LiveBadge(scale: .9) : const _LiveTag(),
                if (r.isPrivate) ...[
                  const SizedBox(width: 4),
                  Container(
                    height: 20,
                    width: 20,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(5)),
                    child: const Icon(Icons.lock_rounded, size: 12, color: Colors.white),
                  ),
                ],
              ],
            ),
          ),
          Positioned(
            left: 10,
            right: 10,
            bottom: 9,
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    r.hostName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13.5, w: FontWeight.w700, c: Colors.white),
                  ),
                ),
                Icon(showAge ? Icons.schedule_rounded : Icons.visibility_outlined, size: 13, color: Colors.white.withValues(alpha: .85)),
                const SizedBox(width: 3),
                Text(
                  showAge ? startedAgo(r.startedAt) : fmtK(r.viewers),
                  style: ts(12, w: FontWeight.w600, c: Colors.white.withValues(alpha: .9)),
                ),
              ],
            ),
          ),
          if (onRemove != null) Positioned(right: 2, top: 2, child: RemoveX(onRemove!, label: 'Remove ${r.hostName}')),
        ],
      ),
    ),
  );
}

/// Small flat LIVE tag: red dot and text on a dark chip. No glow.
class _LiveTag extends StatelessWidget {
  const _LiveTag();
  @override
  Widget build(BuildContext context) => Container(
    height: 20,
    padding: const EdgeInsets.symmetric(horizontal: 6),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(5)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: const BoxDecoration(color: Color(0xFFFF3B4E), shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(
          'LIVE',
          style: ts(10, w: FontWeight.w800, c: Colors.white, ls: .4),
        ),
      ],
    ),
  );
}

/// Friendly empty state used wherever a list of real lives can be empty.
class NoLives extends StatelessWidget {
  final bool serverConfigured;
  final String? error;
  final String emptyText;
  const NoLives({super.key, required this.serverConfigured, this.error, this.emptyText = 'Nobody is live right now.'});
  @override
  Widget build(BuildContext context) {
    final (icon, title, sub, btn, route) = !serverConfigured
        ? (Icons.cloud_off_rounded, 'Connect your live server', 'Add your server address to see real lives.', 'Add server', '/server')
        : error != null
        ? (Icons.wifi_off_rounded, error!, 'The server may be waking up. Pull down to try again.', 'Server settings', '/server')
        : (Icons.videocam_rounded, emptyText, 'Be the first to go live. Your fans will see you here.', 'Go live', '/golive');
    return SoftCard(
      padding: const EdgeInsets.fromLTRB(22, 28, 22, 22),
      child: Column(
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [UC.blush, UC.peach], begin: Alignment.topLeft, end: Alignment.bottomRight),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
            ),
            child: Icon(icon, color: UC.primary, size: 32),
          ),
          const SizedBox(height: 14),
          Text(title, textAlign: TextAlign.center, style: ds(21)),
          const SizedBox(height: 6),
          Text(
            sub,
            textAlign: TextAlign.center,
            style: ts(14, w: FontWeight.w500, c: UC.muted, h: 1.45),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: 190,
            child: PrimaryButton(btn, height: 48, dark: true, icon: Icons.arrow_forward_rounded, onTap: () => Navigator.pushNamed(context, route)),
          ),
        ],
      ),
    );
  }
}

/// 2-column grid of live cards as a sliver.
Widget liveGridSliver(
  List<LiveRoomInfo> list, {
  bool showAge = false,
  double gap = 12,
  double radius = 28,
  bool colorful = false,
  ValueChanged<LiveRoomInfo>? onRemove,
}) => SliverGrid.builder(
  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: gap, crossAxisSpacing: gap, mainAxisExtent: 240),
  itemCount: list.length,
  itemBuilder: (_, i) => StaggerIn(
    index: i,
    stepMs: 50,
    baseMs: 0,
    child: LiveGridCard(list[i], showAge: showAge, radius: radius, colorful: colorful, onRemove: onRemove == null ? null : () => onRemove(list[i])),
  ),
);

/// Home's live grid: 2 columns of [HomeLiveCard] with 10px gaps.
Widget homeLiveGridSliver(List<LiveRoomInfo> list, {bool showAge = false}) => SliverGrid.builder(
  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, mainAxisSpacing: 10, crossAxisSpacing: 10, childAspectRatio: .74),
  itemCount: list.length,
  itemBuilder: (_, i) => StaggerIn(
    index: i,
    stepMs: 50,
    baseMs: 0,
    child: HomeLiveCard(list[i], showAge: showAge),
  ),
);

/// Home card: rose LIVE badge and viewers on top; avatar, name, tick and the live's title at the bottom.
class HomeLiveCard extends StatelessWidget {
  final LiveRoomInfo r;
  final bool showAge;
  const HomeLiveCard(this.r, {super.key, this.showAge = false});
  @override
  Widget build(BuildContext context) {
    final c = creatorById(r.hostId);
    final verified = c?.verified ?? false;
    return Pressable(
      onTap: () => openLive(context, r),
      scale: .97,
      label: 'Watch ${r.hostName} live',
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          boxShadow: [BoxShadow(color: hostGradient(r.hostId).colors.first.withValues(alpha: .16), blurRadius: 10, offset: const Offset(0, 4))],
        ),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: [
            r.img != null
                ? fadeInAsset(r.img!)
                : DecoratedBox(
                    decoration: BoxDecoration(gradient: hostGradient(r.hostId)),
                    child: Center(
                      child: Text(_initial(r.hostName), style: ds(56, c: Colors.white.withValues(alpha: .35))),
                    ),
                  ),
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: 90,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Color(0x00000000), Color(0x99000000)]),
                ),
              ),
            ),
            Positioned(
              left: 8,
              top: 8,
              right: 8,
              child: Row(
                children: [
                  const LiveBadge(scale: .82),
                  if (r.isPrivate) ...[const SizedBox(width: 4), const _DarkChip(icon: Icons.lock_rounded)],
                  const Spacer(),
                  _DarkChip(icon: showAge ? Icons.schedule_rounded : Icons.visibility_outlined, text: showAge ? startedAgo(r.startedAt) : fmtK(r.viewers)),
                ],
              ),
            ),
            Positioned(
              left: 9,
              right: 9,
              bottom: 8,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Avatar(name: r.hostName, img: c?.img ?? r.img, size: 20, border: Colors.white, borderW: 1),
                      const SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          r.hostName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(12.5, w: FontWeight.w800, c: Colors.white),
                        ),
                      ),
                      if (verified) ...[const SizedBox(width: 3), const Icon(Icons.verified_outlined, size: 12, color: Colors.white)],
                    ],
                  ),
                  if (r.title.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      r.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(10.5, w: FontWeight.w500, c: Colors.white.withValues(alpha: .85)),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Small dark see-through chip for card corners (viewers, lock).
class _DarkChip extends StatelessWidget {
  final IconData icon;
  final String? text;
  const _DarkChip({required this.icon, this.text});
  @override
  Widget build(BuildContext context) => Container(
    height: 19,
    padding: EdgeInsets.symmetric(horizontal: text == null ? 4 : 6),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .40), borderRadius: BorderRadius.circular(99)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 11, color: Colors.white),
        if (text != null) ...[
          const SizedBox(width: 3),
          Text(
            text!,
            style: ts(10, w: FontWeight.w700, c: Colors.white),
          ),
        ],
      ],
    ),
  );
}
