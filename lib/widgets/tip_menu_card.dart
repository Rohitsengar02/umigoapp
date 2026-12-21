import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../live/live_session.dart';
import '../theme.dart';
import 'common.dart';
import 'gift_icons.dart';

/// A picture for a tip line, picked from its words (hosts write their own labels).
String tipEmoji(String label) {
  final l = label.toLowerCase();
  const map = {
    'danc': '💃',
    'sing': '🎤',
    'song': '🎤',
    'kiss': '💋',
    'heart': '🫶',
    'wink': '😉',
    'name': '📣',
    'shout': '📣',
    'dedicat': '💌',
    'dare': '🎲',
    'game': '🎮',
    'squad': '🎮',
    'weapon': '🎯',
    'scope': '🎯',
    'smile': '😊',
    'laugh': '😂',
    'hi': '👋',
  };
  for (final e in map.entries) {
    if (l.contains(e.key)) return e.value;
  }
  return '💝';
}

/// Tip menu as a floating glass card on the right of the video, like Rohit's
/// reference: heart-hand header, one glass row per action with price and a Tip button.
class TipMenuCard extends StatelessWidget {
  final LiveSession s;
  final VoidCallback onClose;

  /// Called after a tip goes through, so the menu can slide away.
  final VoidCallback? onTipped;
  const TipMenuCard({super.key, required this.s, required this.onClose, this.onTipped});

  @override
  Widget build(BuildContext context) {
    final tips = s.setup.tips.isNotEmpty ? s.setup.tips : defaultTips;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        boxShadow: [BoxShadow(color: UC.primary.withValues(alpha: .35), blurRadius: 22, spreadRadius: -4)],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(28),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: const Color(0xFF1B0C1F).withValues(alpha: .55),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: UC.primary.withValues(alpha: .7), width: 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 34,
                    height: 4,
                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .7), borderRadius: BorderRadius.circular(9)),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const GiftIcon('tiphand', size: 34),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Tip Menu',
                            style: ts(17, w: FontWeight.w800, c: Colors.white),
                          ),
                          Text(
                            'Tip to request an action from ${s.hostName}',
                            maxLines: 2,
                            style: ts(10.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .8)),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close tip menu',
                      visualDensity: VisualDensity.compact,
                      onPressed: onClose,
                      icon: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: EdgeInsets.zero,
                    itemCount: tips.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) => _TipRow(t: tips[i], s: s, onTipped: onTipped),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipRow extends StatelessWidget {
  final TipItem t;
  final LiveSession s;
  final VoidCallback? onTipped;
  const _TipRow({required this.t, required this.s, this.onTipped});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(99),
      border: Border.all(color: Colors.white.withValues(alpha: .16)),
    ),
    child: Row(
      children: [
        Container(
          width: 44,
          height: 44,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: UC.primary.withValues(alpha: .22), shape: BoxShape.circle),
          child: Text(tipEmoji(t.label), style: const TextStyle(fontSize: 22)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                t.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(13.5, w: FontWeight.w800, c: Colors.white),
              ),
              const SizedBox(height: 3),
              Container(
                padding: const EdgeInsets.fromLTRB(3, 2, 7, 2),
                decoration: BoxDecoration(color: Colors.black.withValues(alpha: .3), borderRadius: BorderRadius.circular(99)),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CoinDot(size: 13, onMedia: true),
                    const SizedBox(width: 4),
                    Text(
                      '${t.coins} coins',
                      style: ts(10, w: FontWeight.w800, c: UC.gold),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Semantics(
          button: true,
          label: 'Tip ${t.coins} coins for ${t.label}',
          child: GestureDetector(
            onTap: () {
              final ok = s.sendTip(t);
              toast(context, ok ? 'Tipped ${t.coins} for ${t.label}' : 'Not enough coins');
              if (ok) onTipped?.call();
            },
            child: Container(
              height: 34,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(99)),
              child: Text(
                'Tip',
                style: ts(13, w: FontWeight.w800, c: Colors.white),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
