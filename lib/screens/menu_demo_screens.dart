import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show gifts, fmtIn, fmtK;
import '../data/posts_data.dart';
import '../data/social_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/gift_icons.dart';
import '../widgets/ui.dart';
import 'creator_profile_screen.dart' show openCreator;

/// My collection: saved posts and reels, and gifts you have sent.
/// Shows demo items until you save something yourself.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  String tab = 'Posts';

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final st = AppState.I;
    final savedPosts = demoPosts.where((p) => st.savedPosts.contains(p.id)).toList();
    final posts = savedPosts.isNotEmpty ? savedPosts : demoPosts.take(6).toList();
    final savedReels = reels.where((r) => st.savedReels.contains(r.id)).toList();
    final clips = savedReels.isNotEmpty ? savedReels : reels.take(6).toList();
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          LargeTitle('My collection', eyebrow: '${posts.length} posts · ${clips.length} reels · ${_sent.length} gifts'),
          SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
              children: [
                for (final t in const ['Posts', 'Reels', 'Gifts sent'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChipX(t, on: t == tab, onTap: () => setState(() => tab = t)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (tab) {
              'Posts' => _grid([for (final p in posts) (p.img, p.creatorId, '♥ ${fmtK(p.likes)}', p.focusY)], pad),
              'Reels' => _grid([for (final r in clips) (r.img, r.creatorId, '▶ ${fmtK(r.likes)}', r.focusY)], pad),
              _ => ListView.separated(
                padding: EdgeInsets.fromLTRB(14, 6, 14, pad.bottom + 16),
                itemCount: _sent.length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (_, i) => _giftRow(_sent[i]),
              ),
            },
          ),
        ],
      ),
    );
  }

  /// (gift id, creator id, quantity, when)
  static const _sent = [
    ('rocket', 'priya', 1, 'Yesterday'),
    ('rose', 'zara', 10, 'Yesterday'),
    ('crown', 'kabir', 1, '2 days ago'),
    ('heart', 'meera', 5, '3 days ago'),
    ('star', 'dev', 3, 'Last week'),
    ('coffee', 'sana', 2, 'Last week'),
  ];

  Widget _grid(List<(String, String, String, double)> items, EdgeInsets pad) => GridView.builder(
    padding: EdgeInsets.fromLTRB(10, 6, 10, pad.bottom + 16),
    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4, childAspectRatio: .75),
    itemCount: items.length,
    itemBuilder: (_, i) {
      final (img, who, meta, fy) = items[i];
      final c = creatorById(who);
      return Pressable(
        label: c?.name ?? 'Saved',
        scale: .97,
        onTap: () => openCreator(context, who),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(img, fit: BoxFit.cover, alignment: Alignment(0, fy)),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0x88000000)],
                    stops: [.6, 1],
                  ),
                ),
              ),
              Positioned(
                left: 7,
                bottom: 6,
                right: 7,
                child: Text(
                  '${c?.name.split(' ').first ?? ''}  $meta',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(11, w: FontWeight.w700, c: Colors.white),
                ),
              ),
              const Positioned(right: 6, top: 6, child: Icon(Icons.bookmark_rounded, color: Colors.white, size: 16)),
            ],
          ),
        ),
      );
    },
  );

  Widget _giftRow((String, String, int, String) g) {
    final gift = gifts.firstWhere((x) => x.id == g.$1, orElse: () => gifts.first);
    final c = creatorById(g.$2);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
      decoration: softBox(18),
      child: Row(
        children: [
          GiftIcon(gift.id, size: 38),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${gift.name}${g.$3 > 1 ? ' ×${g.$3}' : ''} to ${c?.name.split(' ').first ?? 'a host'}', style: ts(14.5, w: FontWeight.w800)),
                Text(
                  g.$4,
                  style: ts(12, w: FontWeight.w500, c: UC.muted),
                ),
              ],
            ),
          ),
          const CoinDot(size: 14),
          const SizedBox(width: 4),
          Text(
            fmtIn(gift.price * g.$3),
            style: ts(13.5, w: FontWeight.w800, c: UC.coinText),
          ),
        ],
      ),
    );
  }
}

/// News from the Umigo team (demo posts until the backend sends them).
class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  /// (icon, title, text, when, tag)
  static const _items = [
    (Icons.celebration_rounded, 'Christmas gifts are here', 'Send the new Santa Hat and Snow Globe gifts in any live until 1 January.', 'Today', 'New'),
    (
      Icons.shuffle_rounded,
      'Connect calls are now 3 minutes',
      'Meet someone new for 3 minutes, then add more time with coins if you are enjoying it.',
      '2 days ago',
      'Update',
    ),
    (
      Icons.shield_rounded,
      'Umi Guard keeps lives safe',
      'Umi Guard now checks chat and video in every live and mutes rule breakers automatically.',
      '5 days ago',
      'Safety',
    ),
    (
      Icons.emoji_events_rounded,
      'Weekly leaderboard rewards',
      'The top 3 gifters and hosts each week win a profile badge and bonus coins.',
      '1 week ago',
      'Event',
    ),
    (
      Icons.workspace_premium_rounded,
      'Subscriptions for creators',
      'Creators can now set a monthly price for subscriber-only lives and posts.',
      '2 weeks ago',
      'Creators',
    ),
    (Icons.diamond_outlined, 'Faster diamond withdrawals', 'Withdrawals to UPI now arrive within 24 hours on weekdays.', '3 weeks ago', 'Wallet'),
  ];

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          const LargeTitle('Announcements', eyebrow: 'News from the Umigo team'),
          Expanded(
            child: ListView.separated(
              padding: EdgeInsets.fromLTRB(14, 6, 14, pad.bottom + 16),
              itemCount: _items.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (_, i) {
                final (icon, title, text, ago, tag) = _items[i];
                return Container(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
                  decoration: softBox(20),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: UC.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(13)),
                        child: Icon(icon, color: UC.primary, size: 22),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
                                  child: Text(
                                    tag,
                                    style: ts(10.5, w: FontWeight.w800, c: UC.ink),
                                  ),
                                ),
                                const Spacer(),
                                Text(
                                  ago,
                                  style: ts(11.5, w: FontWeight.w500, c: UC.muted),
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(title, style: ts(15, w: FontWeight.w800)),
                            const SizedBox(height: 3),
                            Text(
                              text,
                              style: ts(13, w: FontWeight.w500, c: UC.muted, h: 1.4),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
