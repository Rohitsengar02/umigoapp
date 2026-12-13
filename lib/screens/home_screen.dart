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
import '../widgets/skeleton.dart' show fadeInAsset;
import '../widgets/ui.dart';
import 'add_post_screen.dart';
import 'categories_screen.dart';
import 'creator_profile_screen.dart' show openCreator;
import 'profile_screen.dart';
import '../data/social_data.dart' show Category, Creator, allCategories, creators;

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

  /// Filter chip over Home's live grid: All, Following or a category name.
  String chip = 'All';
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
          var list = _visible(all, byNew: isNew || newest);
          if (tab == null && chip != 'All') {
            list = chip == 'Following'
                ? list.where((r) => st.isFollowing(r.hostId)).toList()
                : list.where((r) => r.tag.toLowerCase() == chip.toLowerCase()).toList();
          }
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
                  // top row: menu · logo · coins · bell · me
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(6, pad.top + 6, 12, 0),
                      child: Row(
                        children: [
                          _TopIcon(Icons.menu_rounded, 'Menu', () => Scaffold.of(context).openDrawer()),
                          const _Logo(),
                          const Spacer(),
                          CoinPill(st.coins, brand: true, small: true, onTap: () => Navigator.pushNamed(context, '/coins')),
                          const SizedBox(width: 2),
                          _TopIcon(Icons.notifications_none_rounded, 'Notifications', () => Navigator.pushNamed(context, '/inbox'), dot: true),
                          const SizedBox(width: 2),
                          Pressable(
                            label: 'Your profile',
                            onTap: () => Navigator.push(context, umiRoute((_) => const WithBack(ProfileScreen()))),
                            child: MyPosts.I.hasStory
                                ? const StoryAvatar(img: 'assets/img/me.jpg', size: 32, story: true)
                                : Avatar(name: st.name, img: 'assets/img/me.jpg', size: 32, border: UC.line, borderW: 1),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Connect bar where other apps put stories (stories live in the Feed tab)
                  SliverToBoxAdapter(
                    child: Padding(padding: const EdgeInsets.fromLTRB(12, 8, 12, 2), child: _connectBanner(list)),
                  ),
                  // Feed · Categories · New, search button on the right
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(4, 2, 12, 0),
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
                          const Spacer(),
                          Pressable(
                            label: searchOpen ? 'Close search' : 'Search lives',
                            onTap: () {
                              setState(() {
                                searchOpen = !searchOpen;
                                if (searchOpen && tab == 'Feed') tab = null;
                                if (!searchOpen) q.clear();
                              });
                              if (searchOpen) WidgetsBinding.instance.addPostFrameCallback((_) => qFocus.requestFocus());
                            },
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(color: searchOpen ? UC.soft : UC.surface, shape: BoxShape.circle),
                              child: Icon(searchOpen ? Icons.close_rounded : Icons.search_rounded, color: searchOpen ? UC.primary : UC.ink, size: 19),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(child: Divider(height: 1, color: UC.line)),
                  if (searchOpen)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                        child: SizedBox(
                          height: 42,
                          child: SearchPill(controller: q, focus: qFocus, hint: 'Search hosts, topics, lives…', onFilter: _sortSheet, filterOn: newest),
                        ),
                      ),
                    ),
                  ...switch (tab) {
                    null => [if (!searching) _chipsRow(), ..._livesTab(list, newTab: false, searching: searching)],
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

  /// Feed tab: stories on top, then the Instagram-style scroll of photo posts (my own first).
  List<Widget> _postsTab() {
    final posts = [...MyPosts.I.items, ...demoPosts.where((p) => !AppState.I.isBlocked(p.creatorId))];
    return [
      SliverToBoxAdapter(child: _StoriesRow()),
      SliverToBoxAdapter(child: Divider(height: 1, color: UC.line)),
      const SliverToBoxAdapter(child: SizedBox(height: 10)),
      SliverList.builder(
        itemCount: posts.length,
        itemBuilder: (_, i) => PostCard(posts[i], key: ValueKey(posts[i].id)),
      ),
    ];
  }

  /// All · Following · categories, over Home's live grid.
  Widget _chipsRow() {
    final names = ['All', 'Following', for (final c in allCategories) c.name];
    return SliverToBoxAdapter(
      child: SizedBox(
        height: 48,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
          itemCount: names.length,
          separatorBuilder: (_, _) => const SizedBox(width: 6),
          itemBuilder: (_, i) {
            final n = names[i];
            final on = chip == n;
            return Pressable(
              label: n,
              onTap: () => setState(() => chip = n),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: on ? UC.primary : UC.card,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(color: on ? UC.primary : UC.line),
                ),
                child: Text(
                  n,
                  style: ts(12.5, w: on ? FontWeight.w700 : FontWeight.w600, c: on ? Colors.white : UC.ink),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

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
      height: 64,
      padding: const EdgeInsets.only(left: 10, right: 14),
      decoration: BoxDecoration(gradient: UC.brandGradient, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          SizedBox(
            width: 70,
            height: 40,
            child: Stack(
              children: [
                for (final (i, img) in const ['assets/img/priya.jpg', 'assets/img/rahul.jpg', 'assets/img/zara.jpg'].indexed)
                  Positioned(
                    left: i * 16.0,
                    top: 2,
                    child: Avatar(img: img, size: 36, border: Colors.white, borderW: 2),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Connect',
                  style: ts(17, w: FontWeight.w800, c: Colors.white),
                ),
                Text(
                  '“Every stranger has a story”',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(12, w: FontWeight.w600, c: Colors.white.withValues(alpha: .9)),
                ),
              ],
            ),
          ),
          const Icon(Icons.shuffle_rounded, color: Colors.white, size: 22),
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
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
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
                  width: 112,
                  padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: f.colors),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: on ? UC.ink : Colors.transparent, width: 2),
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
                        style: ts(13, w: FontWeight.w800, c: Colors.white),
                      ),
                      Text(
                        d == 0 ? 'Today' : (d <= 30 ? 'In $d days' : f.dateLabel),
                        style: ts(10.5, w: FontWeight.w700, c: Colors.white.withValues(alpha: .85)),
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
          padding: const EdgeInsets.fromLTRB(12, 2, 12, 0),
          sliver: homeLiveGridSliver(list, showAge: newTab),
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
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: ts(14.5, w: selected ? FontWeight.w800 : FontWeight.w500, c: selected ? UC.ink : UC.muted),
            ),
            const SizedBox(height: 8),
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOut,
              height: 2.5,
              width: selected ? 28 : 0,
              decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(2)),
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
      width: 38,
      height: 38,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: 22, color: UC.ink),
          if (dot)
            Positioned(
              top: 9,
              right: 10,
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

/// umigo wordmark: a rose-to-coral "u" then the name.
class _Logo extends StatelessWidget {
  const _Logo();
  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      ShaderMask(
        blendMode: BlendMode.srcIn,
        shaderCallback: (r) => UC.brandGradient.createShader(r),
        child: Text('U', style: ds(24, h: 1, w: FontWeight.w900)),
      ),
      const SizedBox(width: 5),
      Text('umigo', style: ds(19, c: UC.ink, ls: -.3, h: 1)),
    ],
  );
}

/// Feed tab stories: your story first, then creators (those with a story get the coloured ring).
class _StoriesRow extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final list = [...creators]..sort((a, b) => (hasStory(b.id) ? 1 : 0) - (hasStory(a.id) ? 1 : 0));
    return SizedBox(
      height: 96,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
        itemCount: list.length + 1,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (_, i) {
          if (i == 0) {
            final mine = MyPosts.I.hasStory;
            return _StoryItem(
              label: 'Your story',
              onTap: () => mine
                  ? showStory(context, 'You', 'assets/img/me.jpg', MyPosts.I.story!)
                  : Navigator.push(context, umiRoute((_) => const AddPostScreen(story: true))),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  StoryAvatar(img: 'assets/img/me.jpg', size: 58, story: mine),
                  if (!mine)
                    Positioned(
                      right: -1,
                      bottom: -1,
                      child: Container(
                        width: 20,
                        height: 20,
                        decoration: BoxDecoration(
                          color: UC.primary,
                          shape: BoxShape.circle,
                          border: Border.all(color: UC.bg, width: 2),
                        ),
                        child: const Icon(Icons.add_rounded, size: 13, color: Colors.white),
                      ),
                    ),
                ],
              ),
            );
          }
          final Creator c = list[i - 1];
          final story = hasStory(c.id);
          return _StoryItem(
            label: c.handle.replaceFirst('@', ''),
            onTap: () => story ? showStory(context, c.name, c.img, c.photos.isNotEmpty ? c.photos.first : c.img) : openCreator(context, c.id),
            child: story ? StoryAvatar(img: c.img, size: 58, story: true) : Avatar(img: c.img, size: 58, border: UC.line, borderW: 1),
          );
        },
      ),
    );
  }
}

class _StoryItem extends StatelessWidget {
  final String label;
  final Widget child;
  final VoidCallback onTap;
  const _StoryItem({required this.label, required this.child, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    child: SizedBox(
      width: 62,
      child: Column(
        children: [
          child,
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: ts(11, w: FontWeight.w500, c: UC.ink),
          ),
        ],
      ),
    ),
  );
}

/// Full-screen story: one photo for 5 seconds with a progress line; tap to close.
void showStory(BuildContext context, String name, String avatar, String img) {
  Navigator.push(
    context,
    PageRouteBuilder<void>(
      opaque: false,
      pageBuilder: (_, _, _) => _StoryView(name: name, avatar: avatar, img: img),
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
    ),
  );
}

class _StoryView extends StatefulWidget {
  final String name, avatar, img;
  const _StoryView({required this.name, required this.avatar, required this.img});
  @override
  State<_StoryView> createState() => _StoryViewState();
}

class _StoryViewState extends State<_StoryView> with SingleTickerProviderStateMixin {
  late final AnimationController c = AnimationController(vsync: this, duration: const Duration(seconds: 5))
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) Navigator.maybePop(context);
    })
    ..forward();
  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return GestureDetector(
      onTap: () => Navigator.maybePop(context),
      child: ColoredBox(
        color: Colors.black,
        child: Stack(
          fit: StackFit.expand,
          children: [
            fadeInAsset(widget.img),
            Positioned(
              left: 10,
              right: 10,
              top: pad.top + 8,
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: c,
                    builder: (_, _) => ClipRRect(
                      borderRadius: BorderRadius.circular(2),
                      child: LinearProgressIndicator(value: c.value, minHeight: 2.5, color: Colors.white, backgroundColor: Colors.white24),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Avatar(img: widget.avatar, size: 32, border: Colors.white, borderW: 1),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.name,
                          style: ts(14, w: FontWeight.w700, c: Colors.white),
                        ),
                      ),
                      const Icon(Icons.close_rounded, color: Colors.white),
                    ],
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
