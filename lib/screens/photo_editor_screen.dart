import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/photo_edit.dart';
import '../theme.dart';
import '../widgets/edited_photo.dart';
import '../widgets/pay_sheet.dart';
import '../widgets/skeleton.dart';

/// Photo editor shared by Post and Story: crop (ratio, rotate, straighten,
/// flip, pinch to zoom), adjust, filters, text, stickers and drawing. Text and
/// stickers can be dragged, pinched to resize and rotate, and dropped on the
/// bin to remove. Every change can be undone.
class PhotoEditorScreen extends StatefulWidget {
  final PhotoEdit edit;
  final bool story;
  final void Function(BuildContext context, PhotoEdit edit) onNext;
  const PhotoEditorScreen({super.key, required this.edit, required this.story, required this.onNext});
  @override
  State<PhotoEditorScreen> createState() => _EditorState();
}

enum _Tool { none, crop, adjust, filter, draw }

/// Crop chips: label and width / height (0 = the photo's own shape).
const cropRatios = <(String, double)>[('Original', 0), ('1:1', 1), ('4:5', .8), ('9:16', 9 / 16), ('16:9', 16 / 9), ('3:4', .75), ('4:3', 4 / 3)];

const _swatches = <int>[0xFFFFFFFF, 0xFF111111, 0xFFD6456B, 0xFFF4946C, 0xFFFFC46B, 0xFF22C55E, 0xFF3B8BFF, 0xFF963D7D, 0xFF581D64];

const _stickerSet = [
  '😍', '🔥', '✨', '💖', '🌸', '😎', '🥳', '🌙', '☕', '💯', '🦋', '🎉', //
  '😂', '🥰', '😘', '🤩', '😇', '🙌', '👏', '💃', '🕺', '🎤', '🎸', '🎮',
  '📍', '🌈', '☀️', '⭐', '💎', '👑', '🎁', '🍕', '🍩', '🌺', '🐼', '🦄',
  '❤️', '🧡', '💛', '💜', '🖤', '🤍',
];

const _adjust = <(String, String, IconData)>[
  ('brightness', 'Brightness', Icons.wb_sunny_outlined),
  ('contrast', 'Contrast', Icons.contrast_rounded),
  ('saturation', 'Saturation', Icons.water_drop_outlined),
  ('warmth', 'Warmth', Icons.thermostat_rounded),
  ('fade', 'Fade', Icons.blur_on_rounded),
  ('vignette', 'Vignette', Icons.vignette_outlined),
];

class _EditorState extends State<PhotoEditorScreen> {
  PhotoEdit get e => widget.edit;
  _Tool tool = _Tool.none;
  PhotoEdit? before; // snapshot when a tool panel opened
  final undo = <PhotoEdit>[];
  var nextId = 1;

  // layer gestures
  int? dragging;
  bool overBin = false;
  double s0 = 1, r0 = 0;
  final binKey = GlobalKey();

  // text editor
  EditLayer? typing;
  EditLayer? typingBefore;
  final tc = TextEditingController();

  // adjust, draw, crop
  String adjKey = 'brightness';
  int brush = 0, pen = 0xFFFFFFFF;
  double penW = .012;
  double z0 = 1;

  @override
  void initState() {
    super.initState();
    nextId = e.layers.fold(0, (m, l) => math.max(m, l.id)) + 1;
    late ImageStreamListener l;
    final st = AssetImage(e.img).resolve(ImageConfiguration.empty);
    l = ImageStreamListener((info, _) {
      st.removeListener(l);
      if (!mounted) return;
      setState(() {
        e.natural = info.image.width / info.image.height;
        if (e.ratioIx == 0) e.ratio = _ratioFor(0);
      });
    });
    st.addListener(l);
  }

  @override
  void dispose() {
    tc.dispose();
    super.dispose();
  }

  double _ratioFor(int i) {
    final r = cropRatios[i].$2;
    if (r != 0) return r;
    return e.turns.isOdd ? 1 / e.natural : e.natural;
  }

  void _save() {
    undo.add(e.copy());
    if (undo.length > 40) undo.removeAt(0);
  }

  void _undo() {
    if (undo.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() => e.restore(undo.removeLast()));
  }

  void _open(_Tool t) {
    before = e.copy();
    setState(() => tool = t);
  }

  void _cancel() {
    if (before != null) e.restore(before!);
    setState(() => tool = _Tool.none);
  }

  void _apply() {
    if (before != null) undo.add(before!);
    setState(() => tool = _Tool.none);
  }

  void _resetCrop() => setState(() {
    e
      ..turns = 0
      ..angle = 0
      ..flip = false
      ..zoom = 1
      ..pan = Offset.zero
      ..ratioIx = widget.story ? 3 : 2;
    e.ratio = _ratioFor(e.ratioIx);
  });

  // ---- layers ------------------------------------------------------------

  void _front(EditLayer l) {
    e.layers.remove(l);
    e.layers.add(l);
  }

  bool _hitBin(Offset global) {
    final box = binKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return false;
    return (box.localToGlobal(Offset.zero) & box.size).inflate(18).contains(global);
  }

  Widget _wrap(EditLayer l, Widget child, Size size) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => l.sticker ? setState(() => _front(l)) : _editText(l),
    onScaleStart: (d) {
      _save();
      s0 = l.scale;
      r0 = l.rot;
      setState(() {
        dragging = l.id;
        _front(l);
      });
    },
    onScaleUpdate: (d) => setState(() {
      l.pos = Offset((l.pos.dx + d.focalPointDelta.dx / size.width).clamp(0, 1), (l.pos.dy + d.focalPointDelta.dy / size.height).clamp(0, 1));
      if (d.pointerCount > 1) {
        l.scale = (s0 * d.scale).clamp(.3, 6);
        l.rot = r0 + d.rotation;
      }
      final over = _hitBin(d.focalPoint);
      if (over != overBin) HapticFeedback.lightImpact();
      overBin = over;
    }),
    onScaleEnd: (_) => setState(() {
      if (overBin) e.layers.remove(l);
      dragging = null;
      overBin = false;
    }),
    child: Padding(padding: const EdgeInsets.all(8), child: child),
  );

  void _addText() {
    final l = EditLayer(nextId++, sticker: false, value: '', pos: const Offset(.5, .42));
    tc.text = '';
    setState(() {
      typing = l;
      typingBefore = null;
    });
  }

  void _editText(EditLayer l) {
    tc.text = l.value;
    setState(() {
      typing = l;
      typingBefore = l.copy();
    });
  }

  void _textDone() {
    final l = typing!;
    final t = tc.text.trim();
    final snap = e.copy();
    if (typingBefore != null) {
      // undo should bring back the old text
      final i = snap.layers.indexWhere((x) => x.id == l.id);
      if (i >= 0) snap.layers[i] = typingBefore!.copy();
    }
    undo.add(snap);
    setState(() {
      if (t.isEmpty) {
        e.layers.removeWhere((x) => x.id == l.id);
      } else {
        l.value = t;
        if (!e.layers.any((x) => x.id == l.id)) e.layers.add(l);
      }
      typing = null;
    });
  }

  void _textCancel() {
    final b = typingBefore;
    if (b != null) {
      final i = e.layers.indexWhere((x) => x.id == b.id);
      if (i >= 0) e.layers[i] = b;
    }
    setState(() => typing = null);
  }

  Future<void> _stickers() async {
    final s = await showUmiSheet<String>(
      context,
      (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Stickers', style: ds(20, c: UC.ink)),
          const SizedBox(height: 4),
          Text(
            'Drag to place, pinch to resize',
            style: ts(12.5, w: FontWeight.w600, c: UC.muted),
          ),
          const SizedBox(height: 10),
          Flexible(
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 6,
              children: [
                for (final s in _stickerSet)
                  InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(ctx, s),
                    child: Center(child: Text(s, style: const TextStyle(fontSize: 32))),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
    if (s == null) return;
    _save();
    final n = e.layers.where((l) => l.sticker).length;
    setState(() => e.layers.add(EditLayer(nextId++, sticker: true, value: s, pos: Offset(.5 + (n % 3 - 1) * .12, .45 + (n % 2) * .08))));
  }

  // ---- canvas ------------------------------------------------------------

  Widget _canvas(Size size) {
    final layersLive = tool == _Tool.none;
    Widget c = EditedPhoto(
      e,
      wrap: layersLive ? _wrap : null,
      hide: typing?.id,
      overlay: tool == _Tool.crop ? const IgnorePointer(child: CustomPaint(painter: _GridPainter())) : null,
    );
    if (tool == _Tool.crop) {
      c = GestureDetector(
        onScaleStart: (_) => z0 = e.zoom,
        onScaleUpdate: (d) => setState(() {
          e.zoom = (z0 * d.scale).clamp(1, 5);
          final lim = (e.zoom - 1) / 2 + .0001;
          e.pan = Offset((e.pan.dx + d.focalPointDelta.dx / size.width).clamp(-lim, lim), (e.pan.dy + d.focalPointDelta.dy / size.height).clamp(-lim, lim));
        }),
        onDoubleTap: () => setState(() {
          e.zoom = 1;
          e.pan = Offset.zero;
        }),
        child: c,
      );
    } else if (tool == _Tool.draw) {
      Offset f(Offset p) => Offset(p.dx / size.width, p.dy / size.height);
      c = GestureDetector(
        onPanStart: (d) => setState(() => e.strokes.add(EditStroke([f(d.localPosition)], color: pen, width: penW, brush: brush))),
        onPanUpdate: (d) => setState(() => e.strokes.last.pts.add(f(d.localPosition))),
        child: c,
      );
    }
    return c;
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final title = switch (tool) {
      _Tool.crop => e.angle.round() != 0 ? 'Straighten ${e.angle.round()}°' : 'Crop',
      _Tool.adjust => 'Adjust',
      _Tool.filter => 'Filters',
      _Tool.draw => 'Draw',
      _Tool.none => 'Edit',
    };
    return PopScope(
      canPop: tool == _Tool.none && typing == null,
      onPopInvokedWithResult: (did, _) {
        if (did) return;
        typing != null ? _textCancel() : _cancel();
      },
      child: Scaffold(
        backgroundColor: UC.bg,
        resizeToAvoidBottomInset: false,
        body: Stack(
          children: [
            Column(
              children: [
                // top bar
                Padding(
                  padding: EdgeInsets.fromLTRB(12, pad.top + 8, 12, 6),
                  child: Row(
                    children: [
                      _Circle(icon: Icons.close_rounded, label: 'Close', onTap: () => tool == _Tool.none ? Navigator.pop(context) : _cancel()),
                      const SizedBox(width: 8),
                      _Circle(icon: Icons.undo_rounded, label: 'Undo', onTap: undo.isEmpty || tool != _Tool.none ? null : _undo),
                      Expanded(
                        child: Text(
                          title,
                          textAlign: TextAlign.center,
                          style: ts(17, w: FontWeight.w800, c: UC.ink),
                        ),
                      ),
                      AnimatedOpacity(
                        duration: const Duration(milliseconds: 160),
                        opacity: tool == _Tool.none ? 1 : 0,
                        child: IgnorePointer(
                          ignoring: tool != _Tool.none,
                          child: Material(
                            color: UC.primary,
                            borderRadius: BorderRadius.circular(99),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(99),
                              onTap: () => widget.onNext(context, e),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                                child: Text(
                                  'Next',
                                  style: ts(14.5, w: FontWeight.w800, c: Colors.white),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                // canvas
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, k) {
                      final maxW = k.maxWidth - 24, maxH = k.maxHeight - 16;
                      var w = maxW, h = w / e.ratio;
                      if (h > maxH) {
                        h = maxH;
                        w = h * e.ratio;
                      }
                      return Stack(
                        children: [
                          Center(
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              curve: Curves.easeOutCubic,
                              width: w,
                              height: h,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .08), blurRadius: 18, offset: const Offset(0, 6))],
                              ),
                              child: ClipRRect(borderRadius: BorderRadius.circular(14), child: _canvas(Size(w, h))),
                            ),
                          ),
                          if (dragging != null)
                            Positioned(
                              left: 0,
                              right: 0,
                              bottom: 14,
                              child: Center(
                                child: AnimatedContainer(
                                  key: binKey,
                                  duration: const Duration(milliseconds: 140),
                                  width: overBin ? 62 : 50,
                                  height: overBin ? 62 : 50,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: overBin ? const Color(0xFFE5484D) : Colors.black.withValues(alpha: .55),
                                    border: Border.all(color: Colors.white, width: 2),
                                  ),
                                  child: const Icon(Icons.delete_outline_rounded, color: Colors.white),
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: pad.bottom + 8),
                    child: _panel(),
                  ),
                ),
              ],
            ),
            if (typing != null) Positioned.fill(child: _textEditor()),
          ],
        ),
      ),
    );
  }

  // ---- bottom panels -----------------------------------------------------

  Widget _panel() => switch (tool) {
    _Tool.crop => _cropPanel(),
    _Tool.adjust => _adjustPanel(),
    _Tool.filter => _filterPanel(),
    _Tool.draw => _drawPanel(),
    _Tool.none => _toolsRow(),
  };

  Widget _toolsRow() {
    final tools = [
      (Icons.crop_rotate_rounded, 'Crop', () => _open(_Tool.crop)),
      (Icons.tune_rounded, 'Adjust', () => _open(_Tool.adjust)),
      (Icons.auto_awesome_outlined, 'Filter', () => _open(_Tool.filter)),
      (Icons.text_fields_rounded, 'Text', _addText),
      (Icons.emoji_emotions_outlined, 'Stickers', _stickers),
      (Icons.gesture_rounded, 'Draw', () => _open(_Tool.draw)),
    ];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (e.layers.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text(
              'Drag to move · pinch to resize · drop on the bin to remove',
              style: ts(11.5, w: FontWeight.w600, c: UC.muted),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              for (final t in tools)
                Expanded(
                  child: Semantics(
                    button: true,
                    label: t.$2,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: t.$3,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Column(
                          children: [
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(color: UC.surface, shape: BoxShape.circle),
                              child: Icon(t.$1, size: 22, color: UC.ink),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              t.$2,
                              style: ts(11.5, w: FontWeight.w700, c: UC.ink),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _bar({Widget? center}) => Padding(
    padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
    child: Row(
      children: [
        _Circle(icon: Icons.close_rounded, label: 'Cancel', onTap: _cancel),
        Expanded(child: Center(child: center)),
        _Circle(icon: Icons.check_rounded, label: 'Apply', onTap: _apply, filled: true),
      ],
    ),
  );

  Widget _cropPanel() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            _Circle(
              icon: Icons.rotate_90_degrees_ccw_outlined,
              label: 'Rotate',
              onTap: () => setState(() {
                e.turns = (e.turns + 3) % 4;
                if (e.ratioIx == 0) e.ratio = _ratioFor(0);
              }),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _Ruler(angle: e.angle, onChanged: (v) => setState(() => e.angle = v), onReset: () => setState(() => e.angle = 0)),
            ),
            const SizedBox(width: 10),
            _Circle(icon: Icons.flip_rounded, label: 'Flip', onTap: () => setState(() => e.flip = !e.flip)),
          ],
        ),
      ),
      const SizedBox(height: 12),
      Container(
        margin: const EdgeInsets.symmetric(horizontal: 12),
        padding: const EdgeInsets.only(top: 12, bottom: 10),
        decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(22)),
        child: Column(
          children: [
            SizedBox(
              height: 66,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                children: [
                  for (final (i, r) in cropRatios.indexed)
                    _RatioChip(
                      label: r.$1,
                      ratio: r.$2,
                      on: e.ratioIx == i,
                      onTap: () => setState(() {
                        e.ratioIx = i;
                        e.ratio = _ratioFor(i);
                      }),
                    ),
                ],
              ),
            ),
            Divider(height: 14, indent: 16, endIndent: 16, color: UC.line),
            _bar(
              center: TextButton(
                onPressed: _resetCrop,
                child: Text(
                  'Reset',
                  style: ts(14, w: FontWeight.w700, c: UC.ink),
                ),
              ),
            ),
          ],
        ),
      ),
    ],
  );

  Widget _adjustPanel() {
    final zeroMin = adjKey == 'fade' || adjKey == 'vignette';
    final v = e.get(adjKey);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            children: [
              SizedBox(
                width: 40,
                child: Text(
                  '${(v * 100).round()}',
                  textAlign: TextAlign.center,
                  style: ts(13, w: FontWeight.w800, c: UC.ink),
                ),
              ),
              Expanded(
                child: SliderTheme(
                  data: SliderThemeData(
                    activeTrackColor: UC.primary,
                    inactiveTrackColor: UC.line,
                    thumbColor: UC.primary,
                    overlayColor: UC.primary.withValues(alpha: .12),
                    trackHeight: 3,
                  ),
                  child: Slider(min: zeroMin ? 0 : -1, max: 1, value: v.clamp(zeroMin ? 0 : -1, 1), onChanged: (x) => setState(() => e.adj[adjKey] = x)),
                ),
              ),
              IconButton(
                tooltip: 'Reset $adjKey',
                onPressed: () => setState(() => e.adj.remove(adjKey)),
                icon: Icon(Icons.restart_alt_rounded, color: UC.muted, size: 20),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 78,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10),
            children: [
              for (final a in _adjust)
                GestureDetector(
                  onTap: () => setState(() => adjKey = a.$1),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    child: Column(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: adjKey == a.$1 ? UC.primary.withValues(alpha: .1) : UC.surface,
                            border: Border.all(color: adjKey == a.$1 ? UC.primary : Colors.transparent, width: 1.6),
                          ),
                          child: Icon(a.$3, size: 21, color: adjKey == a.$1 ? UC.primary : UC.ink),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              a.$2,
                              style: ts(11, w: FontWeight.w700, c: adjKey == a.$1 ? UC.primary : UC.ink),
                            ),
                            if (e.get(a.$1) != 0) ...[
                              const SizedBox(width: 3),
                              Container(
                                width: 5,
                                height: 5,
                                decoration: BoxDecoration(color: UC.primary, shape: BoxShape.circle),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        _bar(),
      ],
    );
  }

  Widget _filterPanel() => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        height: 96,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          itemCount: photoFilters.length,
          separatorBuilder: (_, _) => const SizedBox(width: 10),
          itemBuilder: (_, i) {
            final m = photoFilters[i].$2;
            Widget thumb = fadeInAsset(e.img, w: 64, h: 64);
            if (m != null) thumb = ColorFiltered(colorFilter: ColorFilter.matrix(m), child: thumb);
            final on = e.filter == i;
            return GestureDetector(
              onTap: () => setState(() => e.filter = i),
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 64,
                    height: 64,
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: on ? UC.primary : Colors.transparent, width: 2),
                    ),
                    child: ClipRRect(borderRadius: BorderRadius.circular(11), child: thumb),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    photoFilters[i].$1,
                    style: ts(11.5, w: on ? FontWeight.w800 : FontWeight.w600, c: on ? UC.primary : UC.ink),
                  ),
                ],
              ),
            );
          },
        ),
      ),
      _bar(),
    ],
  );

  Widget _drawPanel() {
    const brushes = [(Icons.edit_rounded, 'Pen'), (Icons.brush_rounded, 'Marker'), (Icons.auto_awesome_rounded, 'Neon')];
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Row(
            children: [
              for (final (i, b) in brushes.indexed)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    label: Text(b.$2),
                    avatar: Icon(b.$1, size: 16, color: brush == i ? Colors.white : UC.ink),
                    selected: brush == i,
                    showCheckmark: false,
                    selectedColor: UC.primary,
                    backgroundColor: UC.surface,
                    side: BorderSide.none,
                    labelStyle: ts(12.5, w: FontWeight.w700, c: brush == i ? Colors.white : UC.ink),
                    onSelected: (_) => setState(() => brush = i),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
          child: Row(
            children: [
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: UC.ink, shape: BoxShape.circle),
              ),
              Expanded(
                child: Slider(min: .005, max: .035, value: penW, activeColor: UC.primary, inactiveColor: UC.line, onChanged: (v) => setState(() => penW = v)),
              ),
              Container(
                width: 16,
                height: 16,
                decoration: BoxDecoration(color: UC.ink, shape: BoxShape.circle),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        _Swatches(value: pen, onPick: (c) => setState(() => pen = c)),
        _bar(
          center: TextButton.icon(
            onPressed: e.strokes.isEmpty ? null : () => setState(() => e.strokes.removeLast()),
            icon: Icon(Icons.undo_rounded, size: 18, color: e.strokes.isEmpty ? UC.muted : UC.ink),
            label: Text(
              'Undo stroke',
              style: ts(13.5, w: FontWeight.w700, c: e.strokes.isEmpty ? UC.muted : UC.ink),
            ),
          ),
        ),
      ],
    );
  }

  // ---- text editor -------------------------------------------------------

  Widget _textEditor() {
    final l = typing!;
    const fonts = ['Modern', 'Display', 'Classic', 'Typewriter'];
    final align = [TextAlign.center, TextAlign.left, TextAlign.right][l.align];
    final c = Color(l.color);
    final size = MediaQuery.sizeOf(context);
    final kb = MediaQuery.viewInsetsOf(context).bottom;
    Widget pill(IconData i, String label, VoidCallback onTap) => IconButton(
      tooltip: label,
      onPressed: onTap,
      icon: Icon(i, color: Colors.white),
    );
    return BackdropFilter(
      filter: ui.ImageFilter.blur(sigmaX: 14, sigmaY: 14),
      child: Material(
        color: Colors.black.withValues(alpha: .72),
        child: Padding(
          padding: EdgeInsets.only(top: MediaQuery.paddingOf(context).top + 6, bottom: math.max(kb, MediaQuery.paddingOf(context).bottom) + 8),
          child: Column(
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: _textCancel,
                    child: Text(
                      'Cancel',
                      style: ts(15, w: FontWeight.w700, c: Colors.white),
                    ),
                  ),
                  const Spacer(),
                  pill(
                    [Icons.format_align_center_rounded, Icons.format_align_left_rounded, Icons.format_align_right_rounded][l.align],
                    'Alignment',
                    () => setState(() => l.align = (l.align + 1) % 3),
                  ),
                  pill(
                    l.style == 0 ? Icons.text_format_rounded : Icons.format_color_fill_rounded,
                    'Text background',
                    () => setState(() => l.style = (l.style + 1) % 3),
                  ),
                  const SizedBox(width: 4),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Material(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(99),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(99),
                        onTap: _textDone,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 9),
                          child: Text(
                            'Done',
                            style: ts(14.5, w: FontWeight.w800, c: const Color(0xFF111111)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(
                height: 44,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  children: [
                    for (final (i, f) in fonts.indexed)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: GestureDetector(
                          onTap: () => setState(() => l.font = i),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: l.font == i ? Colors.white : Colors.transparent,
                              borderRadius: BorderRadius.circular(99),
                              border: Border.all(color: Colors.white.withValues(alpha: .7)),
                            ),
                            child: Text(
                              f,
                              style: layerFont(EditLayer(0, sticker: false, value: '', font: i, color: l.font == i ? 0xFF111111 : 0xFFFFFFFF, style: 2), 14),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minWidth: 60, maxWidth: size.width * .86),
                    child: IntrinsicWidth(
                      child: Container(
                        padding: l.style == 0 ? EdgeInsets.zero : const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: l.style == 0
                            ? null
                            : BoxDecoration(color: l.style == 1 ? c : Colors.black.withValues(alpha: .5), borderRadius: BorderRadius.circular(12)),
                        child: TextField(
                          controller: tc,
                          autofocus: true,
                          maxLines: null,
                          maxLength: 120,
                          textAlign: align,
                          cursorColor: l.style == 1 ? onFill(c) : Colors.white,
                          style: layerFont(l, 30),
                          onChanged: (_) => setState(() {}),
                          decoration: InputDecoration(
                            isCollapsed: true,
                            border: InputBorder.none,
                            counterText: '',
                            hintText: 'Type something',
                            hintStyle: layerFont(l, 30).copyWith(color: Colors.white.withValues(alpha: .5)),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              _Swatches(value: l.color, onPick: (v) => setState(() => l.color = v), dark: true),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------

class _Circle extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool filled;
  const _Circle({required this.icon, required this.label, required this.onTap, this.filled = false});
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: filled ? UC.primary : UC.surface,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onTap,
        child: SizedBox(
          width: 42,
          height: 42,
          child: Icon(icon, size: 21, color: filled ? Colors.white : (onTap == null ? UC.muted.withValues(alpha: .5) : UC.ink)),
        ),
      ),
    ),
  );
}

class _RatioChip extends StatelessWidget {
  final String label;
  final double ratio;
  final bool on;
  final VoidCallback onTap;
  const _RatioChip({required this.label, required this.ratio, required this.on, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final col = on ? UC.primary : UC.ink;
    final (w, h) = ratio == 0 ? (0.0, 0.0) : (ratio >= 1 ? (20.0, 20 / ratio) : (20 * ratio, 20.0));
    return GestureDetector(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: on ? UC.primary.withValues(alpha: .1) : UC.card,
                shape: BoxShape.circle,
                border: Border.all(color: on ? UC.primary : UC.line, width: 1.4),
              ),
              child: Center(
                child: ratio == 0
                    ? Icon(Icons.crop_free_rounded, size: 20, color: col)
                    : Container(
                        width: w,
                        height: h,
                        decoration: BoxDecoration(
                          color: col.withValues(alpha: on ? .9 : .75),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: ts(11, w: on ? FontWeight.w800 : FontWeight.w600, c: col),
            ),
          ],
        ),
      ),
    );
  }
}

class _Swatches extends StatelessWidget {
  final int value;
  final ValueChanged<int> onPick;
  final bool dark;
  const _Swatches({required this.value, required this.onPick, this.dark = false});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: 44,
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      children: [
        for (final s in _swatches)
          GestureDetector(
            onTap: () => onPick(s),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 140),
              margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 6),
              width: value == s ? 32 : 28,
              height: value == s ? 32 : 28,
              decoration: BoxDecoration(
                color: Color(s),
                shape: BoxShape.circle,
                border: Border.all(color: value == s ? (dark ? Colors.white : UC.primary) : (dark ? Colors.white54 : UC.line), width: value == s ? 3 : 1.5),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Straighten ruler: drag sideways to tilt the photo, double tap to reset.
class _Ruler extends StatelessWidget {
  final double angle;
  final ValueChanged<double> onChanged;
  final VoidCallback onReset;
  const _Ruler({required this.angle, required this.onChanged, required this.onReset});
  @override
  Widget build(BuildContext context) => Semantics(
    slider: true,
    label: 'Straighten',
    value: '${angle.round()} degrees',
    child: GestureDetector(
      onHorizontalDragUpdate: (d) => onChanged((angle - d.delta.dx / 6).clamp(-45, 45)),
      onDoubleTap: onReset,
      child: Container(
        height: 42,
        decoration: BoxDecoration(color: UC.surface, borderRadius: BorderRadius.circular(99)),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: CustomPaint(painter: _RulerPainter(angle, UC.ink, UC.primary), size: Size.infinite),
        ),
      ),
    ),
  );
}

class _RulerPainter extends CustomPainter {
  final double angle;
  final Color ink, accent;
  _RulerPainter(this.angle, this.ink, this.accent);
  @override
  void paint(Canvas c, Size s) {
    final cx = s.width / 2, cy = s.height / 2;
    for (var d = -45; d <= 45; d++) {
      final x = cx + (d - angle) * 6;
      if (x < 6 || x > s.width - 6) continue;
      final big = d % 5 == 0;
      final fade = 1 - ((x - cx).abs() / cx).clamp(0, 1) * .8;
      final p = Paint()
        ..color = ink.withValues(alpha: (big ? .55 : .28) * fade)
        ..strokeWidth = d == 0 ? 2 : 1;
      final h = d == 0 ? 18.0 : (big ? 13.0 : 8.0);
      c.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), p);
    }
    c.drawLine(
      Offset(cx, cy - 13),
      Offset(cx, cy + 13),
      Paint()
        ..color = accent
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(_RulerPainter o) => o.angle != angle || o.ink != ink;
}

/// Rule-of-thirds grid shown while cropping.
class _GridPainter extends CustomPainter {
  const _GridPainter();
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = Colors.white.withValues(alpha: .7)
      ..strokeWidth = 1;
    for (var i = 1; i < 3; i++) {
      c.drawLine(Offset(s.width * i / 3, 0), Offset(s.width * i / 3, s.height), p);
      c.drawLine(Offset(0, s.height * i / 3), Offset(s.width, s.height * i / 3), p);
    }
    c.drawRect(
      Offset.zero & s,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
  }

  @override
  bool shouldRepaint(_GridPainter o) => false;
}
