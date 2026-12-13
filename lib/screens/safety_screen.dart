import 'package:material_ui/material_ui.dart';

import '../safety/legal.dart';
import '../safety/safety_api.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/ui.dart';

/// Profile > Privacy & safety: legal pages, support, blocked people and
/// account deletion (required by both stores).
class SafetyScreen extends StatelessWidget {
  const SafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      body: AuroraBg(
        child: ListenableBuilder(
          listenable: AppState.I,
          builder: (context, _) => ListView(
            padding: EdgeInsets.only(bottom: pad.bottom + 24),
            children: [
              const LargeTitle('Privacy & safety'),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GroupedList(
                      children: [
                        GroupedRow(
                          icon: Icons.block_rounded,
                          tint: UC.deep,
                          title: 'Blocked people',
                          meta: '${AppState.I.blocked.length}',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BlockedScreen())),
                        ),
                        GroupedRow(
                          icon: Icons.groups_rounded,
                          tint: UC.primary,
                          title: 'Community guidelines',
                          onTap: () => openLink(context, Legal.guidelines),
                        ),
                        GroupedRow(
                          icon: Icons.child_care_rounded,
                          tint: const Color(0xFF0E9C9B),
                          title: 'Child safety',
                          onTap: () => openLink(context, Legal.childSafety),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GroupedList(
                      children: [
                        GroupedRow(
                          icon: Icons.privacy_tip_rounded,
                          tint: const Color(0xFF3B6FE0),
                          title: 'Privacy policy',
                          onTap: () => openLink(context, Legal.privacy),
                        ),
                        GroupedRow(
                          icon: Icons.description_rounded,
                          tint: UC.deep,
                          title: 'Terms of use',
                          onTap: () => openLink(context, Legal.terms),
                        ),
                        GroupedRow(
                          icon: Icons.support_agent_rounded,
                          tint: UC.green,
                          title: 'Help & support',
                          meta: kSupportEmail,
                          onTap: () => openLink(context, Legal.support),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    GroupedList(
                      children: [
                        GroupedRow(
                          icon: Icons.delete_forever_rounded,
                          tint: UC.red,
                          title: 'Delete account',
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DeleteAccountScreen())),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BlockedScreen extends StatelessWidget {
  const BlockedScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: AuroraBg(
      child: ListenableBuilder(
        listenable: AppState.I,
        builder: (context, _) {
          final list = AppState.I.blocked.entries.toList();
          return ListView(
            padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
            children: [
              const LargeTitle('Blocked people'),
              if (list.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(
                    'You haven’t blocked anyone. Block someone from their profile, a reel, a post or a chat message.',
                    textAlign: TextAlign.center,
                    style: ts(15, w: FontWeight.w500, c: UC.muted, h: 1.5),
                  ),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                  child: GroupedList(
                    children: [
                      for (final e in list)
                        ListTile(
                          title: Text(e.value, style: ts(15, w: FontWeight.w800)),
                          trailing: TextButton(
                            onPressed: () {
                              AppState.I.unblock(e.key);
                              toast(context, '${e.value} is unblocked');
                            },
                            child: Text('Unblock', style: ts(13.5, w: FontWeight.w800, c: UC.primary)),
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

class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({super.key});
  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  bool sure = false;
  bool busy = false;

  Future<void> _delete() async {
    setState(() => busy = true);
    final reached = await SafetyApi.deleteAccount();
    await AppState.I.wipeLocalAccount();
    if (!mounted) return;
    toast(context, reached ? 'Your account was deleted' : 'Deleted from this phone. We’ll finish on our server as soon as you’re online.');
    Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final st = AppState.I;
    Widget point(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 7, right: 10),
            child: Container(width: 6, height: 6, decoration: BoxDecoration(color: UC.red, shape: BoxShape.circle)),
          ),
          Expanded(child: Text(t, style: ts(14.5, w: FontWeight.w600, h: 1.45))),
        ],
      ),
    );
    return Scaffold(
      body: AuroraBg(
        child: ListView(
          padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 24),
          children: [
            const LargeTitle('Delete account'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('This permanently deletes @${st.username} and cannot be undone. We delete:', style: ts(15, w: FontWeight.w700, h: 1.45)),
                  const SizedBox(height: 12),
                  point('Your profile, photo, bio and username'),
                  point('Your posts, reels, follows, favourites and watch history'),
                  point('Your coins (${st.coins}) and diamonds (${st.diamonds}). Unused coins are not refunded; request a refund from Apple or Google if you are eligible.'),
                  point('Your chats, blocks and settings'),
                  const SizedBox(height: 6),
                  Text(
                    'We keep payment records required by tax law (up to 8 years) and reports about safety violations (up to 1 year), without your profile. Lives are never recorded.',
                    style: ts(13, w: FontWeight.w600, c: UC.muted, h: 1.45),
                  ),
                  const SizedBox(height: 18),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: sure,
                    activeColor: UC.red,
                    controlAffinity: ListTileControlAffinity.leading,
                    onChanged: busy ? null : (v) => setState(() => sure = v ?? false),
                    title: Text('I understand my account and data will be deleted', style: ts(14, w: FontWeight.w700)),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: UC.red,
                      minimumSize: const Size.fromHeight(54),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(99)),
                    ),
                    onPressed: sure && !busy ? _delete : null,
                    child: Text(busy ? 'Deleting…' : 'Delete my account', style: ts(16, w: FontWeight.w800, c: Colors.white)),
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
