import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/demo_data.dart';
import '../data/social_data.dart';
import '../live/live_session.dart';
import '../screens/buy_coins_screen.dart';
import '../screens/creator_profile_screen.dart' show messageCreator, openCreator;
import '../screens/gift_sheet.dart';
import '../state/app_state.dart';
import '../theme.dart';
import 'common.dart';
import 'gift_icons.dart';
import 'live_widgets.dart' show levelColor;
import 'mod_widgets.dart';
import 'motion.dart';
import 'pay_sheet.dart';

/// The creator behind a live, when we know them (demo hosts and real rooms named `live_<id>`).
Creator? liveCreator(LiveSession s, Host? h) => creatorById(h?.id ?? s.hostIdentity);

/// Opens the 1:1 paid chat with the host, or explains why it is not available.
void openPrivateChat(BuildContext context, LiveSession s, Host? h) {
  final c = liveCreator(s, h);
  if (c == null) {
    toast(context, 'Private chat opens once ${s.hostName} turns it on');
    return;
  }
  messageCreator(context, c);
}

/// Super Chat: a highlighted message that also pays the host.
void showSuperChat(BuildContext context, LiveSession s) {
  final msg = TextEditingController();
  var amount = 50;
  showUmiSheet(
    context,
    (ctx) => StatefulBuilder(
      builder: (ctx, set) => SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Super Chat', style: ds(22)),
            const SizedBox(height: 4),
            Text(
              'Your message is pinned in chat and ${s.hostName} sees it first.',
              style: ts(13, w: FontWeight.w600, c: UC.muted),
            ),
            const SizedBox(height: 14),
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(14)),
              alignment: Alignment.centerLeft,
              child: TextField(
                controller: msg,
                maxLength: 80,
                style: ts(14, w: FontWeight.w600, c: UC.ink),
                decoration: InputDecoration(
                  counterText: '',
                  hintText: 'Add a message (optional)',
                  hintStyle: ts(14, w: FontWeight.w600, c: UC.muted),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final a in const [20, 50, 100, 200, 500]) ChoiceChipX('$a coins', on: amount == a, onTap: () => set(() => amount = a)),
              ],
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              'Send · $amount coins',
              dark: true,
              height: 50,
              onTap: () {
                final t = msg.text.trim();
                // the message is optional
                if (!s.sendTip(TipItem(t.isEmpty ? 'Super Chat' : t, amount))) return toast(ctx, 'Not enough coins');
                Navigator.pop(ctx);
              },
            ),
          ],
        ),
      ),
    ),
  );
}

/// "More" on the video: quick options that do not need the full panel.
void showLiveMore(BuildContext context, LiveSession s, {required bool chatHidden, required VoidCallback toggleChat}) {
  showUmiSheet(
    context,
    (ctx) => Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_moreList(ctx, s, chatHidden: chatHidden, toggleChat: toggleChat, close: true)],
    ),
  );
}

Widget _moreList(BuildContext context, LiveSession s, {required bool chatHidden, required VoidCallback toggleChat, bool close = false}) {
  void act(VoidCallback f) {
    if (close) Navigator.pop(context);
    f();
  }

  Widget row(IconData i, String label, VoidCallback onTap, {Color? color}) => ListTile(
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 4),
    leading: Icon(i, size: 21, color: color ?? UC.ink),
    title: Text(
      label,
      style: ts(14, w: FontWeight.w700, c: color ?? UC.ink),
    ),
    onTap: onTap,
  );

  return Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      row(s.soundOff ? Icons.volume_up_rounded : Icons.volume_off_rounded, s.soundOff ? 'Turn sound on' : 'Mute sound', () => act(s.toggleSound)),
      row(chatHidden ? Icons.chat_rounded : Icons.speaker_notes_off_outlined, chatHidden ? 'Show chat on video' : 'Hide chat on video', () => act(toggleChat)),
      row(Icons.link_rounded, 'Copy live link', () {
        Clipboard.setData(ClipboardData(text: 'Watch ${s.hostName} live on Umigo: https://umigo-app.onrender.com'));
        act(() => toast(context, 'Link copied'));
      }),
      row(Icons.flag_outlined, 'Report this live', () => act(() => showReportSheet(context, s)), color: UC.red),
    ],
  );
}

/// Half-screen panel under the shrunk video: a left rail (public chat, private
/// chat, viewers, gifts, more) and the chosen section on the right.
class ViewerPanel extends StatefulWidget {
  final LiveSession s;
  final Host? host;
  final VoidCallback onClose;
  final bool chatHidden;
  final VoidCallback toggleChat;
  final VoidCallback onSendTip;
  final ValueChanged<Creator> onFanClub;

  /// While typing, the panel drops the wallet strip and extra rows so the input fits above the keyboard.
  final bool keyboardOpen;
  const ViewerPanel({
    super.key,
    this.keyboardOpen = false,
    required this.s,
    required this.host,
    required this.onClose,
    required this.chatHidden,
    required this.toggleChat,
    required this.onSendTip,
    required this.onFanClub,
  });
  @override
  State<ViewerPanel> createState() => _ViewerPanelState();
}

class _ViewerPanelState extends State<ViewerPanel> {
  int tab = 0;
  bool more = false; // the arrow shows Notify / Favorite / Fan Club
  final draft = TextEditingController();

  LiveSession get s => widget.s;

  @override
  void dispose() {
    draft.dispose();
    super.dispose();
  }

  void send() {
    final why = s.sendChat(draft.text);
    if (why != null) toast(context, why);
    if (why == null || why.startsWith('Some words')) draft.clear();
  }

  int get privatePrice => liveCreator(s, widget.host)?.chatPrice ?? 0;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Material(
      color: UC.card,
      child: Column(
        children: [
          // header: collapse, Send tip, Private
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Row(
              children: [
                _circle(
                  more ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                  more ? 'Hide options' : 'More options',
                  () => setState(() => more = !more),
                ),
                const Spacer(),
                _pill(label: 'Send tip', icon: Icons.volunteer_activism_rounded, filled: true, onTap: widget.onSendTip),
                const SizedBox(width: 8),
                _pill(label: 'Private', trailing: privatePrice > 0 ? '$privatePrice coins' : 'free', onTap: () => openPrivateChat(context, s, widget.host)),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: more && !widget.keyboardOpen ? _moreRow() : const SizedBox(width: double.infinity),
          ),
          Divider(height: 1, color: UC.line),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 58,
                  color: UC.surface,
                  // scrolls when the keyboard leaves little room
                  child: SingleChildScrollView(
                    child: Column(
                      children: [
                        _railItem(0, Icons.forum_outlined, Icons.forum_rounded, 'Public chat'),
                        _railItem(1, Icons.lock_outline_rounded, Icons.lock_rounded, 'Private chat'),
                        _railItem(2, Icons.person_outline_rounded, Icons.person_rounded, 'Viewers', badge: fmtK(s.viewers)),
                        _railItem(3, Icons.card_giftcard_outlined, Icons.card_giftcard_rounded, 'Gifts and tips'),
                        _railItem(4, Icons.more_horiz_rounded, Icons.more_horiz_rounded, 'More'),
                      ],
                    ),
                  ),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: KeyedSubtree(key: ValueKey(tab), child: _body()),
                  ),
                ),
              ],
            ),
          ),
          // wallet strip (hidden while the keyboard is up)
          if (!widget.keyboardOpen)
            Container(
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: UC.line)),
              ),
              padding: EdgeInsets.fromLTRB(14, 2, 8, 2 + pad.bottom),
              child: Row(
                children: [
                  const CoinDot(size: 18),
                  const SizedBox(width: 8),
                  Text(
                    fmtIn(AppState.I.coins),
                    style: ts(14, w: FontWeight.w800, c: UC.ink),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    'coins',
                    style: ts(12.5, w: FontWeight.w600, c: UC.muted),
                  ),
                  const Spacer(),
                  TextButton(
                    style: TextButton.styleFrom(minimumSize: const Size(64, 40), tapTargetSize: MaterialTapTargetSize.shrinkWrap),
                    onPressed: () => Navigator.push(context, umiRoute((_) => const BuyCoinsScreen())),
                    child: Text(
                      'Get coins',
                      style: ts(13, w: FontWeight.w800, c: UC.primary),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _body() => switch (tab) {
    0 => _publicChat(),
    1 => _privateChat(),
    2 => _viewers(),
    3 => _gifts(),
    _ => ListView(
      padding: const EdgeInsets.fromLTRB(10, 6, 10, 10),
      children: [
        _moreList(context, s, chatHidden: widget.chatHidden, toggleChat: widget.toggleChat),
        ListTile(
          dense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 4),
          leading: Icon(Icons.logout_rounded, size: 21, color: UC.ink),
          title: Text(
            'Leave live',
            style: ts(14, w: FontWeight.w700, c: UC.ink),
          ),
          onTap: () => Navigator.pop(context),
        ),
      ],
    ),
  };

  // ---------- sections ----------

  Widget _publicChat() {
    final list = s.events.where((e) => e.type != LiveEventType.like && e.type != LiveEventType.mod).toList().reversed.toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 42,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
                  child: TextField(
                    controller: draft,
                    onSubmitted: (_) => send(),
                    textInputAction: TextInputAction.send,
                    enabled: !s.chatMuted,
                    style: ts(13.5, w: FontWeight.w600, c: UC.ink),
                    decoration: InputDecoration(
                      hintText: s.chatMuted ? 'You are muted for now' : 'Public message…',
                      hintStyle: ts(13.5, w: FontWeight.w600, c: UC.muted),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _circle(Icons.send_rounded, 'Send', send, filled: true),
            ],
          ),
        ),
        // shortcut to private chat, like the reference
        if (!widget.keyboardOpen)
          InkWell(
            onTap: () => setState(() => tab = 1),
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 2, 10, 4),
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              decoration: BoxDecoration(color: UC.soft, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, size: 16, color: UC.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Send private messages',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(12.5, w: FontWeight.w700, c: UC.ink),
                    ),
                  ),
                  Text(
                    'Private chat',
                    style: ts(12.5, w: FontWeight.w800, c: UC.primary),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 18, color: UC.primary),
                ],
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 8),
            itemCount: list.length,
            separatorBuilder: (_, _) => Divider(height: 1, indent: 12, color: UC.line),
            itemBuilder: (_, i) => _chatRow(list[i]),
          ),
        ),
      ],
    );
  }

  Widget _chatRow(LiveEvent e) {
    final system = e.type == LiveEventType.system || e.type == LiveEventType.mod || e.type == LiveEventType.join;
    final text = switch (e.type) {
      LiveEventType.gift => 'sent ${giftById(e.giftId).name}${e.qty > 1 ? ' ×${e.qty}' : ''}',
      LiveEventType.tip => 'tipped ${e.qty} · ${e.text}',
      _ => e.text,
    };
    final nameColor = system ? UC.muted : levelColor(e.lv, mine: e.mine);
    // gifts, tips and Super Chats: name on top, the message underneath
    if (e.type == LiveEventType.gift || e.type == LiveEventType.tip) {
      final isGift = e.type == LiveEventType.gift;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Flexible(
                  child: Text(
                    e.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, w: FontWeight.w800, c: nameColor),
                  ),
                ),
                const SizedBox(width: 6),
                if (isGift) GiftIcon(e.giftId, size: 16) else const CoinDot(size: 14),
                const SizedBox(width: 3),
                Text(
                  isGift ? (e.qty > 1 ? '×${e.qty}' : '') : '${e.qty}',
                  style: ts(12, w: FontWeight.w800, c: UC.gold),
                ),
              ],
            ),
            const SizedBox(height: 2),
            Text(
              isGift ? 'sent ${giftById(e.giftId).name}' : e.text,
              style: ts(13, w: FontWeight.w600, c: UC.ink, h: 1.35),
            ),
          ],
        ),
      );
    }
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
      child: Text.rich(
        TextSpan(
          children: [
            if (e.type == LiveEventType.mod)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Icon(Icons.shield_rounded, size: 13, color: UC.muted),
                ),
              ),
            TextSpan(
              text: '${e.name}  ',
              style: ts(13, w: FontWeight.w800, c: nameColor),
            ),
            TextSpan(
              text: text,
              style: ts(13, w: FontWeight.w600, c: system ? UC.muted : UC.ink, h: 1.35),
            ),
            if (e.type == LiveEventType.gift)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(padding: const EdgeInsets.only(left: 4), child: GiftIcon(e.giftId, size: 16)),
              ),
          ],
        ),
      ),
    );
    final tappable = e.type == LiveEventType.chat && !e.mine;
    return tappable
        ? InkWell(
            onTap: () => showReportSheet(context, s, target: e),
            child: row,
          )
        : row;
  }

  Widget _privateChat() {
    final c = liveCreator(s, widget.host);
    final price = c?.chatPrice ?? 0;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
      children: [
        Row(
          children: [
            Avatar(img: widget.host?.img ?? c?.img, name: s.hostName, size: 46),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chat 1:1 with ${s.hostName}',
                    style: ts(15, w: FontWeight.w800, c: UC.ink),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    price > 0 ? 'Unlock once for $price coins. Subscribers chat free.' : 'Free for you. Say hi!',
                    style: ts(12.5, w: FontWeight.w600, c: UC.muted),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        for (final p in const ['Only you and the host see it', 'Send photos, gifts and voice notes', 'Paid chats are read first'])
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Icon(Icons.check_rounded, size: 16, color: UC.green),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    p,
                    style: ts(13, w: FontWeight.w600, c: UC.ink),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 10),
        PrimaryButton('Open private chat', dark: true, height: 48, onTap: () => openPrivateChat(context, s, widget.host)),
      ],
    );
  }

  Widget _viewers() {
    // top fans by coins sent in this live, then everyone else in the room
    final spent = <String, int>{};
    for (final e in s.events) {
      if (e.coins > 0) spent[e.name] = (spent[e.name] ?? 0) + e.coins;
    }
    final names = <String>[
      ...spent.keys.toList()..sort((a, b) => spent[b]!.compareTo(spent[a]!)),
      ...?s.room?.remoteParticipants.values.map((p) => p.name.isEmpty ? p.identity.split('~').first : p.name),
      if (s.room == null) ...botViewers.map((b) => b.$1),
    ];
    final seen = <String>{};
    final list = names.where((n) => n.isNotEmpty && n != s.hostName && seen.add(n)).toList();
    String? img(String n) => botViewers.where((b) => b.$1 == n && b.$3.isNotEmpty).firstOrNull?.$3;
    return ListView(
      padding: const EdgeInsets.fromLTRB(4, 8, 8, 8),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(10, 4, 10, 8),
          child: Text(
            '${fmtK(s.viewers)} watching',
            style: ts(13, w: FontWeight.w800, c: UC.muted),
          ),
        ),
        for (final n in list)
          ListTile(
            dense: true,
            leading: Avatar(img: img(n), name: n, size: 34),
            title: Text(
              n,
              style: ts(13.5, w: FontWeight.w700, c: UC.ink),
            ),
            trailing: spent[n] == null
                ? null
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CoinDot(size: 14),
                      const SizedBox(width: 4),
                      Text(
                        fmtK(spent[n]!),
                        style: ts(12.5, w: FontWeight.w800, c: UC.coinText),
                      ),
                    ],
                  ),
          ),
      ],
    );
  }

  Widget _gifts() {
    final tips = s.setup.tipsOn ? s.setup.tips : const <TipItem>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
      children: [
        if (s.setup.goalOn) ...[_GoalLine(s), const SizedBox(height: 12)],
        GridView.count(
          crossAxisCount: 4,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 6,
          crossAxisSpacing: 6,
          childAspectRatio: .78,
          children: [
            for (final g in gifts)
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () {
                  if (!s.sendGift(g, 1)) toast(context, 'Not enough coins');
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    GiftIcon(g.id, size: 36),
                    const SizedBox(height: 4),
                    Text(
                      g.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(11.5, w: FontWeight.w700, c: UC.ink),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const CoinDot(size: 11),
                        const SizedBox(width: 3),
                        Text(
                          fmtK(g.price),
                          style: ts(11, w: FontWeight.w700, c: UC.muted),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
          ],
        ),
        TextButton(
          onPressed: () => showGiftSheet(context, s),
          child: Text(
            'All gifts',
            style: ts(13, w: FontWeight.w800, c: UC.primary),
          ),
        ),
        if (tips.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 4),
            child: Text(
              'Tip menu',
              style: ts(13, w: FontWeight.w800, c: UC.muted),
            ),
          ),
          for (final t in tips)
            ListTile(
              dense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 4),
              title: Text(
                t.label,
                style: ts(13.5, w: FontWeight.w700, c: UC.ink),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CoinDot(size: 14),
                  const SizedBox(width: 4),
                  Text(
                    '${t.coins}',
                    style: ts(13, w: FontWeight.w800, c: UC.coinText),
                  ),
                ],
              ),
              onTap: () {
                if (!s.sendTip(t)) toast(context, 'Not enough coins');
              },
            ),
        ],
      ],
    );
  }

  // ---------- bits ----------

  Widget _railItem(int i, IconData off, IconData on, String label, {String? badge}) {
    final sel = tab == i;
    return Semantics(
      button: true,
      selected: sel,
      label: label,
      child: InkWell(
        onTap: () => setState(() => tab = i),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: sel ? UC.card : null,
            border: Border(left: BorderSide(color: sel ? UC.primary : Colors.transparent, width: 3)),
          ),
          child: Tooltip(
            message: label,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(sel ? on : off, size: 22, color: sel ? UC.primary : UC.muted),
                if (badge != null)
                  Text(
                    badge,
                    style: ts(10, w: FontWeight.w700, c: UC.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Notify Me · Favorited · Join Fan Club, under the arrow.
  Widget _moreRow() {
    final st = AppState.I;
    final c = liveCreator(s, widget.host);
    final id = c?.id ?? s.hostIdentity;
    final notify = st.notifyHosts.contains(id), fav = st.favHosts.contains(id), fan = c != null && st.isSubscribed(c.id);
    final favCount = (c?.followers ?? 0) + (fav ? 1 : 0);
    Widget item(IconData icon, Color color, String label, String? sub, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            children: [
              Icon(icon, size: 24, color: color),
              const SizedBox(height: 4),
              Text(
                label,
                style: ts(12.5, w: FontWeight.w800, c: UC.ink),
              ),
              if (sub != null)
                Text(
                  sub,
                  style: ts(10.5, w: FontWeight.w600, c: UC.muted),
                ),
            ],
          ),
        ),
      ),
    );
    Widget sep() => Container(width: 1, height: 36, color: UC.line);
    return Container(
      color: UC.surface,
      child: Row(
        children: [
          item(notify ? Icons.notifications_active_rounded : Icons.notifications_off_outlined, notify ? UC.primary : UC.ink, 'Notify Me', null, () {
            st.toggleIn(st.notifyHosts, id);
            toast(context, st.notifyHosts.contains(id) ? 'We\'ll tell you when ${s.hostName} goes live' : 'Live alerts off');
            setState(() {});
          }),
          sep(),
          item(
            fav ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            UC.primary,
            fav ? 'Favorited' : 'Favorite',
            favCount > 0 ? fmtIn(favCount) : null,
            () {
              st.toggleIn(st.favHosts, id);
              setState(() {});
            },
          ),
          sep(),
          item(Icons.diamond_outlined, fan ? UC.primary : UC.ink, fan ? 'Fan Club' : 'Join Fan Club', fan ? 'Member' : null, () {
            if (c == null) return toast(context, 'Fan Club opens when ${s.hostName} sets it up');
            fan ? openCreator(context, c.id) : widget.onFanClub(c);
          }),
        ],
      ),
    );
  }

  Widget _circle(IconData icon, String label, VoidCallback onTap, {bool filled = false}) => Tooltip(
    message: label,
    child: Material(
      color: filled ? UC.primary : UC.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: filled ? 18 : 24, color: filled ? Colors.white : UC.ink),
        ),
      ),
    ),
  );

  Widget _pill({required String label, IconData? icon, String? trailing, bool filled = false, required VoidCallback onTap}) => Material(
    color: filled ? UC.primary : Colors.transparent,
    shape: StadiumBorder(side: filled ? BorderSide.none : const BorderSide(color: UC.accent, width: 1.5)),
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: Container(
        height: 38,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        alignment: Alignment.center,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: ts(13.5, w: FontWeight.w800, c: filled ? Colors.white : UC.ink),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 6),
              Text(
                trailing,
                style: ts(13, w: FontWeight.w800, c: UC.accentText),
              ),
            ],
            if (icon != null) ...[const SizedBox(width: 6), Icon(icon, size: 16, color: filled ? Colors.white : UC.ink)],
          ],
        ),
      ),
    ),
  );
}

/// Goal progress drawn on the panel surface (not on video).
class _GoalLine extends StatelessWidget {
  final LiveSession s;
  const _GoalLine(this.s);
  @override
  Widget build(BuildContext context) {
    final g = s.setup;
    final v = g.goalCoins == 0 ? 0.0 : (s.goalProgress / g.goalCoins).clamp(0.0, 1.0);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(14)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.flag_rounded, size: 15, color: UC.primary),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  g.goalLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ts(13, w: FontWeight.w800, c: UC.ink),
                ),
              ),
              Text(
                '${(v * 100).round()}%',
                style: ts(12.5, w: FontWeight.w800, c: UC.primary),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(9),
            child: LinearProgressIndicator(value: v, minHeight: 6, color: UC.primary, backgroundColor: UC.line),
          ),
          const SizedBox(height: 6),
          Text(
            '${fmtIn(s.goalProgress)} / ${fmtIn(g.goalCoins)} coins',
            style: ts(11.5, w: FontWeight.w700, c: UC.muted),
          ),
        ],
      ),
    );
  }
}
