import 'package:material_ui/material_ui.dart';

import '../data/photo_edit.dart';
import '../data/posts_data.dart';
import '../data/social_data.dart' show creators;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/edited_photo.dart';
import '../widgets/motion.dart';
import '../widgets/pay_sheet.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';
import '../widgets/voice_typing.dart' show insertAtCursor;
import 'photo_editor_screen.dart';

/// Create flow: one media picker and one editor shared by Post and Story,
/// then Create post (caption, location, toggles) or the Story share screen.
///
/// Picks from sample photos for now: the phone gallery and uploads to R2 arrive
/// with the backend. Posts stay on this device until then.
class AddPostScreen extends StatefulWidget {
  /// true = share as a 24h story instead of a feed post.
  final bool story;
  const AddPostScreen({super.key, this.story = false});
  @override
  State<AddPostScreen> createState() => _PickerState();
}

const _photos = [
  'assets/img/me.jpg',
  'assets/img/beach.jpg',
  'assets/img/crew.jpg',
  'assets/img/priya.jpg',
  'assets/img/kabir2.jpg',
  'assets/img/meera.jpg',
  'assets/img/sana.jpg',
  'assets/img/ava.jpg',
  'assets/img/dev.jpg',
  'assets/img/zara.jpg',
  'assets/img/ananya.jpg',
  'assets/img/rahul.jpg',
];

/// Pops the picker, editor and publish screens in one go.
void _finish(BuildContext context, String msg) {
  var n = 0;
  Navigator.of(context).popUntil((_) => n++ >= 3);
  toast(context, msg);
}

// ---------------------------------------------------------------------------
// 1. Media picker (shared)

class _PickerState extends State<AddPostScreen> {
  String img = _photos.first;

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          _Bar(
            top: pad.top,
            title: 'Select Media',
            caret: true,
            action: 'Next',
            onAction: () => Navigator.push(
              context,
              umiRoute(
                (_) => PhotoEditorScreen(
                  edit: PhotoEdit(img, ratio: widget.story ? 9 / 16 : 4 / 5, ratioIx: widget.story ? 3 : 2),
                  story: widget.story,
                  onNext: (ctx, e) => Navigator.push(ctx, umiRoute((_) => widget.story ? _StoryPublish(edit: e) : _PostPublish(edit: e))),
                ),
              ),
            ),
          ),
          AspectRatio(
            aspectRatio: 1,
            child: fadeInAsset(img, w: double.infinity, h: double.infinity),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: Row(
              children: [
                Text(
                  'Recents',
                  style: ts(14, w: FontWeight.w800, c: UC.ink),
                ),
                Icon(Icons.keyboard_arrow_down_rounded, size: 20, color: UC.ink),
                const Spacer(),
                Text(
                  widget.story ? 'Story' : 'Post',
                  style: ts(12.5, w: FontWeight.w700, c: UC.muted),
                ),
              ],
            ),
          ),
          Expanded(
            child: GridView.count(
              crossAxisCount: 3,
              mainAxisSpacing: 2,
              crossAxisSpacing: 2,
              padding: EdgeInsets.only(bottom: pad.bottom + 8),
              children: [
                for (final p in _photos)
                  Pressable(
                    label: 'Pick photo',
                    scale: .97,
                    onTap: () => setState(() => img = p),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        fadeInAsset(p, w: double.infinity, h: double.infinity),
                        if (p == img) ...[
                          DecoratedBox(
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: .18),
                              border: Border.all(color: UC.primary, width: 3),
                            ),
                          ),
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(
                                color: UC.primary,
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white, width: 2),
                              ),
                              child: const Icon(Icons.check_rounded, size: 13, color: Colors.white),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 3a. Create post: caption, location, tags, comments / tips / premium, Publish

class _PostPublish extends StatefulWidget {
  final PhotoEdit edit;
  const _PostPublish({required this.edit});
  @override
  State<_PostPublish> createState() => _PostPublishState();
}

const _places = ['Mumbai', 'Delhi', 'Bengaluru', 'Pune', 'Jaipur', 'Goa', 'Hyderabad', 'Kolkata'];

class _PostPublishState extends State<_PostPublish> {
  final caption = TextEditingController();
  final tagged = <String>{};
  String place = '';
  bool comments = true, tips = true, premium = false, toStory = false, hideLikes = false;

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  void _clear() => setState(() {
    caption.clear();
    tagged.clear();
    place = '';
    comments = true;
    tips = true;
    premium = false;
    toStory = false;
    hideLikes = false;
  });

  void _publish() {
    final extra = [if (tagged.isNotEmpty) 'with ${tagged.join(', ')}', if (place.isNotEmpty) '📍 $place'].join(' · ');
    final text = [caption.text.trim(), extra].where((s) => s.isNotEmpty).join('\n');
    MyPosts.I.add(widget.edit.img, text, edit: widget.edit.copy(), premium: premium, comments: comments, tips: tips);
    if (toStory) MyPosts.I.addStory(widget.edit.img);
    _finish(context, premium ? 'Posted for your Fan Club' : 'Posted to your feed');
  }

  Future<void> _tag() async {
    await showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tag people', style: ds(20, c: UC.ink)),
            const SizedBox(height: 8),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final c in creators)
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      activeColor: UC.primary,
                      value: tagged.contains(c.name.split(' ').first),
                      onChanged: (v) => set(() {
                        final n = c.name.split(' ').first;
                        v == true ? tagged.add(n) : tagged.remove(n);
                      }),
                      secondary: Avatar(img: c.img, size: 36),
                      title: Text(
                        c.name,
                        style: ts(14, w: FontWeight.w700, c: UC.ink),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            PrimaryButton('Done', dark: true, height: 48, onTap: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
    setState(() {});
  }

  Future<void> _location() async {
    final v = await showUmiSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Location', style: ds(20, c: UC.ink)),
          const SizedBox(height: 6),
          for (final p in _places)
            ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              leading: Icon(Icons.location_on_outlined, color: UC.primary),
              title: Text(
                p,
                style: ts(14.5, w: FontWeight.w700, c: UC.ink),
              ),
              onTap: () => Navigator.pop(ctx, p),
            ),
          if (place.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(ctx, ''),
              child: Text(
                'Remove location',
                style: ts(14, w: FontWeight.w700, c: UC.muted),
              ),
            ),
        ],
      ),
    );
    if (v != null) setState(() => place = v);
  }

  Future<void> _shareOptions() async {
    await showUmiSheet(
      context,
      (ctx) => StatefulBuilder(
        builder: (ctx, set) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Share options', style: ds(20, c: UC.ink)),
            const SizedBox(height: 8),
            _SwitchRow(icon: Icons.add_circle_outline_rounded, label: 'Also add to your story', value: toStory, onChanged: (v) => set(() => toStory = v)),
            _SwitchRow(icon: Icons.favorite_border_rounded, label: 'Hide like count', value: hideLikes, onChanged: (v) => set(() => hideLikes = v)),
            const SizedBox(height: 8),
            PrimaryButton('Done', dark: true, height: 48, onTap: () => Navigator.pop(ctx)),
          ],
        ),
      ),
    );
    setState(() {});
  }

  Widget _row(IconData i, String label, String value, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Icon(i, size: 22, color: UC.ink),
          const SizedBox(width: 12),
          Text(
            label,
            style: ts(14.5, w: FontWeight.w700, c: UC.ink),
          ),
          const Spacer(),
          if (value.isNotEmpty)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 160),
              child: Text(
                value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: ts(13, w: FontWeight.w600, c: UC.muted),
              ),
            ),
          Icon(Icons.chevron_right_rounded, color: UC.muted),
        ],
      ),
    ),
  );

  Widget get _div => Divider(height: 1, color: UC.line);

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final e = widget.edit;
    final share = [if (toStory) 'Story', if (hideLikes) 'Likes hidden'].join(', ');
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(12, pad.top + 8, 12, 0),
            child: Row(
              children: [
                Material(
                  color: UC.surface,
                  shape: const CircleBorder(),
                  child: IconButton(
                    tooltip: 'Back to edit',
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: UC.ink),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text('Create post', style: ds(28, c: UC.ink)),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              children: [
                SizedBox(
                  height: 176,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // photo with every edit
                      GestureDetector(
                        onTap: () => Navigator.pop(context),
                        child: SizedBox(
                          width: 140,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                FittedBox(
                                  fit: BoxFit.cover,
                                  clipBehavior: Clip.hardEdge,
                                  child: SizedBox(width: 360, height: 360 / e.ratio, child: EditedPhoto(e)),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(color: Colors.white.withValues(alpha: .92), borderRadius: BorderRadius.circular(99)),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(Icons.edit_rounded, size: 12, color: Color(0xFF111111)),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Edit',
                                          style: ts(11, w: FontWeight.w800, c: const Color(0xFF111111)),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Container(
                          padding: const EdgeInsets.fromLTRB(14, 12, 10, 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: UC.line, width: 1.4),
                          ),
                          child: Column(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: caption,
                                  expands: true,
                                  maxLines: null,
                                  maxLength: 3000,
                                  textAlignVertical: TextAlignVertical.top,
                                  onChanged: (_) => setState(() {}),
                                  style: ts(14.5, w: FontWeight.w500, c: UC.ink),
                                  cursorColor: UC.primary,
                                  decoration: InputDecoration(
                                    isCollapsed: true,
                                    border: InputBorder.none,
                                    counterText: '',
                                    hintText: 'Caption',
                                    hintStyle: ts(14.5, w: FontWeight.w600, c: UC.muted),
                                  ),
                                ),
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                    decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
                                    child: Text(
                                      '${caption.text.length}/3000',
                                      style: ts(10.5, w: FontWeight.w700, c: UC.muted),
                                    ),
                                  ),
                                  const Spacer(),
                                  for (final t in ['#', '@'])
                                    InkWell(
                                      borderRadius: BorderRadius.circular(8),
                                      onTap: () => setState(() => insertAtCursor(caption, t)),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        child: Text(
                                          t,
                                          style: ts(15, w: FontWeight.w800, c: UC.ink),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                _row(Icons.location_on_outlined, 'Location', place, _location),
                SizedBox(
                  height: 38,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final p in _places)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => place = place == p ? '' : p),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: place == p ? UC.primary : UC.surface, borderRadius: BorderRadius.circular(12)),
                              child: Text(
                                p,
                                style: ts(13, w: FontWeight.w700, c: place == p ? Colors.white : UC.ink),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                _div,
                _row(Icons.person_outline_rounded, 'Tag people', tagged.join(', '), _tag),
                _div,
                _SwitchRow(icon: Icons.chat_bubble_outline_rounded, label: 'Allow comments', value: comments, onChanged: (v) => setState(() => comments = v)),
                _div,
                _SwitchRow(icon: Icons.volunteer_activism_outlined, label: 'Receive tips', value: tips, onChanged: (v) => setState(() => tips = v)),
                _div,
                _SwitchRow(
                  icon: Icons.diamond_outlined,
                  label: 'Premium post',
                  sub: 'Only your Fan Club can see it',
                  value: premium,
                  onChanged: (v) => setState(() => premium = v),
                ),
                _div,
                _row(Icons.share_outlined, 'Share options', share, _shareOptions),
                const SizedBox(height: 12),
              ],
            ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(16, 10, 16, pad.bottom + 12),
            decoration: BoxDecoration(
              color: UC.bg,
              border: Border(top: BorderSide(color: UC.line)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _BigBtn(icon: Icons.cancel_rounded, label: 'Clear', bg: UC.surface, fg: UC.ink, onTap: _clear),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _BigBtn(label: 'Publish', bg: UC.primary, fg: Colors.white, onTap: _publish),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SwitchRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _SwitchRow({required this.icon, required this.label, required this.value, required this.onChanged, this.sub});
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: () => onChanged(!value),
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 22, color: UC.ink),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: ts(14.5, w: FontWeight.w700, c: UC.ink),
                ),
                if (sub != null)
                  Text(
                    sub!,
                    style: ts(12, w: FontWeight.w600, c: UC.muted),
                  ),
              ],
            ),
          ),
          Switch(value: value, onChanged: onChanged, activeTrackColor: UC.primary, activeThumbColor: Colors.white),
        ],
      ),
    ),
  );
}

class _BigBtn extends StatelessWidget {
  final IconData? icon;
  final String label;
  final Color bg, fg;
  final VoidCallback onTap;
  const _BigBtn({this.icon, required this.label, required this.bg, required this.fg, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
    label: label,
    onTap: onTap,
    scale: .97,
    child: Container(
      height: 52,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[Icon(icon, size: 16, color: fg), const SizedBox(width: 6)],
          Text(
            label,
            style: ts(15, w: FontWeight.w800, c: fg),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------
// 3b. Story: full screen, Your Story or Close Friends

class _StoryPublish extends StatelessWidget {
  final PhotoEdit edit;
  const _StoryPublish({required this.edit});

  void _share(BuildContext context, bool close) {
    MyPosts.I.addStory(edit.img);
    _finish(context, close ? 'Shared with Close Friends' : 'Added to your story');
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    Widget round(IconData i, String label, VoidCallback onTap) => Padding(
      padding: const EdgeInsets.only(left: 8),
      child: Material(
        color: Colors.black.withValues(alpha: .35),
        shape: const CircleBorder(),
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          icon: Icon(i, color: Colors.white, size: 20),
        ),
      ),
    );
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            top: pad.top + 6,
            bottom: pad.bottom + 84,
            child: ClipRRect(borderRadius: BorderRadius.circular(18), child: EditedPhoto(edit)),
          ),
          Positioned(
            top: pad.top + 14,
            left: 8,
            right: 8,
            child: Row(
              children: [
                round(Icons.close_rounded, 'Back', () => Navigator.pop(context)),
                const Spacer(),
                // Aa / stickers go back to the shared editor
                round(Icons.text_fields_rounded, 'Edit text', () => Navigator.pop(context)),
                round(Icons.emoji_emotions_outlined, 'Edit stickers', () => Navigator.pop(context)),
              ],
            ),
          ),
          Positioned(
            left: 14,
            right: 14,
            bottom: pad.bottom + 18,
            child: Row(
              children: [
                Expanded(
                  child: _StoryBtn(
                    icon: Icons.account_circle_outlined,
                    label: 'Your Story',
                    bg: Colors.white,
                    fg: const Color(0xFF111111),
                    onTap: () => _share(context, false),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StoryBtn(icon: Icons.star_rounded, label: 'Close Friends', bg: UC.primary, fg: Colors.white, onTap: () => _share(context, true)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoryBtn extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bg, fg;
  final VoidCallback onTap;
  const _StoryBtn({required this.icon, required this.label, required this.bg, required this.fg, required this.onTap});
  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    scale: .97,
    child: Container(
      height: 50,
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 6),
          Text(
            label,
            style: ts(14.5, w: FontWeight.w800, c: fg),
          ),
        ],
      ),
    ),
  );
}

// ---------------------------------------------------------------------------

/// ✕ · title · pink action, shared by every step.
class _Bar extends StatelessWidget {
  final double top;
  final String title, action;
  final VoidCallback onAction;
  final bool caret;
  const _Bar({required this.top, required this.title, required this.action, required this.onAction, this.caret = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, top + 4, 8, 4),
    child: SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: Alignment.center,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  style: ts(17, w: FontWeight.w800, c: UC.ink),
                ),
                if (caret) Icon(Icons.keyboard_arrow_down_rounded, color: UC.ink),
              ],
            ),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: Icon(Icons.close_rounded, color: UC.ink),
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: onAction,
              child: Text(
                action,
                style: ts(16, w: FontWeight.w800, c: UC.primary),
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
