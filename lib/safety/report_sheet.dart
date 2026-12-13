import 'package:material_ui/material_ui.dart';

import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/mod_widgets.dart' show reportReasons;
import 'safety_api.dart';

/// One report + block sheet for anything people post: profiles, reels, posts,
/// chat messages. Reports reach the moderation queue on the server; blocking
/// hides that person everywhere on this phone at once.
Future<void> showContentReport(
  BuildContext context, {
  required String kind,
  required String userId,
  required String userName,
  String targetId = '',
  String text = '',
  VoidCallback? onBlocked,
}) => showModalBottomSheet(
  context: context,
  backgroundColor: UC.card,
  isScrollControlled: true,
  shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(32))),
  builder: (c) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: UC.line, borderRadius: BorderRadius.circular(9)),
            ),
          ),
          const SizedBox(height: 14),
          Text('Report ${kind == 'user' ? userName : 'this $kind'}', style: ds(23)),
          const SizedBox(height: 4),
          Text(
            'Our team reviews every report within 24 hours. $userName will not know who reported.',
            style: ts(13, w: FontWeight.w600, c: UC.muted, h: 1.4),
          ),
          if (text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('"$text"', maxLines: 2, overflow: TextOverflow.ellipsis, style: ts(13, w: FontWeight.w600, c: UC.muted)),
            ),
          const SizedBox(height: 6),
          for (final r in reportReasons)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(r, style: ts(14.5, w: FontWeight.w700)),
              trailing: Icon(Icons.chevron_right_rounded, color: UC.muted),
              onTap: () {
                Navigator.pop(c);
                SafetyApi.report(kind: kind, targetId: targetId.isEmpty ? userId : targetId, targetName: userName, reason: r, text: text);
                toast(context, 'Thanks. Our team will review this within 24 hours.');
              },
            ),
          if (userId.isNotEmpty && userId != AppState.I.userId) ...[
            Divider(color: UC.line, height: 18),
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(Icons.block_rounded, color: UC.red),
              title: Text(
                AppState.I.isBlocked(userId) ? 'Unblock $userName' : 'Block $userName',
                style: ts(14.5, w: FontWeight.w800, c: UC.red),
              ),
              subtitle: Text('You won’t see their lives, posts, reels or messages', style: ts(12, w: FontWeight.w600, c: UC.muted)),
              onTap: () {
                Navigator.pop(c);
                blockToggle(context, userId, userName, onBlocked: onBlocked);
              },
            ),
          ],
        ],
      ),
    ),
  ),
);

void blockToggle(BuildContext context, String userId, String userName, {VoidCallback? onBlocked}) {
  final st = AppState.I;
  if (st.isBlocked(userId)) {
    st.unblock(userId);
    toast(context, '$userName is unblocked');
    return;
  }
  st.block(userId, userName);
  toast(context, '$userName is blocked');
  onBlocked?.call();
}
