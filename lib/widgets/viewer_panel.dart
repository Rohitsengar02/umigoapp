import 'package:flutter/services.dart';
import 'package:livekit_client/livekit_client.dart' show RemoteParticipant;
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
import 'person_card.dart';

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
    required this.onFanClub,
  });
  @override
  State<ViewerPanel> createState() => _ViewerPanelState();
}

class _ViewerPanelState extends State<ViewerPanel> {
  int tab = 0;
  final draft = TextEditingController();
  final draftFocus = FocusNode();

  LiveSession get s => widget.s;

  @override
  void dispose() {
    draft.dispose();
    draftFocus.dispose();
    super.dispose();
  }

  void send() {
    final why = s.sendChat(draft.text);
    if (why != null) toast(context, why);
    if (why == null || why.startsWith('Some words')) draft.clear();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Material(
      color: UC.card,
      child: Column(
        children: [
          _header(),
          Divider(height: 1, color: UC.line),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  width: 50,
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
          padding: const EdgeInsets.fromLTRB(10, 8, 10, 4),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  alignment: Alignment.centerLeft,
                  decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
                  child: TextField(
                    controller: draft,
                    focusNode: draftFocus,
                    onSubmitted: (_) => send(),
                    textInputAction: TextInputAction.send,
                    enabled: !s.chatMuted,
                    style: ts(13, w: FontWeight.w600, c: UC.ink),
                    decoration: InputDecoration(
                      hintText: s.chatMuted ? 'You are muted for now' : 'Public message…',
                      hintStyle: ts(13, w: FontWeight.w600, c: UC.muted),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _circle(Icons.send_rounded, 'Send', send, filled: true, size: 36),
            ],
          ),
        ),
        // shortcut to private chat, like the reference
        if (!widget.keyboardOpen)
          InkWell(
            onTap: () => setState(() => tab = 1),
            child: Container(
              margin: const EdgeInsets.fromLTRB(10, 1, 10, 2),
              padding: const EdgeInsets.fromLTRB(10, 5, 6, 5),
              decoration: BoxDecoration(color: UC.soft, borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  Icon(Icons.lock_rounded, size: 14, color: UC.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Send private messages',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: ts(11.5, w: FontWeight.w700, c: UC.ink),
                    ),
                  ),
                  Text(
                    'Private chat',
                    style: ts(11.5, w: FontWeight.w800, c: UC.primary),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: UC.primary),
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
        padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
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
                    style: ts(12, w: FontWeight.w800, c: nameColor),
                  ),
                ),
                const SizedBox(width: 6),
                if (isGift) GiftIcon(e.giftId, size: 14) else const CoinDot(size: 12),
                const SizedBox(width: 3),
                Text(
                  isGift ? (e.qty > 1 ? '×${e.qty}' : '') : '${e.qty}',
                  style: ts(11.5, w: FontWeight.w800, c: UC.coinText),
                ),
              ],
            ),
            const SizedBox(height: 1),
            Text(
              isGift ? 'sent ${giftById(e.giftId).name}' : e.text,
              style: ts(12, w: FontWeight.w600, c: UC.ink, h: 1.3),
            ),
          ],
        ),
      );
    }
    final row = Padding(
      padding: const EdgeInsets.fromLTRB(12, 6, 12, 6),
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
              style: ts(12, w: FontWeight.w800, c: nameColor),
            ),
            TextSpan(
              text: text,
              style: ts(12, w: FontWeight.w600, c: system ? UC.muted : UC.ink, h: 1.3),
            ),
            if (e.type == LiveEventType.gift)
              WidgetSpan(
                alignment: PlaceholderAlignment.middle,
                child: Padding(padding: const EdgeInsets.only(left: 4), child: GiftIcon(e.giftId, size: 14)),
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

  /// Everyone here: top fans by coins sent in this live, then the rest of the room.
  List<LivePerson> _people() {
    final all = <String, LivePerson>{};
    LivePerson add(String id, String name, {int lv = 1, String? img}) => all.putIfAbsent(
      LiveSession.userKey(id.isEmpty ? name.toLowerCase() : id),
      () => LivePerson(id.isEmpty ? name.toLowerCase() : id, name, lv: lv, img: img),
    );
    if (s.room == null) {
      for (final (name, lv, img) in botViewers) {
        add(name.toLowerCase(), name, lv: lv, img: img.isEmpty ? null : img);
      }
    }
    for (final p in s.room?.remoteParticipants.values ?? const <RemoteParticipant>[]) {
      if (p.identity == guardIdentity) continue;
      final id = p.identity.split('~').first;
      add(p.identity, p.name.isEmpty ? id : p.name);
    }
    final me = LiveSession.userKey(s.myIdentity);
    for (final e in s.events) {
      final person = e.type == LiveEventType.system || e.type == LiveEventType.mod ? null : all[LiveSession.userKey(e.senderId)];
      if (person == null) continue;
      person.lv = e.lv;
      person.coins += e.coins;
    }
    return all.values.where((p) => LiveSession.userKey(p.id) != me && LiveSession.userKey(p.id) != s.hostIdentity && p.name.isNotEmpty).toList()
      ..sort((a, b) => b.coins.compareTo(a.coins));
  }

  Widget _viewers() {
    final list = _people();
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(4, 6, 8, 8),
      itemCount: list.length + 1,
      itemBuilder: (_, i) {
        if (i == 0) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
            child: Text(
              list.isEmpty ? 'Nobody else is here yet' : '${fmtK(s.viewers)} watching · tap someone to gift coins',
              style: ts(11.5, w: FontWeight.w700, c: UC.muted),
            ),
          );
        }
        final p = list[i - 1];
        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _openPerson(p),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              children: [
                SizedBox(width: 26, child: i <= 3 && p.coins > 0 ? RankFlag(i) : null),
                const SizedBox(width: 6),
                Avatar(img: p.img, name: p.name, size: 30),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: ts(13, w: FontWeight.w700, c: levelColor(p.lv)),
                  ),
                ),
                if (p.coins > 0) ...[
                  const CoinDot(size: 13),
                  const SizedBox(width: 4),
                  Text(
                    fmtK(p.coins),
                    style: ts(12, w: FontWeight.w800, c: UC.coinText),
                  ),
                  const SizedBox(width: 10),
                ],
                const GiftIcon('giftbox', size: 20),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _openPerson(LivePerson p) async {
    final reply = await showPersonCard(context, s, p);
    if (reply != true || !mounted) return;
    setState(() => tab = 0);
    draft
      ..text = '@${p.name} '
      ..selection = TextSelection.collapsed(offset: draft.text.length);
    draftFocus.requestFocus();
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
          height: 48,
          decoration: BoxDecoration(
            color: sel ? UC.card : null,
            border: Border(left: BorderSide(color: sel ? UC.primary : Colors.transparent, width: 3)),
          ),
          child: Tooltip(
            message: label,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(sel ? on : off, size: 20, color: sel ? UC.primary : UC.muted),
                if (badge != null)
                  Text(
                    badge,
                    style: ts(9.5, w: FontWeight.w700, c: UC.muted),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// One slim row: close, then Notify Me · Favorite · Join Fan Club.
  Widget _header() {
    final st = AppState.I;
    final c = liveCreator(s, widget.host);
    final id = c?.id ?? s.hostIdentity;
    final notify = st.notifyHosts.contains(id), fav = st.favHosts.contains(id), fan = c != null && st.isSubscribed(c.id);
    final favCount = (c?.followers ?? 0) + (fav ? 1 : 0);
    Widget item(Widget icon, String label, VoidCallback onTap) => Expanded(
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 48,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(height: 24, child: Center(child: icon)),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(10.5, w: FontWeight.w700, c: UC.ink),
              ),
            ],
          ),
        ),
      ),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 2, 4, 0),
      child: Row(
        children: [
          _circle(Icons.keyboard_arrow_down_rounded, 'Close panel', widget.onClose, size: 34),
          item(
            Icon(notify ? Icons.notifications_active_rounded : Icons.notifications_off_outlined, size: 18, color: notify ? UC.primary : UC.ink),
            'Notify Me',
            () {
              st.toggleIn(st.notifyHosts, id);
              toast(context, st.notifyHosts.contains(id) ? 'We\'ll tell you when ${s.hostName} goes live' : 'Live alerts off');
              setState(() {});
            },
          ),
          item(
            Icon(fav ? Icons.favorite_rounded : Icons.favorite_border_rounded, size: 18, color: UC.primary),
            '${fav ? 'Favorited' : 'Favorite'}${favCount > 0 ? ' ${fmtK(favCount)}' : ''}',
            () {
              st.toggleIn(st.favHosts, id);
              setState(() {});
            },
          ),
          item(const GiftIcon('starcrown', size: 24), fan ? 'Fan Club member' : 'Join Fan Club', () {
            if (c == null) return toast(context, 'Fan Club opens when ${s.hostName} sets it up');
            fan ? openCreator(context, c.id) : widget.onFanClub(c);
          }),
        ],
      ),
    );
  }

  Widget _circle(IconData icon, String label, VoidCallback onTap, {bool filled = false, double size = 40}) => Tooltip(
    message: label,
    child: Material(
      color: filled ? UC.primary : UC.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: size,
          height: size,
          child: Icon(icon, size: filled ? 17 : 21, color: filled ? Colors.white : UC.ink),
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
