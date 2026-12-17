import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../theme.dart';
import 'common.dart';
import 'gift_icons.dart';

/// A see-through row of gifts that floats over video.
/// Each gift sits straight on the picture with its price underneath; tapping one sends it.
/// The last item opens the full gift sheet (quantities, tabs, top up).
class GiftCarouselBar extends StatefulWidget {
  /// Called when a gift is tapped. Return false when it could not be sent (not enough coins).
  final bool Function(Gift g) onSend;

  /// Opens the full gift picker. Hidden when null.
  final VoidCallback? onMore;
  const GiftCarouselBar({super.key, required this.onSend, this.onMore});

  @override
  State<GiftCarouselBar> createState() => _GiftCarouselBarState();
}

class _GiftCarouselBarState extends State<GiftCarouselBar> {
  String? popped;

  static const _shadow = [Shadow(color: Color(0x99000000), blurRadius: 6)];

  void _tap(Gift g) {
    if (!widget.onSend(g)) return;
    setState(() => popped = g.id);
    Future.delayed(const Duration(milliseconds: 260), () {
      if (mounted && popped == g.id) setState(() => popped = null);
    });
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 74,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      children: [for (final g in gifts) _item(g), if (widget.onMore != null) _more()],
    ),
  );

  Widget _item(Gift g) => Semantics(
    button: true,
    label: 'Send ${g.name}, ${g.price} coins',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _tap(g),
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedScale(
              scale: popped == g.id ? 1.25 : 1,
              duration: const Duration(milliseconds: 160),
              curve: Curves.easeOutBack,
              child: GiftIcon(g.id, size: 44),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinDot(size: 11, onMedia: true),
                const SizedBox(width: 3),
                Text(
                  fmtIn(g.price),
                  style: ts(11.5, w: FontWeight.w800, c: Colors.white).copyWith(shadows: _shadow),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );

  Widget _more() => Semantics(
    button: true,
    label: 'All gifts',
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onMore,
      child: SizedBox(
        width: 60,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: Colors.black.withValues(alpha: .25),
                border: Border.all(color: Colors.white.withValues(alpha: .45), width: 1.2),
              ),
              child: const Icon(Icons.grid_view_rounded, color: Colors.white, size: 20),
            ),
            const SizedBox(height: 4),
            Text(
              'All',
              style: ts(11.5, w: FontWeight.w800, c: Colors.white).copyWith(shadows: _shadow),
            ),
          ],
        ),
      ),
    ),
  );
}
