import 'package:material_ui/material_ui.dart';

import '../billing/coin_store.dart';
import '../data/demo_data.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

class BuyCoinsScreen extends StatefulWidget {
  const BuyCoinsScreen({super.key});
  @override
  State<BuyCoinsScreen> createState() => _BuyCoinsScreenState();
}

class _BuyCoinsScreenState extends State<BuyCoinsScreen> {
  int pick = 3;
  int? added;
  CoinStore get store => CoinStore.I;

  @override
  void initState() {
    super.initState();
    store.lastCredited.addListener(_credited);
    if (CoinStore.supported && store.products.isEmpty) store.init().then((_) => store.load());
  }

  @override
  void dispose() {
    store.lastCredited.removeListener(_credited);
    super.dispose();
  }

  void _credited() {
    if (mounted && store.lastCredited.value != null) setState(() => added = store.lastCredited.value);
  }

  String _price(CoinPack p) => CoinStore.supported ? (store.priceOf(p) ?? '…') : '₹${fmtIn(p.price)}';

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final p = coinPacks[pick];
    return Scaffold(
      body: AuroraBg(
        child: ListenableBuilder(
          listenable: Listenable.merge([AppState.I, CoinStore.I]),
          builder: (context, _) => Column(
            children: [
              SizedBox(height: pad.top),
              TopBar('Buy coins', actions: [CoinPill(AppState.I.coins, plus: false)]),
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  children: [
                    GridView.count(
                      crossAxisCount: 3,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      mainAxisSpacing: 10,
                      crossAxisSpacing: 10,
                      childAspectRatio: .82,
                      children: [for (var i = 0; i < coinPacks.length; i++) _pack(i)],
                    ),
                    const SizedBox(height: 12),
                    if (CoinStore.supported)
                      Text(
                        Theme.of(context).platform == TargetPlatform.iOS
                            ? 'Paid with your Apple Account.'
                            : 'Paid with Google Play.',
                        style: ts(12.5, w: FontWeight.w700, c: UC.muted),
                      )
                    else
                      Text('Web preview: top-ups here are demo coins only.', style: ts(12.5, w: FontWeight.w700, c: UC.muted)),
                    if (store.error != null) ...[
                      const SizedBox(height: 6),
                      Text(store.error!, style: ts(12.5, w: FontWeight.w700, c: UC.red)),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      "Coins are for gifts only and can't be refunded or cashed out.",
                      style: ts(11.5, w: FontWeight.w600, c: UC.muted),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: EdgeInsets.fromLTRB(12, 6, 12, pad.bottom + 14),
                child: added != null
                    ? Column(
                        children: [
                          Text(
                            "+${fmtIn(added!)} coins! New balance ${fmtIn(AppState.I.coins)}. Go make someone's day.",
                            textAlign: TextAlign.center,
                            style: ts(13.5, w: FontWeight.w800, c: UC.greenText),
                          ),
                          const SizedBox(height: 8),
                          PrimaryButton('Done', onTap: () => Navigator.pop(context)),
                        ],
                      )
                    : PrimaryButton(
                        'Buy ${fmtIn(p.coins + p.bonus)} coins · ${_price(p)}',
                        onTap: () {
                          if (CoinStore.supported) {
                            if (store.priceOf(p) == null) {
                              toast(context, store.error ?? 'Loading prices from the store…');
                              store.load();
                              return;
                            }
                            store.buy(p);
                          } else {
                            AppState.I.addCoins(p.coins + p.bonus);
                            setState(() => added = p.coins + p.bonus);
                          }
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _pack(int i) {
    final p = coinPacks[i];
    final on = i == pick;
    return Pressable(
      onTap: () => setState(() {
        pick = i;
        added = null;
      }),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        decoration: softBox(24, on ? UC.soft : UC.card).copyWith(border: Border.all(color: on ? UC.primary : UC.card, width: 2)),
        child: Stack(
          children: [
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CoinDot(size: 22 + i * 3.0),
                  const SizedBox(height: 6),
                  Text(fmtIn(p.coins), style: ts(16, w: FontWeight.w800)),
                  if (p.bonus > 0)
                    Text(
                      '+${fmtIn(p.bonus)} bonus',
                      style: ts(11, w: FontWeight.w800, c: UC.greenText),
                    ),
                  const SizedBox(height: 4),
                  Text(
                    _price(p),
                    style: ts(13, w: FontWeight.w800, c: UC.deep),
                  ),
                ],
              ),
            ),
            if (p.tag != null)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: const BoxDecoration(
                      color: UC.primary,
                      borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
                    ),
                    child: Text(
                      p.tag!,
                      style: ts(9, w: FontWeight.w800, c: Colors.white),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
