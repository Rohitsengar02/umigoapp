import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/posts_data.dart';
import '../screens/creator_profile_screen.dart';
import '../safety/report_sheet.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'edited_photo.dart';
import 'pay_sheet.dart';
import 'skeleton.dart';
import 'ui.dart';

/// Instagram-style photo post: header, photo (double tap to like), like · tip · save. No comments.
class PostCard extends StatefulWidget {
  final Post post;
  const PostCard(this.post, {super.key});
  @override
  State<PostCard> createState() => _PostCardState();
}

class _PostCardState extends State<PostCard> with SingleTickerProviderStateMixin {
  late final AnimationController heart = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));

  @override
  void dispose() {
    heart.dispose();
    super.dispose();
  }

  Post get p => widget.post;
  bool get mine => p.creatorId == 'me';

  void _like({bool onlyOn = false}) {
    final st = AppState.I;
    final liked = st.likedPosts.contains(p.id);
    if (onlyOn && liked) {
      heart.forward(from: 0);
      return;
    }
    HapticFeedback.lightImpact();
    st.toggleIn(st.likedPosts, p.id);
    if (!liked) heart.forward(from: 0);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    final name = mine ? st.name : p.creator.name;
    final img = mine ? 'assets/img/me.jpg' : p.creator.img;
    final handle = mine ? st.username : p.creator.handle;
    return ListenableBuilder(
      listenable: st,
      builder: (context, _) {
        final liked = st.likedPosts.contains(p.id);
        final saved = st.savedPosts.contains(p.id);
        final likes = p.likes + (liked ? 1 : 0);
        return Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // header
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 0, 4, 8),
                child: Row(
                  children: [
                    Pressable(
                      label: name,
                      onTap: mine ? null : () => openCreator(context, p.creatorId),
                      child: Row(
                        children: [
                          StoryAvatar(img: img, name: name, size: 38, story: !mine && hasStory(p.creatorId)),
                          const SizedBox(width: 10),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    handle,
                                    style: ts(14, w: FontWeight.w800, c: UC.ink),
                                  ),
                                  if (!mine && p.creator.verified) ...[
                                    const SizedBox(width: 3),
                                    const Icon(Icons.verified_rounded, size: 14, color: Color(0xFF3B8BFF)),
                                  ],
                                ],
                              ),
                              Text(
                                mine ? 'Just now' : p.creator.cat,
                                style: ts(11.5, w: FontWeight.w600, c: UC.muted),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    IconButton(
                      tooltip: 'More',
                      onPressed: () => mine
                          ? toast(context, 'This is your post')
                          : showContentReport(context, kind: 'post', userId: p.creatorId, userName: p.creator.name, targetId: p.id, text: p.caption),
                      icon: Icon(Icons.more_horiz_rounded, color: UC.ink),
                    ),
                  ],
                ),
              ),
              // photo
              GestureDetector(
                onDoubleTap: () => _like(onlyOn: true),
                child: AspectRatio(
                  aspectRatio: 4 / 5,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (p.edit != null)
                        FittedBox(
                          fit: BoxFit.cover,
                          clipBehavior: Clip.hardEdge,
                          child: SizedBox(width: 360, height: 360 / p.edit!.ratio, child: EditedPhoto(p.edit!)),
                        )
                      else
                        fadeInAsset(p.img, w: double.infinity, h: double.infinity),
                      if (p.premium)
                        Positioned(
                          top: 10,
                          left: 10,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: .55), borderRadius: BorderRadius.circular(99)),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.diamond_rounded, size: 13, color: Colors.white),
                                const SizedBox(width: 4),
                                Text(
                                  'Fan Club',
                                  style: ts(11.5, w: FontWeight.w800, c: Colors.white),
                                ),
                              ],
                            ),
                          ),
                        ),
                      Center(
                        child: AnimatedBuilder(
                          animation: heart,
                          builder: (_, _) {
                            final t = heart.value;
                            if (t == 0 || t == 1) return const SizedBox.shrink();
                            final s = t < .3 ? Curves.easeOutBack.transform(t / .3) : 1.0;
                            final o = t < .7 ? 1.0 : 1 - (t - .7) / .3;
                            return Opacity(
                              opacity: o,
                              child: Transform.scale(
                                scale: s,
                                // see-through red heart (Rohit, 24 Dec 2026)
                                child: const Icon(
                                  Icons.favorite_rounded,
                                  size: 96,
                                  color: Color(0xB3FF2D55),
                                  shadows: [Shadow(color: Color(0x33000000), blurRadius: 24)],
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              // like · tip · save
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: liked ? 'Unlike' : 'Like',
                      onPressed: _like,
                      icon: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        transitionBuilder: (c, a) => ScaleTransition(scale: a, child: c),
                        child: Icon(
                          liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
                          key: ValueKey(liked),
                          size: 27,
                          color: liked ? UC.primary : UC.ink,
                        ),
                      ),
                    ),
                    if (!mine && p.tipsOn)
                      Pressable(
                        label: 'Give tip',
                        onTap: () => showTipSheet(context, p),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                          child: Row(
                            children: [
                              const CoinDot(size: 22),
                              const SizedBox(width: 6),
                              Text(
                                'Tip',
                                style: ts(14, w: FontWeight.w800, c: UC.ink),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const Spacer(),
                    IconButton(
                      tooltip: saved ? 'Remove from saved' : 'Save',
                      onPressed: () {
                        HapticFeedback.selectionClick();
                        st.toggleIn(st.savedPosts, p.id);
                      },
                      icon: Icon(saved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded, size: 27, color: UC.ink),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${fmtIn(likes)} likes${p.tips > 0 ? ' · ${fmtIn(p.tips)} tips' : ''}',
                      style: ts(13.5, w: FontWeight.w800, c: UC.ink),
                    ),
                    if (p.caption.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: '$handle ',
                              style: ts(13.5, w: FontWeight.w800, c: UC.ink),
                            ),
                            TextSpan(
                              text: p.caption,
                              style: ts(13.5, w: FontWeight.w500, c: UC.ink, h: 1.35),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      p.when == 'now' ? 'Just now' : '${p.when} ago',
                      style: ts(11.5, w: FontWeight.w600, c: UC.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Quick coin tip for a post. The ledger is client-side until the backend lands.
void showTipSheet(BuildContext context, Post p) {
  final c = p.creator;
  const amounts = [10, 50, 100, 500];
  showUmiSheet(
    context,
    (ctx) => ListenableBuilder(
      listenable: AppState.I,
      builder: (ctx, _) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              StoryAvatar(img: c.img, size: 42, story: hasStory(c.id)),
              const SizedBox(width: 10),
              Expanded(child: Text('Tip ${c.name.split(' ').first}', style: ds(22))),
              CoinPill(AppState.I.coins, onTap: () => Navigator.pushNamed(context, '/coins')),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Tips go straight to the creator as diamonds.',
            style: ts(13, w: FontWeight.w500, c: UC.muted),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              for (final a in amounts) ...[
                Expanded(
                  child: Pressable(
                    label: 'Tip $a coins',
                    onTap: () {
                      Navigator.pop(ctx);
                      if (!AppState.I.spend(a)) {
                        toast(context, 'Not enough coins. Recharge to tip $a.');
                        return;
                      }
                      HapticFeedback.mediumImpact();
                      toast(context, 'You tipped ${c.name.split(' ').first} $a coins 💝');
                    },
                    child: Container(
                      height: 74,
                      decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(20)),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const CoinDot(size: 24),
                          const SizedBox(height: 6),
                          Text(
                            fmtIn(a),
                            style: ts(15, w: FontWeight.w800, c: UC.ink),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (a != amounts.last) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    ),
  );
}
