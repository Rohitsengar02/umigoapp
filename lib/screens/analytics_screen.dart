import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';

/// Creator analytics: Overview (numbers for the period) and Recap (a shareable summary).
/// Demo numbers until the NestJS backend owns views, followers and the earnings ledger.
class AnalyticsScreen extends StatefulWidget {
  /// 'Overview' or 'Recap'.
  final String initialView;
  const AnalyticsScreen({super.key, this.initialView = 'Overview'});
  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

const kPeriods = ['Today', '7 days', 'All'];

class _Stat {
  final IconData icon;
  final Color tint;
  final String value;
  final String label;
  final String delta; // '' = no comparison
  const _Stat(this.icon, this.tint, this.value, this.label, this.delta);
}

class _Row {
  final IconData icon;
  final String title;
  final String sub;
  final String value;
  final List<double> bars;
  const _Row(this.icon, this.title, this.value, this.bars, {this.sub = ''});
}

class _Period {
  final String span; // "today", "the last 7 days", "all time"
  final String compare; // "vs yesterday"
  final List<String> barLabels;
  final List<_Stat> stats;
  final List<_Row> rows;
  final String recapTitle;
  final String recapHead;
  final List<_Stat> recap;
  const _Period({
    required this.span,
    required this.compare,
    required this.barLabels,
    required this.stats,
    required this.rows,
    required this.recapTitle,
    required this.recapHead,
    required this.recap,
  });
}

const _views = Icons.play_arrow_rounded;
const _people = Icons.people_alt_rounded;
const _crown = Icons.workspace_premium_rounded;
const _coins = Icons.payments_rounded;
const _gold = Color(0xFFE2A100);
const _violet = Color(0xFF8E5BD9);

final Map<String, _Period> _data = {
  'Today': const _Period(
    span: 'today',
    compare: 'vs yesterday',
    barLabels: ['12a', '4a', '8a', '12p', '4p', '8p'],
    stats: [
      _Stat(_views, UC.primary, '38.2K', 'Total views', '+9.1%'),
      _Stat(_people, UC.primary, '12.4K', 'Followers', '+0.6%'),
      _Stat(_crown, _gold, '199', 'Subscribers', '+1.5%'),
      _Stat(_coins, _gold, '₹6,940', 'Total earnings', '+12.2%'),
    ],
    rows: [
      _Row(Icons.sensors_rounded, 'Live sessions', '2', [0, 0, 0, 1, 0, 1]),
      _Row(Icons.schedule_rounded, 'Live hours', '3.1 hrs', [0, 0, 0, 1.2, 0, 1.9]),
      _Row(Icons.card_giftcard_rounded, 'Gifts & tips', '₹4,620', [80, 0, 120, 1240, 610, 2570]),
      _Row(Icons.forum_rounded, 'Super Chat', '₹1,150', [0, 0, 50, 300, 200, 600]),
      _Row(Icons.smart_display_rounded, 'Content views', '64.5K', [4.1, 1.2, 6.8, 14.9, 16.2, 21.3]),
      _Row(Icons.favorite_rounded, 'Total engagement', '5.2K', [.3, .1, .6, 1.2, 1.3, 1.7], sub: 'Likes · Comments · Shares'),
    ],
    recapTitle: 'Your Today Recap',
    recapHead: 'Great day on Umigo!',
    recap: [
      _Stat(_views, UC.primary, '38.2K', 'Total views', '+9%'),
      _Stat(_people, _violet, '71%', 'Views from non-followers', '+4%'),
      _Stat(_crown, _gold, '12,402', 'Followers', '+74'),
      _Stat(_coins, _gold, '₹6,940', 'Total earnings', '+12%'),
    ],
  ),
  '7 days': const _Period(
    span: 'the last 7 days',
    compare: 'vs last week',
    barLabels: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'],
    stats: [
      _Stat(_views, UC.primary, '245.8K', 'Total views', '+12.4%'),
      _Stat(_people, UC.primary, '12.4K', 'Followers', '+3.8%'),
      _Stat(_crown, _gold, '199', 'Subscribers', '+8.7%'),
      _Stat(_coins, _gold, '₹48,277', 'Total earnings', '+15.9%'),
    ],
    rows: [
      _Row(Icons.sensors_rounded, 'Live sessions', '12', [1, 2, 1, 2, 2, 3, 1]),
      _Row(Icons.schedule_rounded, 'Live hours', '18.4 hrs', [1.5, 3.2, 1.1, 2.8, 3.0, 4.9, 1.9]),
      _Row(Icons.card_giftcard_rounded, 'Gifts & tips', '₹31,880', [2900, 4100, 2300, 4800, 5200, 8200, 4380]),
      _Row(Icons.forum_rounded, 'Super Chat', '₹7,850', [700, 900, 600, 1200, 1300, 2050, 1100]),
      _Row(Icons.smart_display_rounded, 'Content views', '412.7K', [41, 52, 47, 63, 68, 81, 60]),
      _Row(Icons.favorite_rounded, 'Total engagement', '34.9K', [3.4, 4.6, 3.9, 5.1, 5.6, 7.4, 4.9], sub: 'Likes · Comments · Shares'),
    ],
    recapTitle: 'Your Weekly Recap',
    recapHead: 'You crushed it this week!',
    recap: [
      _Stat(_views, UC.primary, '245.8K', 'Total views', '+12%'),
      _Stat(_people, _violet, '68%', 'Views from non-followers', '+15%'),
      _Stat(_crown, _gold, '12,402', 'Followers', '+456'),
      _Stat(_coins, _gold, '₹48,277', 'Total earnings', '+16%'),
    ],
  ),
  'All': const _Period(
    span: 'all time',
    compare: 'last 30 days',
    barLabels: ['Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'],
    stats: [
      _Stat(_views, UC.primary, '4.6M', 'Total views', '+26%'),
      _Stat(_people, UC.primary, '12.4K', 'Followers', '+1.9K'),
      _Stat(_crown, _gold, '199', 'Subscribers', '+38'),
      _Stat(_coins, _gold, '₹6,12,480', 'Total earnings', '+31%'),
    ],
    rows: [
      _Row(Icons.sensors_rounded, 'Live sessions', '186', [18, 24, 29, 35, 38, 42]),
      _Row(Icons.schedule_rounded, 'Live hours', '272 hrs', [24, 33, 41, 52, 58, 64]),
      _Row(Icons.card_giftcard_rounded, 'Gifts & tips', '₹4,05,300', [31, 44, 58, 74, 92, 106]),
      _Row(Icons.forum_rounded, 'Super Chat', '₹96,420', [7, 10, 14, 18, 22, 25]),
      _Row(Icons.smart_display_rounded, 'Content views', '7.9M', [.7, .9, 1.1, 1.4, 1.7, 2.1]),
      _Row(Icons.favorite_rounded, 'Total engagement', '612K', [52, 71, 88, 112, 131, 158], sub: 'Likes · Comments · Shares'),
    ],
    recapTitle: 'Your Umigo Recap',
    recapHead: 'What a journey so far!',
    recap: [
      _Stat(_views, UC.primary, '4.6M', 'Total views', '+26%'),
      _Stat(_people, _violet, '64%', 'Views from non-followers', '+6%'),
      _Stat(_crown, _gold, '12,402', 'Followers', '+1.9K'),
      _Stat(_coins, _gold, '₹6,12,480', 'Total earnings', '+31%'),
    ],
  ),
};

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  late String view = widget.initialView;
  String period = '7 days';

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final d = _data[period]!;
    return Scaffold(
      body: AuroraBg(
        child: Column(
          children: [
            SizedBox(height: pad.top),
            TopBar(
              'Analytics',
              actions: [GlassCircle(Icons.info_outline_rounded, label: 'About analytics', size: 42, onTap: () => _about(context))],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 0),
              child: SlideSegmented(items: const ['Overview', 'Recap'], value: view, onChanged: (v) => setState(() => view = v)),
            ),
            SizedBox(
              height: 58,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                children: [
                  for (final p in kPeriods)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChipX(p, on: p == period, onTap: () => setState(() => period = p)),
                    ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 260),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (c, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, .02), end: Offset.zero).animate(a),
                    child: c,
                  ),
                ),
                child: KeyedSubtree(key: ValueKey('$view$period'), child: view == 'Overview' ? _overview(context, d, pad) : _recap(context, d, pad)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------- Overview ----------

  Widget _overview(BuildContext context, _Period d, EdgeInsets pad) => ListView(
    physics: const BouncingScrollPhysics(),
    padding: EdgeInsets.fromLTRB(16, 8, 16, pad.bottom + 24),
    children: [
      ...staggerAll([
        SoftCard(
          padding: const EdgeInsets.all(14),
          radius: 22,
          color: UC.soft,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(14)),
                child: const Icon(Icons.bar_chart_rounded, color: Colors.white, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your performance is growing', style: ts(16, w: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(
                      "Here's your update for ${d.span}.",
                      style: ts(13, w: FontWeight.w500, c: UC.muted),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        _grid(d),
        const SizedBox(height: 12),
        GroupedList(children: [for (final r in d.rows) _RowTile(r, onTap: () => _detail(context, r, d))]),
        const SizedBox(height: 12),
        SoftCard(
          padding: const EdgeInsets.all(16),
          radius: 22,
          child: Row(
            children: [
              Icon(Icons.track_changes_rounded, color: UC.primary, size: 34),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Keep it up!', style: ds(19, c: UC.primary)),
                    const SizedBox(height: 3),
                    Text(
                      'Your content, lives and engagement are all moving in the right direction.',
                      style: ts(13, w: FontWeight.w500, c: UC.muted, h: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ]),
    ],
  );

  Widget _grid(_Period d) => Column(
    children: [
      for (var i = 0; i < d.stats.length; i += 2) ...[
        if (i > 0) const SizedBox(height: 10),
        Row(
          children: [
            Expanded(child: _StatTile(d.stats[i])),
            const SizedBox(width: 10),
            Expanded(child: _StatTile(d.stats[i + 1])),
          ],
        ),
      ],
    ],
  );

  void _detail(BuildContext context, _Row r, _Period d) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(r.icon, color: UC.primary, size: 24),
                  const SizedBox(width: 10),
                  Expanded(child: Text(r.title, style: ds(22))),
                ],
              ),
              const SizedBox(height: 6),
              Text(r.value, style: ds(34)),
              Text(
                '${d.span[0].toUpperCase()}${d.span.substring(1)}',
                style: ts(13, w: FontWeight.w600, c: UC.muted),
              ),
              const SizedBox(height: 18),
              SizedBox(height: 150, child: _Bars(r.bars, d.barLabels)),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- Recap ----------

  Widget _recap(BuildContext context, _Period d, EdgeInsets pad) => ListView(
    physics: const BouncingScrollPhysics(),
    padding: EdgeInsets.fromLTRB(16, 8, 16, pad.bottom + 24),
    children: [
      ...staggerAll([
        SoftCard(
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 18),
          radius: 26,
          child: Column(
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(color: UC.soft, shape: BoxShape.circle),
                child: const Icon(Icons.emoji_events_rounded, color: _gold, size: 48),
              ),
              const SizedBox(height: 12),
              Text(
                d.recapTitle,
                style: ts(14, w: FontWeight.w700, c: UC.muted),
              ),
              const SizedBox(height: 4),
              Text(
                d.recapHead,
                textAlign: TextAlign.center,
                style: ds(26, c: UC.primary),
              ),
              const SizedBox(height: 6),
              Text(
                "Here's what ${d.span} looked like on Umigo.",
                textAlign: TextAlign.center,
                style: ts(13.5, w: FontWeight.w500, c: UC.muted),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        for (final s in d.recap) ...[_RecapRow(s, d.compare), const SizedBox(height: 10)],
        const SizedBox(height: 2),
        SoftCard(
          padding: const EdgeInsets.all(16),
          radius: 22,
          color: UC.soft,
          child: Row(
            children: [
              Icon(Icons.rocket_launch_rounded, color: UC.primary, size: 32),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your Umigo journey is growing', style: ts(15.5, w: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(
                      'More people are watching, following and supporting you. Keep creating!',
                      style: ts(13, w: FontWeight.w500, c: UC.muted, h: 1.35),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        PrimaryButton('Share your recap', icon: Icons.ios_share_rounded, onTap: () => _share(context, d)),
      ]),
    ],
  );

  void _share(BuildContext context, _Period d) {
    final lines = [d.recapTitle, for (final s in d.recap) '${s.label}: ${s.value} (${s.delta} ${d.compare})', 'Watch me live on Umigo'];
    Clipboard.setData(ClipboardData(text: lines.join('\n')));
    toast(context, 'Recap copied. Paste it anywhere to share.');
  }

  void _about(BuildContext context) {
    showModalBottomSheet(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('About analytics', style: ds(22)),
              const SizedBox(height: 10),
              Text(
                'Views count every time someone watches your lives, reels or posts. Earnings are gifts, tips, Super Chats, '
                'paid chats and subscriptions after Umigo\'s share, shown in rupees. Numbers update every few minutes.',
                style: ts(14, w: FontWeight.w500, c: UC.muted, h: 1.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _IconBox extends StatelessWidget {
  final IconData icon;
  final Color tint;
  final double size;
  const _IconBox(this.icon, this.tint, {this.size = 44});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: tint.withValues(alpha: .12), borderRadius: BorderRadius.circular(size * .3)),
    child: Icon(icon, color: tint, size: size * .55),
  );
}

class _Delta extends StatelessWidget {
  final String text;
  final String? sub;
  const _Delta(this.text, {this.sub});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(color: UC.greenSoft, borderRadius: BorderRadius.circular(10)),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.arrow_upward_rounded, size: 13, color: UC.greenText),
            const SizedBox(width: 2),
            Text(
              text,
              style: ts(12.5, w: FontWeight.w800, c: UC.greenText),
            ),
          ],
        ),
        if (sub != null)
          Text(
            sub!,
            style: ts(10.5, w: FontWeight.w600, c: UC.greenText),
          ),
      ],
    ),
  );
}

class _StatTile extends StatelessWidget {
  final _Stat s;
  const _StatTile(this.s);
  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.all(12),
    radius: 22,
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _IconBox(s.icon, s.tint, size: 40),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(s.value, style: ds(21)),
              ),
              Text(
                s.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(12, w: FontWeight.w600, c: UC.muted),
              ),
              if (s.delta.isNotEmpty) ...[const SizedBox(height: 6), _Delta(s.delta)],
            ],
          ),
        ),
      ],
    ),
  );
}

class _RowTile extends StatelessWidget {
  final _Row r;
  final VoidCallback onTap;
  const _RowTile(this.r, {required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    scale: .985,
    label: r.title,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          SizedBox(width: 40, height: 36, child: Icon(r.icon, color: UC.primary, size: 23)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(r.title, style: ts(15, w: FontWeight.w700)),
                if (r.sub.isNotEmpty)
                  Text(
                    r.sub,
                    style: ts(11.5, w: FontWeight.w500, c: UC.muted),
                  ),
              ],
            ),
          ),
          Text(r.value, style: ts(15, w: FontWeight.w800)),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Icon(Icons.chevron_right_rounded, color: UC.muted, size: 22),
          ),
        ],
      ),
    ),
  );
}

class _RecapRow extends StatelessWidget {
  final _Stat s;
  final String compare;
  const _RecapRow(this.s, this.compare);
  @override
  Widget build(BuildContext context) => SoftCard(
    padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
    radius: 22,
    child: Row(
      children: [
        _IconBox(s.icon, s.tint, size: 48),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(s.value, style: ds(26)),
              ),
              Text(
                s.label,
                style: ts(13, w: FontWeight.w600, c: UC.muted),
              ),
            ],
          ),
        ),
        _Delta(s.delta, sub: compare),
      ],
    ),
  );
}

/// Simple bar chart: one rounded bar per slot, the latest bar in brand pink.
class _Bars extends StatelessWidget {
  final List<double> values;
  final List<String> labels;
  const _Bars(this.values, this.labels);
  @override
  Widget build(BuildContext context) {
    final max = values.fold<double>(0, (a, b) => b > a ? b : a);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < values.length; i++)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Flexible(
                    child: TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: max == 0 ? 0 : values[i] / max),
                      duration: Duration(milliseconds: 500 + i * 60),
                      curve: Curves.easeOutCubic,
                      builder: (_, f, _) => FractionallySizedBox(
                        heightFactor: f.clamp(.03, 1.0),
                        child: Container(
                          decoration: BoxDecoration(
                            color: i == values.length - 1 ? UC.primary : UC.primary.withValues(alpha: .28),
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    i < labels.length ? labels[i] : '',
                    style: ts(11, w: FontWeight.w600, c: UC.muted),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
