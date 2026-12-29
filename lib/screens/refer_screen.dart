import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/demo_data.dart' show fmtIn;
import '../data/referral.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/mascot.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';

/// The "Refer your friend" button on my profile.
class ReferCard extends StatelessWidget {
  final VoidCallback onTap;
  const ReferCard({super.key, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Refer your friend and earn coins',
    scale: .98,
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
      decoration: softBox(18),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(color: UC.primary.withValues(alpha: .12), borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.card_giftcard_rounded, color: UC.primary, size: 21),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Refer your friend', style: ts(15, w: FontWeight.w800)),
                Text(
                  'Earn coins when they join',
                  style: ts(12.5, w: FontWeight.w500, c: UC.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: UC.accentSoft, borderRadius: BorderRadius.circular(10)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const CoinDot(size: 14),
                const SizedBox(width: 4),
                Text(
                  '+$kReferrerCoins',
                  style: ts(12, w: FontWeight.w800, c: UC.coinText),
                ),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: UC.muted, size: 22),
        ],
      ),
    ),
  );
}

/// Refer & earn: my code, share buttons, what I earned and who joined.
class ReferScreen extends StatefulWidget {
  const ReferScreen({super.key});
  @override
  State<ReferScreen> createState() => _ReferScreenState();
}

class _ReferScreenState extends State<ReferScreen> {
  bool copied = false;
  Timer? _t;

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void dispose() {
    _t?.cancel();
    super.dispose();
  }

  Future<void> _sync({bool pulled = false}) async {
    final n = await Referral.sync();
    if (!mounted) return;
    if (n != null && n > 0) {
      toast(context, '$n new ${n == 1 ? 'friend' : 'friends'} joined. +${n * kReferrerCoins} coins!');
    } else if (n == null && pulled) {
      toast(context, 'Could not check for new friends. Try again soon.');
    }
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: Referral.myCode));
    HapticFeedback.lightImpact();
    setState(() => copied = true);
    _t?.cancel();
    _t = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => copied = false);
    });
  }

  void _copyMessage() {
    Clipboard.setData(ClipboardData(text: Referral.message));
    toast(context, 'Invite copied. Paste it to your friend.');
  }

  /// The phone's own share sheet; browsers without one get the invite copied instead.
  Future<void> _share(BuildContext button) async {
    final box = button.findRenderObject() as RenderBox?;
    try {
      await SharePlus.instance.share(
        ShareParams(
          text: Referral.message,
          mailToFallbackEnabled: false,
          sharePositionOrigin: box == null ? null : box.localToGlobal(Offset.zero) & box.size, // iPad needs it
        ),
      );
    } catch (_) {
      if (mounted) _copyMessage();
    }
  }

  Future<void> _whatsapp() async {
    final ok = await launchUrl(Uri.https('wa.me', '/', {'text': Referral.message}), mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!ok && mounted) _copyMessage();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: AuroraBg(
        child: ListenableBuilder(
          listenable: AppState.I,
          builder: (context, _) {
            final friends = AppState.I.referredFriends;
            return Column(
              children: [
                SizedBox(height: pad.top),
                const TopBar('Refer a friend'),
                Expanded(
                  child: RefreshIndicator(
                    color: UC.primary,
                    onRefresh: () => _sync(pulled: true),
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                      children: staggerAll([
                        const Center(child: Mascot(mood: 'love', size: 118)),
                        const SizedBox(height: 12),
                        Text(
                          'Invite a friend,\nyou both earn coins',
                          textAlign: TextAlign.center,
                          style: ds(28, c: UC.ink),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(child: _reward('You get', kReferrerCoins)),
                            const SizedBox(width: 10),
                            Expanded(child: _reward('Your friend gets', kFriendCoins)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _codeCard(),
                        const SizedBox(height: 22),
                        Text('How it works', style: ds(19, c: UC.ink)),
                        const SizedBox(height: 10),
                        _step(1, 'Share your code', 'Send it on WhatsApp or any other app.'),
                        _step(2, 'Your friend signs up', 'They enter the code in the last sign-up step.'),
                        _step(3, 'Coins for both', 'Yours arrive the next time you open Umigo.'),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: Text('Friends joined', style: ds(19, c: UC.ink)),
                            ),
                            if (friends.isNotEmpty) ...[
                              Text(
                                '${friends.length} · ',
                                style: ts(14, w: FontWeight.w700, c: UC.muted),
                              ),
                              const CoinDot(size: 16),
                              const SizedBox(width: 4),
                              Text(
                                '${fmtIn(friends.length * kReferrerCoins)} earned',
                                style: ts(14, w: FontWeight.w800, c: UC.coinText),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 10),
                        if (friends.isEmpty) _empty() else _friends(friends),
                        const SizedBox(height: 14),
                        Text(
                          'You can earn for up to $kReferralMax friends. Each friend counts once, with a new account.',
                          textAlign: TextAlign.center,
                          style: ts(12, w: FontWeight.w500, c: UC.muted, h: 1.4),
                        ),
                      ], stepMs: 35),
                    ),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, pad.bottom + 14),
                  child: Row(
                    children: [
                      Pressable(
                        label: 'Share on WhatsApp',
                        onTap: _whatsapp,
                        child: Container(
                          height: 54,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: UC.card,
                            borderRadius: BorderRadius.circular(99),
                            border: Border.all(color: UC.line, width: 1.4),
                          ),
                          child: Text(
                            'WhatsApp',
                            style: ts(15, w: FontWeight.w800, c: UC.ink),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Builder(
                          builder: (b) => PrimaryButton('Invite friends', height: 54, icon: Icons.ios_share_rounded, onTap: () => _share(b)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _reward(String who, int coins) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    decoration: softBox(18),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          who,
          style: ts(12.5, w: FontWeight.w600, c: UC.muted),
        ),
        const SizedBox(height: 4),
        Row(
          children: [
            const CoinDot(size: 20),
            const SizedBox(width: 6),
            Text('$coins', style: ds(22, c: UC.coinText)),
          ],
        ),
      ],
    ),
  );

  Widget _codeCard() => Container(
    padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
    decoration: softBox(18),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Your invite code',
                style: ts(12.5, w: FontWeight.w600, c: UC.muted),
              ),
              const SizedBox(height: 4),
              Text(
                Referral.myCode,
                style: ts(21, w: FontWeight.w800, c: UC.ink, ls: 2),
              ),
            ],
          ),
        ),
        Pressable(
          label: 'Copy invite code',
          onTap: _copy,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            height: 44,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(color: copied ? UC.greenSoft : UC.surface, borderRadius: BorderRadius.circular(99)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(copied ? Icons.check_rounded : Icons.copy_rounded, size: 17, color: copied ? UC.greenText : UC.ink),
                const SizedBox(width: 6),
                Text(
                  copied ? 'Copied' : 'Copy',
                  style: ts(14, w: FontWeight.w800, c: copied ? UC.greenText : UC.ink),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );

  Widget _step(int n, String title, String sub) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        Container(
          width: 34,
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: UC.soft, shape: BoxShape.circle),
          child: Text(
            '$n',
            style: ts(14, w: FontWeight.w800, c: UC.primary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: ts(14.5, w: FontWeight.w800, c: UC.ink),
              ),
              Text(
                sub,
                style: ts(12.5, w: FontWeight.w500, c: UC.muted),
              ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _empty() => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(18),
    decoration: softBox(18),
    child: Text(
      'No one yet. Friends who join with your code show up here.',
      textAlign: TextAlign.center,
      style: ts(13.5, w: FontWeight.w600, c: UC.muted, h: 1.4),
    ),
  );

  Widget _friends(List<ReferredFriend> list) => Container(
    decoration: softBox(18),
    padding: const EdgeInsets.symmetric(vertical: 4),
    child: Column(
      children: [
        for (final (i, f) in list.indexed) ...[
          if (i > 0) const Divider(height: 1, indent: 66),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              children: [
                Avatar(name: f.name, size: 40),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        f.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: ts(14.5, w: FontWeight.w800, c: UC.ink),
                      ),
                      Text(
                        _when(f.at),
                        style: ts(12.5, w: FontWeight.w500, c: UC.muted),
                      ),
                    ],
                  ),
                ),
                const CoinDot(size: 16),
                const SizedBox(width: 4),
                Text(
                  '+$kReferrerCoins',
                  style: ts(14, w: FontWeight.w800, c: UC.coinText),
                ),
              ],
            ),
          ),
        ],
      ],
    ),
  );

  static String _when(int at) {
    final d = DateTime.fromMillisecondsSinceEpoch(at);
    const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return 'Joined ${d.day} ${m[d.month - 1]} ${d.year}';
  }
}
