import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show Host, fmtK;
import '../data/social_data.dart' show creatorById;
import '../live/token_api.dart';
import '../theme.dart';
import '../widgets/skeleton.dart';
import 'live_viewer_screen.dart';

/// Viewer lives in a vertical pager, like Reels: swipe up for the next live,
/// down for the previous one. Only the live on screen is joined; the others
/// show their thumbnail until you land on them.
class LiveSwipeScreen extends StatefulWidget {
  final List<LiveRoomInfo> rooms;
  final int start;
  const LiveSwipeScreen({super.key, required this.rooms, this.start = 0});
  @override
  State<LiveSwipeScreen> createState() => _LiveSwipeScreenState();
}

class _LiveSwipeScreenState extends State<LiveSwipeScreen> {
  late final PageController pc = PageController(initialPage: widget.start);
  late int current = widget.start;
  bool locked = false; // the chat panel is open: no swiping

  @override
  void dispose() {
    pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: UC.night,
    body: PageView.builder(
      controller: pc,
      scrollDirection: Axis.vertical,
      // let a mouse drag swipe too (web), not just touch
      scrollBehavior: ScrollConfiguration.of(context).copyWith(dragDevices: PointerDeviceKind.values.toSet()),
      physics: locked ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
      itemCount: widget.rooms.length,
      onPageChanged: (i) {
        HapticFeedback.selectionClick();
        setState(() {
          current = i;
          locked = false;
        });
      },
      itemBuilder: (_, i) {
        final r = widget.rooms[i];
        if (i != current) return _Preview(r);
        return liveViewerFor(r, key: ValueKey(r.name), onLock: (v) => setState(() => locked = v));
      },
    ),
  );
}

/// The viewer screen for a room: the creator's demo live or a real LiveKit room.
LiveViewerScreen liveViewerFor(LiveRoomInfo r, {Key? key, ValueChanged<bool>? onLock}) {
  final c = r.demoId == null ? null : creatorById(r.demoId!);
  if (c != null) {
    return LiveViewerScreen.demo(Host(c.id, r.hostName, c.img, r.title, c.region, fmtK(r.viewers), c.cat), key: key, onLock: onLock);
  }
  return LiveViewerScreen.real(room: r.name, hostName: r.hostName, title: r.title, access: r.access, fee: r.fee, key: key, onLock: onLock);
}

class _Preview extends StatelessWidget {
  final LiveRoomInfo r;
  const _Preview(this.r);
  @override
  Widget build(BuildContext context) {
    final img = r.img ?? (r.demoId == null ? null : creatorById(r.demoId!)?.img);
    return Stack(
      fit: StackFit.expand,
      children: [
        if (img != null) fadeInAsset(img) else const ColoredBox(color: UC.night),
        Align(
          alignment: const Alignment(0, .6),
          child: Text(
            r.hostName,
            style: ts(16, w: FontWeight.w800, c: Colors.white),
          ),
        ),
      ],
    );
  }
}
