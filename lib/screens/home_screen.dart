import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../data/posts_data.dart';
import '../widgets/post_feed.dart';

import '../live/rooms_feed.dart';
import '../live/token_api.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/live_cards.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';
import 'categories_screen.dart';
import 'profile_screen.dart';
import '../data/social_data.dart' show Category, allCategories;

/// Home: top bar, then Feed · Categories · New as plain text tabs.
/// By default Home shows every live (slim Connect banner + search); Feed = Instagram-style vertical posts,
/// Categories = all categories, New = festival themes and the newest lives.
/// Real lives from the server come first (with camera thumbnails), demo lives after them.

/// Fired when Home is tapped in the bottom bar while already on Home.
final homeReset = ValueNotifier<int>(0);

class Festival {
  final String name, emoji;
  final int month, day;
  final List<Color> colors;
  const Festival(this.name, this.emoji, this.month, this.day, this.colors);

  /// Days until the next time this festival comes round (0 = today).
  int daysFrom(DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    var d = DateTime(now.year, month, day);
    if (d.isBefore(today)) d = DateTime(now.year + 1, month, day);
    return d.difference(today).inDays;
  }

  String get dateLabel => '$day ${const ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'][month - 1]}';
}

/// Event themes for the New tab. Dates for moving festivals are 2027 estimates until the backend sends them.
const festivals = <Festival>[
  Festival('Christmas', '🎄', 12, 25, [Color(0xFF1F8A4C), Color(0xFFD62F3A)]),
  Festival('New Year', '🎆', 1, 1, [Color(0xFF111111), Color(0xFFD4A537)]),
  Festival('Valentine', '💘', 2, 14, [Color(0xFFD6456B), Color(0xFFF4946C)]),
  Festival('Eid', '🌙', 3, 10, [Color(0xFF0E7C66), Color(0xFF2BB673)]),
  Festival('Holi', '🎨', 3, 22, [Color(0xFFFF4D8D), Color(0xFF2D8CFF)]),
  Festival('Rakhi', '🪢', 8, 17, [Color(0xFFF2711C), Color(0xFFFFC46B)]),
  Festival('Diwali', '🪔', 10, 29, [Color(0xFFE85D04), Color(0xFFFFB703)]),
  Festival('Halloween', '🎃', 10, 31, [Color(0xFF1B1B1B), Color(0xFFF2711C)]),
];

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

const _tabs = ['Feed', 'Categories', 'New'];

class _HomeScreenState extends State<HomeScreen> {
  /// null = every live (Home's default). Feed = the Instagram-style posts feed.
  String? tab;
  bool newest = false;
  bool searchOpen = false;
  String? event;
  final scroll = ScrollController();
  final q = TextEditingController();
  final qFocus = FocusNode();
  final feed = RoomsFeed.I;

  @override
  void initState() {
    super.initState();
    feed.attach();
    homeReset.addListener(_reset);
  }

  /// Tapping Home in the bottom bar while on Home: back to the live grid, scrolled to the top.
  void _reset() {
    if (!mounted) return;
    setState(() {
      tab = null;
      searchOpen = false;
      q.clear();
    });
    if (scroll.hasClients) scroll.animateTo(0, duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
  }

  @override
  void dispose() {
    feed.detach();
    homeReset.removeListener(_reset);
    scroll.dispose();
    q.dispose();
    qFocus.dispose();
    super.dispose();
  }

  bool _match(LiveRoomInfo r, String t) {
    final s = t.toLowerCase();
    return r.tag.toLowerCase().contains(s) || r.title.toLowerCase().contains(s) || r.hostName.toLowerCase().contains(s);
  }

  List<LiveRoomInfo> _visible(List<LiveRoomInfo> all, {required bool byNew}) {
    var list = [...all];
    final term = q.text.trim();
    if (term.isNotEmpty) list = list.where((r) => _match(r, term)).toList();
    // real lives first (with their camera thumbnails), then demo lives
    list.sort((a, b) {
      final d = (a.demoId == null ? 0 : 1) - (b.demoId == null ? 0 : 1);
      if (d != 0) return d;
      return byNew ? b.startedAt.compareTo(a.startedAt) : b.viewers.compareTo(a.viewers);
    });
    return list;
  }

  /// Lives in a category right now: the demo count plus real lives tagged with it.
  int _catCount(Category c, List<LiveRoomInfo> real) => c.lives + real.where((r) => r.tag.toLowerCase() == c.name.toLowerCase()).length;

  void _sortSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (c) => Padding(
        padding: EdgeInsets.fromLTRB(12, 0, 12, MediaQuery.paddingOf(c).bottom + 12),
        child: SoftCard(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(color: UC.line, borderRadius: BorderRadius.circular(9)),
                ),
              ),
              const SizedBox(height: 16),
              Text('Sort lives', style: ds(22)),
              const SizedBox(height: 14),
              SlideSegmented(
                items: const ['Most watched', 'Newest'],
                value: newest ? 'Newest' : 'Most watched',
                onChanged: (v) {
                  setState(() => newest = v == 'Newest');
                  Navigator.pop(c);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return ColoredBox(
      color: UC.bg,
      child: ListenableBuilder(
        listenable: Listenable.merge([feed, AppState.I, q, MyPosts.I, homeReset]),
        builder: (context, _) {
          final st = AppState.I;
          final real = feed.others;
          final all = feed.withDemo;
          final term = q.text.trim();
          final searching = term.isNotEmpty;
          final isNew = tab == 'New';
          final list = _visible(all, byNew: isNew || newest);
          final cats = allCategories
              .where((c) => !searching || c.name.toLowerCase().contains(term.toLowerCase()) || c.blurb.toLowerCase().contains(term.toLowerCase()))
              .toList();
          return RefreshIndicator(
            color: UC.primary,
            edgeOffset: pad.top,
            onRefresh: feed.refresh,
            child: GestureDetector(
              onTap: () => qFocus.unfocus(),
              behavior: HitTestBehavior.translucent,
              child: CustomScrollView(
                controller: scroll,
                physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                slivers: [
                  // top row: menu · coins · bell · me
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(12, pad.top + 8, 12, 0),
                      child: Row(
                        children: [
                          _TopIcon(Icons.menu_rounded, 'Menu', () => Scaffold.of(context).openDrawer()),
                          const Spacer(),
                          CoinPill(st.coins, onTap: () => Navigator.pushNamed(context, '/coins')),
                          const SizedBox(width: 4),
                          _TopIcon(Icons.notifications_none_rounded, 'Notifications', () => Navigator.pushNamed(context, '/inbox'), dot: true),
                          const SizedBox(width: 4),
                          Pressable(
                            label: 'Your profile',
                            onTap: () => Navigator.push(context, umiRoute((_) => const WithBack(ProfileScreen()))),
                            child: MyPosts.I.hasStory
                                ? const StoryAvatar(img: 'assets/img/me.jpg', size: 38, story: true)
                                : Avatar(name: st.name, img: 'assets/img/me.jpg', size: 38, border: UC.line, borderW: 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Feed · Categories · New: plain text, black underline on the open one
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
                      child: Row(
                        children: [
                          for (final t in _tabs)
                            _TextTab(
                              t,
                              selected: tab == t,
                              onTap: () {
                                // tapping the open tab again goes back to Home's live grid
                                setState(() => tab = tab == t ? null : t);
                                if (tab != null) {
                                  searchOpen = false;
                                  q.clear();
                                }
                              },
                            ),
                        ],
                      ),
                    ),
                  ),
                  ...switch (tab) {
                    null => [_connectRow(list), ..._livesTab(list, newTab: false, searching: searching)],
                    'Feed' => _postsTab(),
                    'Categories' => _categoriesTab(cats, real),
                    _ => [..._eventsRow(), ..._livesTab(list, newTab: true, searching: false)],
                  },
                  SliverToBoxAdapter(child: SizedBox(height: navSpace(context))),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Instagram-style scroll of photo posts (my own first, then creators).
  List<Widget> _postsTab() {
    final posts = [...MyPosts.I.items, ...demoPosts];
    return [
      SliverToBoxAdapter(child: Divider(height: 1, color: UC.line)),
      const SliverToBoxAdapter(child: SizedBox(height: 10)),
      SliverList.builder(
        itemCount: posts.length,
        itemBuilder: (_, i) => PostCard(posts[i], key: ValueKey(posts[i].id)),
      ),
    ];
  }

  /// Slim Connect banner on the left, a search button (about 10% of the width) on the right.
  /// The search button opens a search field in place of the row.
  Widget _connectRow(List<LiveRoomInfo> all) {
    final w = MediaQuery.sizeOf(context).width;
    final searchW = (w * .10).clamp(44.0, 56.0);
    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(5, 2, 5, 8),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: searchOpen
              ? Row(
                  key: const ValueKey('search'),
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 48,
                        child: SearchPill(controller: q, focus: qFocus, hint: 'Search hosts, topics, lives…', onFilter: _sortSheet, filterOn: newest),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Close search',
                      onPressed: () => setState(() {
                        searchOpen = false;
                        q.clear();
                        qFocus.unfocus();
                      }),
                      icon: Icon(Icons.close_rounded, color: UC.ink),
                    ),
                  ],
                )
              : Row(
                  key: const ValueKey('banner'),
                  children: [
                    Expanded(child: _connectBanner(all)),
                    const SizedBox(width: 6),
                    Pressable(
                      label: 'Search lives',
                      onTap: () {
                        setState(() => searchOpen = true);
                        WidgetsBinding.instance.addPostFrameCallback((_) => qFocus.requestFocus());
                      },
                      child: Container(
                        width: searchW,
                        height: 48,
                        decoration: BoxDecoration(
                          color: UC.card,
                          border: Border.all(color: UC.line),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.search_rounded, color: UC.ink, size: 24),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  /// Slim, plain Connect row: three faces, two lines of text, a shuffle icon. No colour fill.
  Widget _connectBanner(List<LiveRoomInfo> all) => Pressable(
    label: 'Connect with someone new',
    scale: .98,
    onTap: () {
      if (all.isEmpty) {
        toast(context, feed.serverConfigured ? 'Nobody is live right now. Try again soon!' : 'Add your live server first.');
        return;
      }
      openLive(context, all[Random().nextInt(all.length)]);
    },
    child: Container(
      height: 48,
      padding: const EdgeInsets.only(left: 6, right: 12),
      decoration: BoxDecoration(
        color: UC.card,
        border: Border.all(color: UC.line),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 58,
            height: 32,
            child: Stack(
              children: [
                for (final (i, img) in const ['assets/img/priya.jpg', 'assets/img/rahul.jpg', 'assets/img/zara.jpg'].indexed)
                  Positioned(
                    left: i * 12.0,
                    child: Avatar(img: img, size: 32, border: UC.card, borderW: 1.5),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: 'Connect  ',
                    style: ts(14.5, w: FontWeight.w800, c: UC.ink),
                  ),
                  TextSpan(
                    text: 'Meet someone new',
                    style: ts(13, w: FontWeight.w500, c: UC.muted),
                  ),
                ],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Icon(Icons.shuffle_rounded, color: UC.ink, size: 20),
        ],
      ),
    ),
  );

  /// New tab: festival and event themes, the next ones first.
  List<Widget> _eventsRow() {
    final now = DateTime.now();
    final list = [...festivals]..sort((a, b) => a.daysFrom(now).compareTo(b.daysFrom(now)));
    return [
      SliverToBoxAdapter(
        child: SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(5, 2, 5, 8),
            itemCount: list.length,
            separatorBuilder: (_, _) => const SizedBox(width: 6),
            itemBuilder: (_, i) {
              final f = list[i];
              final d = f.daysFrom(now);
              final on = event == f.name;
              return Pressable(
                label: f.name,
                onTap: () => setState(() => event = on ? null : f.name),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 108,
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  decoration: BoxDecoration(
                    color: UC.card,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: on ? UC.ink : UC.line, width: on ? 1.5 : 1),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(f.emoji, style: const TextStyle(fontSize: 24)),
                      const Spacer(),
                      Text(
                        f.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(13, w: FontWeight.w700, c: UC.ink),
                      ),
                      Text(
                        d == 0 ? 'Today' : (d <= 30 ? 'In $d days' : f.dateLabel),
                        style: ts(11, w: FontWeight.w500, c: UC.muted),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      if (event != null)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
            child: Text(
              '$event theme lives',
              style: ts(14, w: FontWeight.w800, c: UC.ink),
            ),
          ),
        ),
    ];
  }

  /// Every live as a slim grid (5px gaps, light corners). Real lives come first.
  /// In the New tab the newest come first and show when they started.
  List<Widget> _livesTab(List<LiveRoomInfo> list, {required bool newTab, required bool searching}) {
    final term = q.text.trim();
    return [
      if (searching)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: Text(
              '${list.length} ${list.length == 1 ? 'live matches' : 'lives match'} “$term”',
              style: ts(13, w: FontWeight.w600, c: UC.muted),
            ),
          ),
        ),
      if (list.isEmpty)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: NoLives(
              serverConfigured: feed.serverConfigured,
              error: feed.error,
              emptyText: searching ? 'No lives match “$term”.' : 'Nobody is live right now.',
            ),
          ),
        )
      else
        SliverPadding(
          key: ValueKey('lives-$newTab'),
          padding: const EdgeInsets.symmetric(horizontal: 5),
          sliver: liveGridSliver(list, showAge: newTab, gap: 5, radius: 12),
        ),
    ];
  }

  /// Every category as a bento of photo tiles; a tap opens its lives.
  List<Widget> _categoriesTab(List<Category> cats, List<LiveRoomInfo> real) => [
    if (cats.isEmpty)
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(40),
          child: Text(
            'No category called “${q.text.trim()}”',
            textAlign: TextAlign.center,
            style: ts(15, w: FontWeight.w700, c: UC.muted),
          ),
        ),
      )
    else
      SliverPadding(
        key: const ValueKey('cats'),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverList.list(children: categoryBento(cats, count: (c) => _catCount(c, real))),
      ),
  ];
}

/// Plain text tab with a black underline when selected.
class _TextTab extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _TextTab(this.label, {required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
    selected: selected,
    button: true,
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: ts(16, w: selected ? FontWeight.w800 : FontWeight.w600, c: UC.ink),
            ),
            const SizedBox(height: 5),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              height: 2.5,
              width: selected ? 24 : 0,
              decoration: BoxDecoration(color: UC.ink, borderRadius: BorderRadius.circular(2)),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Bare icon button for the Home top row (black on white in light theme).
class _TopIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool dot;
  const _TopIcon(this.icon, this.label, this.onTap, {this.dot = false});
  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: SizedBox(
      width: 44,
      height: 44,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 26, color: UC.ink),
          if (dot)
            Positioned(
              top: 10,
              right: 11,
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: UC.primary,
                  shape: BoxShape.circle,
                  border: Border.all(color: UC.bg, width: 1.5),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
