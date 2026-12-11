import 'package:material_ui/material_ui.dart';

import '../data/posts_data.dart';
import '../data/social_data.dart' show creators;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/pay_sheet.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// Create flow from the client's "Umigo create flow" board, kept cheap to build:
/// one media picker and one editor shared by Post and Story, then a separate
/// publish screen for each (New Post / Story).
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

/// Everything the editor changed, shared by both publish screens.
class PhotoEdit {
  String img;
  int filter = 0;
  double ratio; // width / height
  String text = '';
  String sticker = '';
  String music = '';
  PhotoEdit(this.img, {required this.ratio});
}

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
                (_) => _EditorScreen(
                  edit: PhotoEdit(img, ratio: widget.story ? 9 / 16 : 4 / 5),
                  story: widget.story,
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
// 2. Editor (shared): Crop, Filter, Text, Music, Stickers

const _filters = <(String, List<double>?)>[
  ('Normal', null),
  ('Warm', [1.15, 0, 0, 0, 12, 0, 1.02, 0, 0, 4, 0, 0, .88, 0, -6, 0, 0, 0, 1, 0]),
  ('Cool', [.9, 0, 0, 0, -4, 0, 1.0, 0, 0, 2, 0, 0, 1.15, 0, 10, 0, 0, 0, 1, 0]),
  ('Mono', [.33, .59, .11, 0, 0, .33, .59, .11, 0, 0, .33, .59, .11, 0, 0, 0, 0, 0, 1, 0]),
  ('Vivid', [1.35, -.2, -.15, 0, 0, -.12, 1.3, -.18, 0, 0, -.12, -.2, 1.32, 0, 0, 0, 0, 0, 1, 0]),
  ('Fade', [.85, .1, .05, 0, 22, .05, .85, .1, 0, 22, .05, .1, .85, 0, 22, 0, 0, 0, 1, 0]),
];

const _songs = ['Kesariya · Arijit Singh', 'Apna Bana Le · Arijit Singh', 'Tum Hi Ho · Arijit Singh', 'Raataan Lambiyan · Jubin Nautiyal', 'Calm Down · Rema'];
const _stickers = ['😍', '🔥', '✨', '💖', '🎶', '🌸', '😎', '🥳', '🌙', '☕', '💯', '🦋'];

/// The photo with every edit drawn on it. Used by the editor and both publish screens.
class EditedPhoto extends StatelessWidget {
  final PhotoEdit e;
  const EditedPhoto(this.e, {super.key});
  @override
  Widget build(BuildContext context) {
    final m = _filters[e.filter].$2;
    Widget img = fadeInAsset(e.img, w: double.infinity, h: double.infinity);
    if (m != null) img = ColorFiltered(colorFilter: ColorFilter.matrix(m), child: img);
    return Stack(
      fit: StackFit.expand,
      children: [
        img,
        if (e.text.isNotEmpty)
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 24),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(10)),
              child: Text(
                e.text,
                textAlign: TextAlign.center,
                style: ds(22, c: Colors.white),
              ),
            ),
          ),
        if (e.sticker.isNotEmpty) Positioned(right: 18, top: 18, child: Text(e.sticker, style: const TextStyle(fontSize: 48))),
        if (e.music.isNotEmpty)
          Positioned(
            left: 12,
            bottom: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(color: Colors.black.withValues(alpha: .5), borderRadius: BorderRadius.circular(99)),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.music_note_rounded, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    e.music,
                    style: ts(11.5, w: FontWeight.w700, c: Colors.white),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _EditorScreen extends StatefulWidget {
  final PhotoEdit edit;
  final bool story;
  const _EditorScreen({required this.edit, required this.story});
  @override
  State<_EditorScreen> createState() => _EditorState();
}

class _EditorState extends State<_EditorScreen> {
  PhotoEdit get e => widget.edit;
  int tool = -1; // which tool row is open: 1 = filters

  static const _ratios = [(4 / 5, '4:5'), (1.0, '1:1'), (9 / 16, '9:16'), (16 / 9, '16:9')];

  void _crop() {
    final i = _ratios.indexWhere((r) => (r.$1 - e.ratio).abs() < .01);
    setState(() {
      e.ratio = _ratios[(i + 1) % _ratios.length].$1;
      tool = -1;
    });
    toast(context, 'Crop ${_ratios[(i + 1) % _ratios.length].$2}');
  }

  Future<void> _text() async {
    final c = TextEditingController(text: e.text);
    final t = await showUmiSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Add text', style: ds(20, c: UC.ink)),
          const SizedBox(height: 12),
          TextField(
            controller: c,
            autofocus: true,
            maxLength: 60,
            style: ts(16, w: FontWeight.w700, c: UC.ink),
            decoration: InputDecoration(
              hintText: 'Type something…',
              hintStyle: ts(16, w: FontWeight.w600, c: UC.muted),
            ),
            onSubmitted: (v) => Navigator.pop(ctx, v),
          ),
          const SizedBox(height: 8),
          PrimaryButton('Done', dark: true, height: 48, onTap: () => Navigator.pop(ctx, c.text)),
        ],
      ),
    );
    if (t != null) setState(() => e.text = t.trim());
  }

  Future<void> _pick(String title, List<String> items, void Function(String) set, {bool grid = false}) async {
    final v = await showUmiSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: ds(20, c: UC.ink)),
          const SizedBox(height: 10),
          if (grid)
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final s in items)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(ctx, s),
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: Text(s, style: const TextStyle(fontSize: 34)),
                    ),
                  ),
              ],
            )
          else
            for (final s in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.music_note_rounded, color: UC.primary),
                title: Text(
                  s,
                  style: ts(14.5, w: FontWeight.w700, c: UC.ink),
                ),
                onTap: () => Navigator.pop(ctx, s),
              ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, ''),
            child: Text(
              'Remove',
              style: ts(14, w: FontWeight.w700, c: UC.muted),
            ),
          ),
        ],
      ),
    );
    if (v != null) setState(() => set(v));
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final tools = [
      (Icons.crop_rounded, 'Crop', _crop),
      (Icons.filter_vintage_outlined, 'Filter', () => setState(() => tool = tool == 1 ? -1 : 1)),
      (Icons.text_fields_rounded, 'Text', _text),
      (Icons.music_note_outlined, 'Music', () => _pick('Add music', _songs, (v) => e.music = v)),
      (Icons.emoji_emotions_outlined, 'Stickers', () => _pick('Stickers', _stickers, (v) => e.sticker = v, grid: true)),
    ];
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          _Bar(
            top: pad.top,
            title: 'Edit',
            action: 'Next',
            onAction: () => Navigator.push(context, umiRoute((_) => widget.story ? _StoryPublish(edit: e) : _PostPublish(edit: e))),
          ),
          Expanded(
            child: Center(
              child: AnimatedSize(
                duration: const Duration(milliseconds: 220),
                child: AspectRatio(aspectRatio: e.ratio, child: EditedPhoto(e)),
              ),
            ),
          ),
          if (tool == 1)
            SizedBox(
              height: 96,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                itemCount: _filters.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) {
                  final m = _filters[i].$2;
                  Widget thumb = fadeInAsset(e.img, w: 60, h: 60);
                  if (m != null) thumb = ColorFiltered(colorFilter: ColorFilter.matrix(m), child: thumb);
                  return GestureDetector(
                    onTap: () => setState(() => e.filter = i),
                    child: Column(
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(color: e.filter == i ? UC.primary : Colors.transparent, width: 2.5),
                          ),
                          child: ClipRRect(borderRadius: BorderRadius.circular(8), child: thumb),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          _filters[i].$1,
                          style: ts(11, w: e.filter == i ? FontWeight.w800 : FontWeight.w600, c: e.filter == i ? UC.primary : UC.ink),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
          Container(
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: UC.line)),
            ),
            padding: EdgeInsets.fromLTRB(8, 10, 8, 10 + pad.bottom),
            child: Row(
              children: [
                for (final (i, t) in tools.indexed)
                  Expanded(
                    child: InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: t.$3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          children: [
                            Icon(t.$1, size: 24, color: tool == i ? UC.primary : UC.ink),
                            const SizedBox(height: 4),
                            Text(
                              t.$2,
                              style: ts(11.5, w: FontWeight.w700, c: tool == i ? UC.primary : UC.ink),
                            ),
                          ],
                        ),
                      ),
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
// 3a. New Post: caption, tag people, location, Share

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

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  void _share() {
    final extra = [if (tagged.isNotEmpty) 'with ${tagged.join(', ')}', if (place.isNotEmpty) '📍 $place'].join(' · ');
    final text = [caption.text.trim(), extra].where((s) => s.isNotEmpty).join('\n');
    MyPosts.I.add(widget.edit.img, text);
    _finish(context, 'Posted to your feed');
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
          Text('Add location', style: ds(20, c: UC.ink)),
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
        ],
      ),
    );
    if (v != null) setState(() => place = v);
  }

  Widget _row(IconData i, String label, String value, VoidCallback onTap) => InkWell(
    onTap: onTap,
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
              constraints: const BoxConstraints(maxWidth: 150),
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

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          _Bar(top: pad.top, title: 'New Post', action: 'Share', onAction: _share, leftTitle: true),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(bottom: pad.bottom + 16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: AspectRatio(aspectRatio: widget.edit.ratio < .7 ? 4 / 5 : widget.edit.ratio, child: EditedPhoto(widget.edit)),
                  ),
                ),
                Container(
                  margin: const EdgeInsets.symmetric(horizontal: 16),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(14)),
                  child: TextField(
                    controller: caption,
                    maxLines: 4,
                    minLines: 2,
                    style: ts(15, w: FontWeight.w500, c: UC.ink),
                    cursorColor: UC.primary,
                    decoration: InputDecoration(
                      hintText: 'Write a caption…',
                      hintStyle: ts(15, w: FontWeight.w500, c: UC.muted),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                _row(Icons.person_outline_rounded, 'Tag people', tagged.join(', '), _tag),
                Divider(height: 1, indent: 16, endIndent: 16, color: UC.line),
                _row(Icons.location_on_outlined, 'Add location', place, _location),
              ],
            ),
          ),
        ],
      ),
    );
  }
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
                // Aa / music / stickers go back to the shared editor
                round(Icons.text_fields_rounded, 'Edit text', () => Navigator.pop(context)),
                round(Icons.music_note_rounded, 'Edit music', () => Navigator.pop(context)),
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
  final bool caret, leftTitle;
  const _Bar({required this.top, required this.title, required this.action, required this.onAction, this.caret = false, this.leftTitle = false});
  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(4, top + 4, 8, 4),
    child: SizedBox(
      height: 48,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Align(
            alignment: leftTitle ? const Alignment(-.62, 0) : Alignment.center,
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
