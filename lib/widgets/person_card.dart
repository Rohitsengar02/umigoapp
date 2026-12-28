import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../live/live_session.dart';
import '../screens/buy_coins_screen.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'gift_icons.dart';
import 'live_widgets.dart' show levelColor;
import 'motion.dart';
import 'ui.dart';

/// Someone watching a live, as the People tab shows them.
class LivePerson {
  final String id, name;
  final String? img;
  int lv;

  /// Coins they sent to the host in this live.
  int coins = 0;
  LivePerson(this.id, this.name, {this.lv = 1, this.img});
}

/// Card for one viewer: Reply, or gift them coins. Returns true for Reply.
Future<bool?> showPersonCard(BuildContext context, LiveSession s, LivePerson p) =>
    showDialog<bool>(context: context, barrierColor: Colors.black.withValues(alpha: .35), builder: (_) => _PersonCard(s, p));

class _PersonCard extends StatefulWidget {
  final LiveSession s;
  final LivePerson p;
  const _PersonCard(this.s, this.p);
  @override
  State<_PersonCard> createState() => _PersonCardState();
}

class _PersonCardState extends State<_PersonCard> {
  bool gifting = false;
  int amount = 50;

  void _send() {
    final p = widget.p;
    if (!widget.s.sendCoins(p.id, p.name, amount)) {
      toast(context, 'Not enough coins');
      Navigator.push(context, umiRoute((_) => const BuyCoinsScreen()));
      return;
    }
    toast(context, 'You gifted $amount coins to ${p.name}');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.p;
    final color = levelColor(p.lv);
    return Dialog(
      alignment: const Alignment(0, .55),
      insetPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 24),
      backgroundColor: UC.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 6, 14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 66,
                      height: 66,
                      child: Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Avatar(img: p.img, name: p.name, size: 60, border: color, borderW: 3),
                          Positioned(right: 0, bottom: 0, child: LevelHex(p.lv)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: ts(17, w: FontWeight.w800, c: color),
                          ),
                          if (p.coins > 0)
                            Text(
                              'Sent ${fmtIn(p.coins)} coins in this live',
                              style: ts(12, w: FontWeight.w600, c: UC.muted),
                            ),
                        ],
                      ),
                    ),
                    Align(
                      alignment: Alignment.topRight,
                      child: IconButton(
                        tooltip: 'Close',
                        onPressed: () => Navigator.pop(context),
                        icon: Icon(Icons.close_rounded, color: UC.muted),
                      ),
                    ),
                  ],
                ),
              ),
              Divider(height: 1, color: UC.line),
              if (gifting) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 0),
                  child: Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [for (final a in LiveSession.viewerGiftCoins) ChoiceChipX(fmtIn(a), on: a == amount, onTap: () => setState(() => amount = a))],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const CoinDot(size: 13),
                    const SizedBox(width: 4),
                    Text(
                      'You have ${fmtIn(AppState.I.coins)} coins',
                      style: ts(12, w: FontWeight.w600, c: UC.muted),
                    ),
                  ],
                ),
              ],
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    _btn('Reply', UC.surface, UC.ink, () => Navigator.pop(context, true)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: gifting
                          ? _btn('Send ${fmtIn(amount)} coins', UC.primary, Colors.white, _send)
                          : _btn('Gift coins', UC.gold, const Color(0xFF4A2600), () => setState(() => gifting = true), gift: true),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _btn(String label, Color bg, Color fg, VoidCallback onTap, {bool gift = false}) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (gift) ...[const GiftIcon('giftbox', size: 20), const SizedBox(width: 8)],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: ts(14.5, w: FontWeight.w800, c: fg),
            ),
          ),
        ],
      ),
    ),
  );
}

/// Level number in a small hexagon.
class LevelHex extends StatelessWidget {
  final int lv;
  const LevelHex(this.lv, {super.key});
  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Level $lv',
    excludeSemantics: true,
    child: Container(
      width: 28,
      height: 28,
      alignment: Alignment.center,
      decoration: ShapeDecoration(
        color: levelColor(lv),
        shape: StarBorder.polygon(sides: 6, pointRounding: .25, side: BorderSide(color: UC.card, width: 1.5)),
      ),
      child: Text(
        '$lv',
        style: ts(11, w: FontWeight.w800, c: UC.card),
      ),
    ),
  );
}

/// Gold, silver or bronze flag for the top three fans.
class RankFlag extends StatelessWidget {
  final int rank;
  const RankFlag(this.rank, {super.key});
  @override
  Widget build(BuildContext context) {
    final color = switch (rank) {
      1 => const Color(0xFFFFB02E),
      2 => const Color(0xFFCFCFCF),
      _ => const Color(0xFFE09A6A),
    };
    return ClipPath(
      clipper: const _FlagClip(),
      child: Container(
        width: 24,
        height: 26,
        color: color,
        padding: const EdgeInsets.only(bottom: 4),
        alignment: Alignment.center,
        child: Text(
          '$rank',
          style: ts(12.5, w: FontWeight.w800, c: const Color(0xFF1E1E1E)),
        ),
      ),
    );
  }
}

class _FlagClip extends CustomClipper<Path> {
  const _FlagClip();
  @override
  Path getClip(Size s) => Path()
    ..lineTo(s.width, 0)
    ..lineTo(s.width, s.height * .8)
    ..lineTo(s.width / 2, s.height)
    ..lineTo(0, s.height * .8)
    ..close();
  @override
  bool shouldReclip(_FlagClip o) => false;
}
