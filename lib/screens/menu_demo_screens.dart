import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show gifts, fmtIn, fmtK;
import '../data/posts_data.dart';
import '../data/social_data.dart';
import '../live/rooms_feed.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/gift_icons.dart';
import '../widgets/live_cards.dart';
import '../widgets/motion.dart';
import '../widgets/post_feed.dart';
import '../widgets/ui.dart';
import 'menu_screens.dart' show removeLive;
import 'reels_screen.dart' show openReels;

/// My collection: saved posts and reels, favourite lives, and gifts you have sent.
/// Shows demo items until you save something yourself. Tapping opens the post, reel or live.
class CollectionScreen extends StatefulWidget {
  const CollectionScreen({super.key});
  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  String tab = 'Posts';
  final feed = RoomsFeed.I;

  @override
  void initState() {
    super.initState();
    feed.attach();
  }

  @override
  void dispose() {
    feed.detach();
    super.dispose();
  }

  /// My saved items, or the demo ones (minus those I removed) until I save something.
  List<T> _saved<T>(List<T> all, Set<String> saved, String page, String Function(T) id) {
    final st = AppState.I;
    final mine = all.where((x) => saved.contains(id(x))).toList();
    if (mine.isNotEmpty || st.isRemoved(page, 'real')) return mine;
    return all.take(6).where((x) => !st.isRemoved(page, id(x))).toList();
  }

  void _remove(String page, String id, String what, {Set<String>? saved}) {
    final st = AppState.I;
    final mine = saved?.contains(id) ?? false;
    final hadReal = st.isRemoved(page, 'real');
    if (mine) {
      st.toggleIn(saved!, id);
      st.removeCard(page, 'real');
    } else {
      st.removeCard(page, id);
    }
    undoToast(context, '$what removed from My collection', () {
      if (!mine) return st.undoRemove(page, id);
      if (!saved!.contains(id)) st.toggleIn(saved, id);
      if (!hadReal) st.undoRemove(page, 'real');
    });
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(listenable: Listenable.merge([AppState.I, feed]), builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final st = AppState.I;
    final posts = _saved(demoPosts, st.savedPosts, 'posts', (p) => p.id);
    final clips = _saved(reels, st.savedReels, 'reels', (r) => r.id);
    final lives = feed.favouriteLives;
    final sent = [
      for (final (i, g) in _sent.indexed)
        if (!st.isRemoved('gifts', '$i')) (i, g),
    ];
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          const LargeTitle('My collection'),
          SizedBox(
            height: 58,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 6),
              children: [
                for (final t in const ['Posts', 'Reels', 'Lives', 'Gifts sent'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChipX(t, on: t == tab, onTap: () => setState(() => tab = t)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: switch (tab) {
              'Posts' => _grid('Posts you save will show here.', [
                for (final (i, p) in posts.indexed)
                  _Saved(
                    p.img,
                    p.creatorId,
                    '♥ ${fmtK(p.likes)}',
                    p.focusY,
                    () => openPosts(context, posts, i),
                    () => _remove('posts', p.id, 'Post', saved: st.savedPosts),
                  ),
              ], pad),
              'Reels' => _grid('Reels you save will show here.', [
                for (final (i, r) in clips.indexed)
                  _Saved(
                    r.img,
                    r.creatorId,
                    '▶ ${fmtK(r.likes)}',
                    r.focusY,
                    () => openReels(context, clips, i),
                    () => _remove('reels', r.id, 'Reel', saved: st.savedReels),
                  ),
              ], pad),
              'Lives' =>
                lives.isEmpty
                    ? _none('Lives of people you favourite will show here.')
                    : CustomScrollView(
                        slivers: [
                          SliverPadding(
                            padding: EdgeInsets.fromLTRB(10, 6, 10, pad.bottom + 16),
                            sliver: liveGridSliver(lives, gap: 8, radius: 14, onRemove: (r) => removeLive(context, 'favourite', r)),
                          ),
                        ],
                      ),
              _ =>
                sent.isEmpty
                    ? _none('Gifts you send will show here.')
                    : ListView.separated(
                        padding: EdgeInsets.fromLTRB(14, 6, 14, pad.bottom + 16),
                        itemCount: sent.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 8),
                        itemBuilder: (_, i) => _giftRow(sent[i].$2, () => _remove('gifts', '${sent[i].$1}', 'Gift')),
                      ),
            },
          ),
        ],
      ),
    );
  }

  Widget _none(String text) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: ts(15, w: FontWeight.w500, c: UC.muted, h: 1.5),
      ),
    ),
  );

  /// (gift id, creator id, quantity, when)
  static const _sent = [
    ('rocket', 'priya', 1, 'Yesterday'),
    ('rose', 'zara', 10, 'Yesterday'),
    ('crown', 'kabir', 1, '2 days ago'),
    ('heart', 'meera', 5, '3 days ago'),
    ('star', 'dev', 3, 'Last week'),
    ('coffee', 'sana', 2, 'Last week'),
  ];

  Widget _grid(String empty, List<_Saved> items, EdgeInsets pad) => items.isEmpty
      ? _none(empty)
      : GridView.builder(
          padding: EdgeInsets.fromLTRB(10, 6, 10, pad.bottom + 16),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, mainAxisSpacing: 4, crossAxisSpacing: 4, childAspectRatio: .75),
          itemCount: items.length,
          itemBuilder: (_, i) {
            final it = items[i];
            final c = creatorById(it.who);
            return Pressable(
              label: c?.name ?? 'Saved',
              scale: .97,
              onTap: it.open,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.asset(it.img, fit: BoxFit.cover, alignment: Alignment(0, it.focusY)),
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
                        '${c?.name.split(' ').first ?? ''}  ${it.meta}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(11, w: FontWeight.w700, c: Colors.white),
                      ),
                    ),
                    Positioned(right: 0, top: 0, child: RemoveX(it.remove)),
                  ],
                ),
              ),
            );
          },
        );

  Widget _giftRow((String, String, int, String) g, VoidCallback remove) {
    final gift = gifts.firstWhere((x) => x.id == g.$1, orElse: () => gifts.first);
    final c = creatorById(g.$2);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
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
          RemoveX(remove, plain: true),
        ],
      ),
    );
  }
}

/// One saved photo in the grid.
class _Saved {
  final String img, who, meta;
  final double focusY;
  final VoidCallback open, remove;
  const _Saved(this.img, this.who, this.meta, this.focusY, this.open, this.remove);
}

/// Opens saved posts as a feed, starting with the one that was tapped.
void openPosts(BuildContext context, List<Post> list, int start) =>
    Navigator.push(context, umiRoute((_) => SavedPostsScreen([...list.skip(start), ...list.take(start)])));

class SavedPostsScreen extends StatelessWidget {
  final List<Post> posts;
  const SavedPostsScreen(this.posts, {super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: UC.bg,
    body: Column(
      children: [
        SizedBox(height: MediaQuery.paddingOf(context).top),
        const TopBar('Saved posts'),
        Expanded(
          child: ListView.builder(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 16),
            itemCount: posts.length,
            itemBuilder: (_, i) => PostCard(posts[i], key: ValueKey(posts[i].id)),
          ),
        ),
      ],
    ),
  );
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
  Widget build(BuildContext context) => ListenableBuilder(listenable: AppState.I, builder: (context, _) => _page(context));

  Widget _page(BuildContext context) {
    final st = AppState.I;
    final items = _items.where((n) => !st.isRemoved('news', n.$2)).toList();
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          const LargeTitle('Announcements', eyebrow: 'News from the Umigo team'),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'No announcements right now.',
                      style: ts(15, w: FontWeight.w500, c: UC.muted),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(14, 6, 14, pad.bottom + 16),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, i) {
                      final (icon, title, text, ago, tag) = items[i];
                      return Container(
                        padding: const EdgeInsets.fromLTRB(14, 10, 6, 14),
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
                                      RemoveX(() {
                                        st.removeCard('news', title);
                                        undoToast(context, 'Announcement removed', () => st.undoRemove('news', title));
                                      }, plain: true),
                                    ],
                                  ),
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
