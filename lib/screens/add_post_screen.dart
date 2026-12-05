import 'package:material_ui/material_ui.dart';

import '../data/posts_data.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/skeleton.dart';
import '../widgets/ui.dart';

/// Add a photo post from the Go live menu. Picks from sample photos for now: the phone gallery
/// and uploads to R2 arrive with the backend. Posts stay on this device until then.
class AddPostScreen extends StatefulWidget {
  /// true = share as a 24h story instead of a feed post (no caption).
  final bool story;
  const AddPostScreen({super.key, this.story = false});
  @override
  State<AddPostScreen> createState() => _AddPostScreenState();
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
];

class _AddPostScreenState extends State<AddPostScreen> {
  String img = _photos.first;
  final caption = TextEditingController();

  @override
  void dispose() {
    caption.dispose();
    super.dispose();
  }

  void _share() {
    if (widget.story) {
      MyPosts.I.addStory(img);
      Navigator.pop(context);
      toast(context, 'Added to your story');
      return;
    }
    MyPosts.I.add(img, caption.text.trim());
    Navigator.pop(context);
    toast(context, 'Posted to your feed');
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: UC.bg,
      body: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(4, pad.top + 4, 12, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                  icon: Icon(Icons.close_rounded, color: UC.ink),
                ),
                Text(widget.story ? 'New story' : 'New post', style: ds(22, c: UC.ink)),
                const Spacer(),
                TextButton(
                  onPressed: _share,
                  child: Text(
                    'Share',
                    style: ts(16, w: FontWeight.w800, c: UC.primary),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: EdgeInsets.only(bottom: pad.bottom + 20),
              children: [
                AspectRatio(
                  aspectRatio: widget.story ? 3 / 4 : 4 / 5,
                  child: fadeInAsset(img, w: double.infinity, h: double.infinity),
                ),
                if (!widget.story)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                    child: TextField(
                      controller: caption,
                      maxLines: 3,
                      minLines: 1,
                      style: ts(15, w: FontWeight.w500, c: UC.ink),
                      cursorColor: UC.primary,
                      decoration: InputDecoration(
                        hintText: 'Write a caption…',
                        hintStyle: ts(15, w: FontWeight.w500, c: UC.muted),
                      ),
                    ),
                  ),
                Divider(color: UC.line),
                GridView.count(
                  crossAxisCount: 3,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 2,
                  crossAxisSpacing: 2,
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
                            if (p == img)
                              DecoratedBox(
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: .25),
                                  border: Border.all(color: UC.ink, width: 3),
                                ),
                                child: const Align(
                                  alignment: Alignment.topRight,
                                  child: Padding(
                                    padding: EdgeInsets.all(6),
                                    child: Icon(Icons.check_circle_rounded, color: Colors.white, size: 22),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
