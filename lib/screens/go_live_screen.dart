import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:livekit_client/livekit_client.dart';

import '../data/social_data.dart' show LiveAccess;
import '../live/fx.dart';
import '../live/live_setup.dart';
import '../state/app_state.dart';
import '../theme.dart';
import '../widgets/fx_sheet.dart';
import '../widgets/live_widgets.dart';
import '../widgets/ui.dart';
import 'host_live_screen.dart';

/// Camera preview + title, mode and tag, then a 3-2-1 countdown into the host view.
class GoLiveScreen extends StatefulWidget {
  const GoLiveScreen({super.key});
  @override
  State<GoLiveScreen> createState() => _GoLiveScreenState();
}

class _GoLiveScreenState extends State<GoLiveScreen> {
  LocalVideoTrack? preview;
  String? camError;
  final title = TextEditingController(text: 'Sunday night requests');
  final setup = LiveSetup(title: 'Sunday night requests');
  final goalLabel = TextEditingController(text: 'New mic fund');
  String get mode => setup.mode;
  String get tag => setup.tag;
  final tools = <String, bool>{'beauty': true, 'mic': true};
  int? count;
  Timer? _t;
  bool front = true;

  @override
  void initState() {
    super.initState();
    LiveFx.I.load();
    LiveFx.I.addListener(_onFx);
    _openCamera();
  }

  void _onFx() {
    if (mounted) setState(() {});
  }

  Future<void> _openCamera() async {
    try {
      final t = await LocalVideoTrack.createCameraTrack(const CameraCaptureOptions(cameraPosition: CameraPosition.front));
      if (!mounted) {
        await t.stop();
        return;
      }
      setState(() => preview = t);
      LiveFx.I.attach(t); // pre-live filters on the preview
    } catch (e) {
      if (mounted) setState(() => camError = 'Camera unavailable. Allow camera access to go live.');
    }
  }

  Future<void> _flip() async {
    front = !front;
    try {
      await preview?.setCameraPosition(front ? CameraPosition.front : CameraPosition.back);
      await LiveFx.I.attach(preview);
    } catch (_) {}
    setState(() {});
  }

  @override
  void dispose() {
    LiveFx.I.removeListener(_onFx);
    _t?.cancel();
    preview?.stop();
    title.dispose();
    goalLabel.dispose();
    super.dispose();
  }

  bool _toolOn(String id) => switch (id) {
    'beauty' => LiveFx.I.settings.beautyOn,
    'filter' => LiveFx.I.settings.look != 'none',
    'ar' => LiveFx.I.settings.sticker != 'none',
    _ => tools[id] ?? false,
  };

  void start() {
    setState(() => count = 3);
    _t = Timer.periodic(const Duration(seconds: 1), (t) async {
      if (count! <= 1) {
        t.cancel();
        await preview?.stop();
        preview = null;
        if (!mounted) return;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => HostLiveScreen(
              title: title.text.trim(),
              tag: tag,
              pk: mode == 'PK battle',
              setup: setup
                ..title = title.text.trim()
                ..goalLabel = goalLabel.text.trim().isEmpty ? 'Tonight’s goal' : goalLabel.text.trim(),
            ),
          ),
        );
      } else {
        setState(() => count = count! - 1);
      }
    });
  }

  @override
  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      resizeToAvoidBottomInset: false,
      body: Stack(
        children: [
          // camera fills the screen
          Positioned.fill(
            child: ListenableBuilder(
              listenable: LiveFx.I,
              builder: (_, _) => LiveFx.I.preview(LiveVideo(track: preview, fallbackImg: preview == null ? 'assets/img/ava.jpg' : null, mirror: front)),
            ),
          ),
          // one dark scrim at the bottom, under the options
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: 470,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x00000000), Color(0xB3000000), Color(0xE6000000)],
                    stops: [0, .45, 1],
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: pad.top + 4,
            left: 4,
            child: IconButton(
              tooltip: 'Close',
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.close_rounded, color: Colors.white, size: 30, shadows: _shadow),
            ),
          ),
          // camera tools: plain icons down the right edge
          Positioned(
            top: pad.top + 10,
            right: 8,
            child: Column(
              children: [
                for (final t in [
                  ('flip', Icons.flip_camera_ios_outlined, 'Flip'),
                  ('beauty', Icons.auto_awesome_outlined, 'Beauty'),
                  ('filter', Icons.filter_vintage_outlined, 'Looks'),
                  ('ar', Icons.face_retouching_natural_outlined, 'Masks'),
                  ('mic', tools['mic'] == false ? Icons.mic_off_outlined : Icons.mic_none_rounded, 'Mic'),
                ])
                  Pressable(
                    label: t.$3,
                    onTap: () {
                      if (t.$1 == 'flip') {
                        _flip();
                      } else if (const ['beauty', 'filter', 'ar'].contains(t.$1)) {
                        showFxSheet(context, open: const {'beauty': FxCat.beauty, 'filter': FxCat.looks, 'ar': FxCat.masks}[t.$1]);
                      } else {
                        setState(() => tools[t.$1] = !(tools[t.$1] ?? false));
                      }
                    },
                    child: SizedBox(
                      width: 56,
                      height: 62,
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: t.$1 != 'flip' && t.$1 != 'mic' && _toolOn(t.$1) ? Colors.white : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              t.$2,
                              size: 26,
                              color: t.$1 != 'flip' && t.$1 != 'mic' && _toolOn(t.$1) ? const Color(0xFF111111) : Colors.white,
                              shadows: _shadow,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.$3,
                            style: ts(11.5, w: FontWeight.w700, c: Colors.white).copyWith(shadows: _shadow),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (camError != null)
            Positioned(
              top: pad.top + 64,
              left: 14,
              right: 80,
              child: Text(
                camError!,
                style: ts(13, w: FontWeight.w700, c: Colors.white).copyWith(shadows: _shadow),
              ),
            ),
          if (count == null)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              // while typing the title, only the title sits on a dark strip right above the keyboard
              child: MediaQuery.viewInsetsOf(context).bottom > 0
                  ? Container(
                      color: Colors.black.withValues(alpha: .85),
                      padding: EdgeInsets.fromLTRB(16, 10, 8, 10 + MediaQuery.viewInsetsOf(context).bottom),
                      child: Row(
                        children: [
                          Expanded(child: _titleField()),
                          TextButton(
                            onPressed: () => FocusScope.of(context).unfocus(),
                            child: Text(
                              'Done',
                              style: ts(15, w: FontWeight.w800, c: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    )
                  : Padding(padding: EdgeInsets.fromLTRB(16, 0, 16, pad.bottom + 14), child: _options()),
            ),
          if (count != null)
            Positioned.fill(
              child: ColoredBox(
                color: UC.inkA(.45),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      SizedBox(
                        width: 190,
                        height: 190,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            TweenAnimationBuilder<double>(
                              key: ValueKey('ring$count'),
                              tween: Tween(begin: 0, end: 1),
                              duration: const Duration(seconds: 1),
                              builder: (_, v, _) => SizedBox.expand(
                                child: CircularProgressIndicator(
                                  value: v,
                                  strokeWidth: 5,
                                  strokeCap: StrokeCap.round,
                                  color: Colors.white,
                                  backgroundColor: Colors.white.withValues(alpha: .18),
                                ),
                              ),
                            ),
                            AnimatedSwitcher(
                              duration: const Duration(milliseconds: 320),
                              transitionBuilder: (c, a) => FadeTransition(
                                opacity: a,
                                child: ScaleTransition(
                                  scale: Tween(begin: 1.6, end: 1.0).animate(CurvedAnimation(parent: a, curve: Curves.easeOutBack)),
                                  child: c,
                                ),
                              ),
                              child: Text(
                                '$count',
                                key: ValueKey(count),
                                style: ds(110, c: Colors.white),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Going live…',
                        style: ts(18, w: FontWeight.w800, c: Colors.white),
                      ),
                      const SizedBox(height: 16),
                      TextButton(
                        onPressed: () {
                          _t?.cancel();
                          setState(() => count = null);
                        },
                        child: Text(
                          'Cancel',
                          style: ts(15, w: FontWeight.w800, c: Colors.white),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  static const _shadow = [Shadow(color: Color(0x66000000), blurRadius: 8)];

  Widget _rowLabel(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      t,
      style: ts(12.5, w: FontWeight.w700, c: Colors.white.withValues(alpha: .7)),
    ),
  );

  /// White outline chip on the scrim; filled white when picked.
  Widget _chip(String label, bool on, VoidCallback onTap, {IconData? icon}) => Pressable(
    label: label,
    onTap: () => setState(onTap),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: on ? Colors.white : Colors.transparent,
        border: Border.all(color: Colors.white.withValues(alpha: on ? 1 : .45), width: 1.2),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[Icon(icon, size: 15, color: on ? const Color(0xFF111111) : Colors.white), const SizedBox(width: 6)],
          Text(
            label,
            style: ts(13.5, w: FontWeight.w700, c: on ? const Color(0xFF111111) : Colors.white),
          ),
        ],
      ),
    ),
  );

  Widget _chipRow(List<Widget> chips) => SizedBox(
    height: 36,
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      clipBehavior: Clip.none,
      itemCount: chips.length,
      separatorBuilder: (_, _) => const SizedBox(width: 8),
      itemBuilder: (_, i) => chips[i],
    ),
  );

  /// One title field, moved (not rebuilt) between the options and the keyboard strip.
  final _titleKey = GlobalKey();
  Widget _titleField() => TextField(
    key: _titleKey,
    controller: title,
    maxLength: 40,
    textInputAction: TextInputAction.done,
    style: ts(22, w: FontWeight.w800, c: Colors.white),
    cursorColor: Colors.white,
    decoration: InputDecoration(
      counterText: '',
      hintText: 'Add a title',
      hintStyle: ts(22, w: FontWeight.w800, c: Colors.white.withValues(alpha: .5)),
      isDense: true,
      border: InputBorder.none,
      contentPadding: const EdgeInsets.symmetric(vertical: 6),
    ),
  );

  Widget _options() => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // mode as plain text tabs
      Row(
        children: [
          for (final m in ['Video', 'Audio room', 'PK battle'])
            Pressable(
              label: m,
              onTap: () => setState(() => setup.mode = m),
              child: Padding(
                padding: const EdgeInsets.only(right: 20, bottom: 6),
                child: Text(
                  m,
                  style: ts(
                    16,
                    w: FontWeight.w800,
                    c: Colors.white.withValues(alpha: m == mode ? 1 : .5),
                  ),
                ),
              ),
            ),
        ],
      ),
      const SizedBox(height: 6),
      // title
      Row(
        children: [
          Expanded(child: _titleField()),
          Icon(Icons.edit_outlined, size: 18, color: Colors.white.withValues(alpha: .7)),
        ],
      ),
      Container(height: 1, color: Colors.white.withValues(alpha: .25)),
      const SizedBox(height: 14),
      _rowLabel('Category'),
      _chipRow([
        for (final g in ['Music', 'Talk', 'Gaming', 'Dance', 'Comedy', 'Study', 'Fitness', 'Cooking']) _chip(g, g == tag, () => setup.tag = g),
      ]),
      const SizedBox(height: 14),
      _rowLabel('Who can watch'),
      _chipRow([
        _chip('Public', setup.access == LiveAccess.public, () => setup.access = LiveAccess.public, icon: Icons.public_rounded),
        _chip('Paid entry', setup.access == LiveAccess.paid, () => setup.access = LiveAccess.paid, icon: Icons.lock_outline_rounded),
        _chip('Subscribers', setup.access == LiveAccess.subscribers, () => setup.access = LiveAccess.subscribers, icon: Icons.workspace_premium_outlined),
      ]),
      if (setup.access == LiveAccess.paid) ...[
        const SizedBox(height: 8),
        _chipRow([
          for (final v in [19, 49, 99, 199, 499]) _chip('$v coins', v == setup.entryFee, () => setup.entryFee = v),
        ]),
      ],
      if (setup.access == LiveAccess.subscribers) ...[
        const SizedBox(height: 8),
        _chipRow([
          for (final v in [99, 149, 199, 299, 499]) _chip('$v / mo', v == setup.subPrice, () => setup.subPrice = v),
        ]),
      ],
      const SizedBox(height: 14),
      _rowLabel('Extras'),
      _chipRow([
        _chip('Tip menu', setup.tipsOn, () => setup.tipsOn = !setup.tipsOn, icon: Icons.local_activity_outlined),
        _chip('Gift goal', setup.goalOn, () => setup.goalOn = !setup.goalOn, icon: Icons.flag_outlined),
        _chip('Co-host requests', setup.coHost, () => setup.coHost = !setup.coHost, icon: Icons.group_add_outlined),
        _chip('Save replay', setup.saveReplay, () => setup.saveReplay = !setup.saveReplay, icon: Icons.video_library_outlined),
      ]),
      const SizedBox(height: 18),
      Pressable(
        label: 'Go live',
        onTap: start,
        child: Container(
          height: 54,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(99)),
          child: Text(
            setup.isPrivate ? 'Go live privately' : 'Go live',
            style: ts(16.5, w: FontWeight.w800, c: Colors.white),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Center(
        child: Text(
          '${AppState.I.serverConfigured ? 'Real live' : 'Demo mode'} · Umi Guard moderates chat and video.',
          style: ts(11.5, w: FontWeight.w500, c: Colors.white.withValues(alpha: .6)),
        ),
      ),
    ],
  );
}
