import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart' show fmtIn;
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Someone who pays the monthly subscription to my profile.
class Subscriber {
  final String name, handle, img;

  /// Months in a row they have been subscribed.
  final int months;

  /// Days until it renews; 0 = cancelled, runs out at the end of the month.
  final int renewsIn;
  const Subscriber(this.name, this.handle, this.img, this.months, this.renewsIn);
  bool get active => renewsIn > 0;
}

/// Demo list until the backend keeps real subscriptions.
const demoSubscribers = <Subscriber>[
  Subscriber('Meera', 'meera.sings', 'assets/img/meera.jpg', 7, 12),
  Subscriber('Rahul_K', 'rahul_k', 'assets/img/rahul.jpg', 5, 4),
  Subscriber('Sana', 'sana.vibes', 'assets/img/sana.jpg', 4, 21),
  Subscriber('Ananya', 'ananya.a', 'assets/img/ananya_av.jpg', 3, 9),
  Subscriber('Dev', 'dev_plays', 'assets/img/dev_av.jpg', 2, 17),
  Subscriber('Zara', 'zara.z', 'assets/img/zara.jpg', 2, 0),
  Subscriber('Kabir', 'kabir.k', 'assets/img/kabir.jpg', 1, 26),
  Subscriber('Priya', 'priya.music', 'assets/img/priya.jpg', 1, 28),
  Subscriber('arjun_07', 'arjun_07', '', 1, 14),
  Subscriber('Nisha', 'nisha19', '', 1, 0),
  Subscriber('Ishaan', 'ishaan.6', '', 1, 23),
];

class SubscribersScreen extends StatefulWidget {
  const SubscribersScreen({super.key});
  @override
  State<SubscribersScreen> createState() => _SubscribersScreenState();
}

class _SubscribersScreenState extends State<SubscribersScreen> {
  String filter = 'All';
  String q = '';

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final price = AppState.I.mySubPrice;
    final active = demoSubscribers.where((s) => s.active).length;
    final list = demoSubscribers.where((s) {
      if (filter == 'Active' && !s.active) return false;
      if (filter == 'Ending' && s.active) return false;
      if (filter == 'Loyal' && s.months < 3) return false;
      final k = q.trim().toLowerCase();
      return k.isEmpty || s.name.toLowerCase().contains(k) || s.handle.contains(k);
    }).toList();
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          SizedBox(height: pad.top),
          const TopBar('Subscribers'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(child: _sum('Subscribers', '$active', 'active now')),
                const SizedBox(width: 8),
                Expanded(child: _sum('Each month', fmtIn(active * price), 'coins at $price/mo', coin: true)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, color: UC.muted, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      onChanged: (v) => setState(() => q = v),
                      style: ts(14.5, w: FontWeight.w600),
                      decoration: InputDecoration(
                        hintText: 'Search subscribers',
                        hintStyle: ts(14.5, w: FontWeight.w500, c: UC.muted),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(
            height: 60,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              children: [
                for (final f in const ['All', 'Active', 'Loyal', 'Ending'])
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChipX(f, on: f == filter, onTap: () => setState(() => filter = f)),
                  ),
              ],
            ),
          ),
          Expanded(
            child: list.isEmpty
                ? Center(
                    child: Text(
                      'No subscribers here yet.',
                      style: ts(14, w: FontWeight.w700, c: UC.muted),
                    ),
                  )
                : ListView.separated(
                    padding: EdgeInsets.fromLTRB(12, 4, 12, pad.bottom + 16),
                    itemCount: list.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (_, i) => _row(list[i], price),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _sum(String label, String value, String sub, {bool coin = false}) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: softBox(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: ts(12.5, w: FontWeight.w600, c: UC.muted),
        ),
        const SizedBox(height: 2),
        Row(
          children: [
            if (coin) ...[const CoinDot(size: 18), const SizedBox(width: 5)],
            Text(value, style: ds(22)),
          ],
        ),
        Text(
          sub,
          style: ts(11.5, w: FontWeight.w500, c: UC.muted),
        ),
      ],
    ),
  );

  Widget _row(Subscriber s, int price) => Container(
    padding: const EdgeInsets.fromLTRB(12, 10, 14, 10),
    decoration: softBox(18),
    child: Row(
      children: [
        Avatar(img: s.img.isEmpty ? null : s.img, name: s.name, size: 46),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      s.name,
                      overflow: TextOverflow.ellipsis,
                      style: ts(15, w: FontWeight.w800),
                    ),
                  ),
                  const SizedBox(width: 6),
                  if (s.months >= 3) const Icon(Icons.workspace_premium_rounded, color: UC.gold, size: 16),
                ],
              ),
              Text(
                '@${s.handle} · ${s.months == 1 ? 'new this month' : '${s.months} months'}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(12.5, w: FontWeight.w500, c: UC.muted),
              ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinDot(size: 13),
                const SizedBox(width: 3),
                Text(
                  '$price',
                  style: ts(13.5, w: FontWeight.w800, c: UC.coinText),
                ),
              ],
            ),
            Text(
              s.active ? 'renews in ${s.renewsIn}d' : 'ends this month',
              style: ts(11.5, w: FontWeight.w600, c: s.active ? UC.greenText : UC.muted),
            ),
          ],
        ),
      ],
    ),
  );
}
