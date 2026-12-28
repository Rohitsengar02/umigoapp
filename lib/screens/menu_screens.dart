import 'package:material_ui/material_ui.dart';

import '../live/rooms_feed.dart';
import '../live/token_api.dart';
import '../data/watch_thumbs.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/live_cards.dart';
import '../widgets/motion.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';
import '../data/social_data.dart' show creatorById, creators;
import 'categories_screen.dart';
import 'creator_profile_screen.dart' show openCreator;
import 'leaderboard_screen.dart';
import 'safety_screen.dart';
import 'menu_demo_screens.dart';
import 'wallet_screen.dart';

/// Side menu from the sketch.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    void go(Widget page) {
      Navigator.pop(context);
      Navigator.push(context, umiRoute((_) => page));
    }

    final top = <(IconData, String, VoidCallback)>[
      (Icons.collections_bookmark_rounded, 'My collection', () => go(const CollectionScreen())),
      (Icons.favorite_rounded, 'My favourite', () => go(const LiveListScreen(kind: LiveListKind.favourite))),
      (Icons.local_fire_department_rounded, 'Trending', () => go(const LiveListScreen(kind: LiveListKind.trending))),
      (Icons.grid_view_rounded, 'Categories', () => go(const CategoriesScreen())),
      (Icons.history_rounded, 'Watch history', () => go(const WatchHistoryScreen())),
      (Icons.auto_awesome_rounded, 'Recommended', () => go(const RecommendedScreen())),
      (Icons.lock_rounded, 'Best for private', () => go(const LiveListScreen(kind: LiveListKind.private))),
      (Icons.emoji_events_rounded, 'Leaderboard', () => go(const WithBack(LeaderboardScreen()))),
      (Icons.insights_rounded, 'Statistics', () => go(const WithBack(WalletScreen()))),
    ];
    // Refer & earn, Subscription and Rate come back when they really work (store rule: no
    // placeholder or "coming soon" features in a review build).
    final bottom = <(IconData, String, VoidCallback)>[
      (Icons.campaign_rounded, 'Announcements', () => go(const AnnouncementsScreen())),
      (Icons.shield_rounded, 'Privacy & safety', () => go(const SafetyScreen())),
    ];

    return Drawer(
      backgroundColor: UC.bg,
      width: 312,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.horizontal(right: Radius.circular(34))),
      clipBehavior: Clip.antiAlias,
      child: ColoredBox(
        color: UC.bg,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              margin: EdgeInsets.fromLTRB(14, MediaQuery.paddingOf(context).top + 14, 14, 6),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [UC.primary, Color(0xFFE5677F), UC.accent]),
                borderRadius: BorderRadius.circular(28),
                boxShadow: [BoxShadow(color: UC.primary.withValues(alpha: .3), blurRadius: 24, offset: const Offset(0, 10))],
              ),
              child: Row(
                children: [
                  Avatar(img: 'assets/img/me.jpg', name: st.name, size: 56, border: Colors.white, borderW: 2.5),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          st.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ds(20, c: Colors.white),
                        ),
                        Text(
                          'ID ${st.displayId} · Lv ${st.level}',
                          style: ts(12, w: FontWeight.w700, c: Colors.white.withValues(alpha: .9)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            ...staggerAll([for (final t in top) _tile(t)], stepMs: 35, baseMs: 120),
            Padding(
              padding: EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Divider(color: UC.line, height: 1),
            ),
            ...staggerAll([for (final t in bottom) _tile(t)], stepMs: 35, baseMs: 380),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _tile((IconData, String, VoidCallback) t) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 6),
    child: GroupedRow(icon: t.$1, title: t.$2, onTap: t.$3),
  );
}

enum LiveListKind { trending, recommended, private, favourite, following }

/// A full screen list of real lives with a header (Trending, Recommended, ...).
class LiveListScreen extends StatefulWidget {
  final LiveListKind kind;
  final bool asTab;
  const LiveListScreen({super.key, required this.kind, this.asTab = false});
  @override
  State<LiveListScreen> createState() => _LiveListScreenState();
}

class _LiveListScreenState extends State<LiveListScreen> {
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

  (String, String) get _head => switch (widget.kind) {
    LiveListKind.trending => ('Trending', 'Most watched right now'),
    LiveListKind.recommended => ('Recommended', 'Picked from your interests'),
    LiveListKind.private => ('Best for private', 'Small, cosy lives'),
    LiveListKind.favourite => ('My favourite', 'Hosts you follow'),
    LiveListKind.following => ('Following', 'Hosts you follow'),
  };

  /// Real lives plus the demo lives, so every list has something to show until the backend
  /// lists real creators.
  List<LiveRoomInfo> _list(List<LiveRoomInfo> all) {
    final st = AppState.I;
    switch (widget.kind) {
      case LiveListKind.trending:
        return [...all]..sort((a, b) => b.viewers.compareTo(a.viewers));
      case LiveListKind.recommended:
        final hits = all.where((r) => st.interests.any((i) => '${r.tag} ${r.title}'.toLowerCase().contains(i.toLowerCase()))).toList();
        return hits.isEmpty ? all : hits;
      case LiveListKind.private:
        // paid and subscriber lives, then the smallest public rooms
        final closed = all.where((r) => r.access != 'public').toList();
        final small = [...all.where((r) => r.access == 'public')]..sort((a, b) => a.viewers.compareTo(b.viewers));
        return [...closed, ...small.take(4)];
      case LiveListKind.favourite:
        return feed.favouriteLives;
      case LiveListKind.following:
        return all.where((r) => st.isFollowing(r.hostId)).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final (title, sub) = _head;
    final followKind = widget.kind == LiveListKind.following || widget.kind == LiveListKind.favourite;
    return Scaffold(
      body: AuroraBg(
        child: ListenableBuilder(
          listenable: Listenable.merge([feed, AppState.I]),
          builder: (context, _) {
            final page = widget.kind.name;
            final list = _list(feed.withDemo).where((r) => !AppState.I.isRemoved(page, r.hostId)).toList();
            final offline = followKind
                ? AppState.I.following.entries.where((e) => !feed.others.any((r) => r.hostId == e.key)).toList()
                : <MapEntry<String, String>>[];
            return RefreshIndicator(
              color: UC.primary,
              onRefresh: feed.refresh,
              child: CustomScrollView(
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                slivers: [
                  SliverToBoxAdapter(
                    child: LargeTitle(title, eyebrow: sub, back: !widget.asTab),
                  ),
                  if (list.isEmpty && !feed.loadedOnce && feed.serverConfigured)
                    SliverPadding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 12), sliver: liveGridSkeletonSliver())
                  else if (list.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                        child: NoLives(
                          serverConfigured: feed.serverConfigured,
                          error: feed.error,
                          emptyText: followKind ? 'No favourites are live right now.' : 'Nobody is live right now.',
                        ),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                      sliver: liveGridSliver(list, onRemove: widget.asTab ? null : (r) => removeLive(context, page, r)),
                    ),
                  if (followKind && offline.isNotEmpty) ...[
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(18, 8, 12, 6),
                        child: Text('Offline now', style: ts(15, w: FontWeight.w800)),
                      ),
                    ),
                    SliverList.builder(
                      itemCount: offline.length,
                      itemBuilder: (_, i) => ListTile(
                        leading: Avatar(name: offline[i].value, size: 42),
                        title: Text(offline[i].value, style: ts(14.5, w: FontWeight.w800)),
                        subtitle: Text(
                          'You will see them here when they go live',
                          style: ts(12, w: FontWeight.w600, c: UC.muted),
                        ),
                        trailing: TextButton(
                          onPressed: () => AppState.I.toggleFollow(offline[i].key, offline[i].value),
                          child: Text(
                            'Unfollow',
                            style: ts(13, w: FontWeight.w800, c: UC.deep),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (followKind && AppState.I.following.isEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 4, 24, 20),
                        child: Text(
                          'Tap + Follow while watching a live, and those hosts will show here.',
                          textAlign: TextAlign.center,
                          style: ts(13, w: FontWeight.w600, c: UC.muted, h: 1.4),
                        ),
                      ),
                    ),
                  SliverToBoxAdapter(child: SizedBox(height: widget.asTab ? navSpace(context) : pad.bottom + 20)),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

/// Takes a live's host off a sidebar page. On My favourite it also removes the heart;
/// hosts you follow stay followed.
void removeLive(BuildContext context, String page, LiveRoomInfo r) {
  final st = AppState.I;
  final fav = page == 'favourite';
  final wasFav = fav && st.favHosts.contains(r.hostId);
  final mine = wasFav || (fav && st.isFollowing(r.hostId));
  final hadReal = st.isRemoved(page, 'real');
  if (wasFav) st.toggleIn(st.favHosts, r.hostId);
  if (mine) st.removeCard(page, 'real');
  st.removeCard(page, r.hostId);
  undoToast(context, fav ? '${r.hostName} removed from favourites' : '${r.hostName} removed from this page', () {
    st.undoRemove(page, r.hostId);
    if (mine && !hadReal) st.undoRemove(page, 'real');
    if (wasFav && !st.favHosts.contains(r.hostId)) st.toggleIn(st.favHosts, r.hostId);
  });
}

/// Creators you watched, as a 2-column grid of profile cards. A "Live" badge shows only when
/// they are live right now; no "2 days ago" times.
class WatchHistoryScreen extends StatefulWidget {
  const WatchHistoryScreen({super.key});
  @override
  State<WatchHistoryScreen> createState() => _WatchHistoryScreenState();
}

class _WatchHistoryScreenState extends State<WatchHistoryScreen> {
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

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: ListenableBuilder(
        listenable: Listenable.merge([AppState.I, feed, WatchThumbs.I]),
        builder: (context, _) {
          final real = AppState.I.watched.map((w) => w.split('|')).where((p) => p.length >= 4).toList();
          // demo: until you watch a live, show a few creators so the screen is not empty
          final st = AppState.I;
          final items = real.isNotEmpty || st.isRemoved('history', 'real')
              ? real
              : [
                  for (final c in creators.take(6))
                    if (!st.isRemoved('history', c.id)) [c.id, c.name, '', '0'],
                ];
          return Column(
            children: [
              LargeTitle(
                'Watch history',
                actions: [
                  if (items.isNotEmpty)
                    TextButton(
                      onPressed: st.clearWatched,
                      child: Text(
                        'Clear',
                        style: ts(13, w: FontWeight.w800, c: UC.ink),
                      ),
                    ),
                ],
              ),
              Expanded(
                child: items.isEmpty
                    ? const _Empty(Icons.history_rounded, 'Lives you watch will show here.')
                    : GridView.builder(
                        padding: EdgeInsets.fromLTRB(10, 4, 10, pad.bottom + 16),
                        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          childAspectRatio: .78,
                        ),
                        itemCount: items.length,
                        itemBuilder: (_, i) {
                          final id = items[i][0], name = items[i][1];
                          return ProfileGridCard(
                            hostId: id,
                            name: name,
                            onRemove: () {
                              final entry = st.removeWatched(id);
                              if (entry == null) st.removeCard('history', id);
                              undoToast(
                                context,
                                '$name removed from Watch history',
                                () => entry == null ? st.undoRemove('history', id) : st.restoreWatched(entry),
                              );
                            },
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Recommended: every creator on Umigo, live ones first. Nobody is labelled "New".
class RecommendedScreen extends StatefulWidget {
  const RecommendedScreen({super.key});
  @override
  State<RecommendedScreen> createState() => _RecommendedScreenState();
}

class _RecommendedScreenState extends State<RecommendedScreen> {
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

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: ListenableBuilder(
        listenable: Listenable.merge([feed, AppState.I]),
        builder: (context, _) {
          // demo creators plus anyone live on the server who is not one of them
          final people = <(String, String)>[
            for (final r in feed.others)
              if (creatorById(r.hostId) == null) (r.hostId, r.hostName),
            for (final c in creators) (c.id, c.name),
          ]..removeWhere((p) => AppState.I.isRemoved('recommended', p.$1));
          bool live((String, String) p) => feed.withDemo.any((r) => r.hostId == p.$1);
          people.sort((a, b) => (live(b) ? 1 : 0) - (live(a) ? 1 : 0));
          return Column(
            children: [
              const LargeTitle('Recommended'),
              Expanded(
                child: GridView.builder(
                  padding: EdgeInsets.fromLTRB(10, 4, 10, pad.bottom + 16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: .78,
                  ),
                  itemCount: people.length,
                  itemBuilder: (_, i) {
                    final (id, name) = people[i];
                    return ProfileGridCard(
                      hostId: id,
                      name: name,
                      onRemove: () {
                        AppState.I.removeCard('recommended', id);
                        undoToast(context, '$name removed from Recommended', () => AppState.I.undoRemove('recommended', id));
                      },
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Creator photo card: name and category at the bottom, a "Live" badge only while they are live.
/// Tap opens their live when live, otherwise their profile.
class ProfileGridCard extends StatelessWidget {
  final String hostId, name;

  /// Shows a ✕ that takes the card off this page.
  final VoidCallback? onRemove;
  const ProfileGridCard({super.key, required this.hostId, required this.name, this.onRemove});
  @override
  Widget build(BuildContext context) {
    final c = creatorById(hostId);
    final room = RoomsFeed.I.withDemo.where((r) => r.hostId == hostId).firstOrNull;
    final img = c?.img ?? room?.img;
    final kept = img == null ? WatchThumbs.I[hostId] : null; // last picture of a live that has ended
    return Pressable(
      label: name,
      scale: .97,
      onTap: () {
        if (room != null) {
          openLive(context, room);
        } else if (c != null) {
          openCreator(context, c.id);
        } else {
          toast(context, '$name is offline right now');
        }
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            img != null
                ? fadeInAsset(img, w: double.infinity, h: double.infinity)
                : kept != null
                ? Image.memory(kept, fit: BoxFit.cover, gaplessPlayback: true)
                : DecoratedBox(
                    // same look as a live card without a picture
                    decoration: BoxDecoration(gradient: hostGradient(hostId)),
                    child: Center(
                      child: Text(name.isEmpty ? '?' : name.characters.first.toUpperCase(), style: ds(54, c: Colors.white)),
                    ),
                  ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Color(0x99000000)],
                  stops: [.55, 1],
                ),
              ),
            ),
            if (room != null) const Positioned(left: 8, top: 8, child: LiveBadge()),
            if (onRemove != null) Positioned(right: 2, top: 2, child: RemoveX(onRemove!, label: 'Remove $name')),
            Positioned(
              left: 10,
              right: 10,
              bottom: 10,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: ts(14.5, w: FontWeight.w800, c: Colors.white),
                        ),
                      ),
                      if (c?.verified ?? false) ...[const SizedBox(width: 3), const Icon(Icons.verified_rounded, size: 14, color: Colors.white)],
                    ],
                  ),
                  if (c != null)
                    Text(
                      c.cat,
                      style: ts(11.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .8)),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class InfoScreen extends StatelessWidget {
  final String title, text;
  final IconData icon;
  const InfoScreen(this.title, this.icon, this.text, {super.key});
  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: AuroraBg(
        child: Column(
          children: [
            LargeTitle(title),
            Expanded(child: _Empty(icon, text)),
            SizedBox(height: pad.bottom),
          ],
        ),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Empty(this.icon, this.text);
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          StaggerIn(
            index: 0,
            child: Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [UC.blush, UC.peach], begin: Alignment.topLeft, end: Alignment.bottomRight),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 4),
                boxShadow: [BoxShadow(color: UC.primary.withValues(alpha: .18), blurRadius: 30, offset: const Offset(0, 12))],
              ),
              child: Icon(icon, size: 42, color: UC.primary),
            ),
          ),
          const SizedBox(height: 16),
          StaggerIn(
            index: 1,
            child: Text(
              text,
              textAlign: TextAlign.center,
              style: ts(16, w: FontWeight.w500, c: UC.muted, h: 1.5),
            ),
          ),
        ],
      ),
    ),
  );
}
