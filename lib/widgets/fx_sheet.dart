import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

import '../live/fx.dart';
import '../theme.dart';

/// Filters sheet: a carousel of categories (Makeup, Beauty, Masks, Looks). Tapping one
/// opens its filters as a second carousel, one by one. Used before going live and
/// during the live. Changes apply to the camera straight away.
Future<void> showFxSheet(BuildContext context, {FxCat? open}) => showModalBottomSheet(
  context: context,
  backgroundColor: Colors.transparent,
  barrierColor: Colors.transparent, // keep the camera visible while picking
  isScrollControlled: true,
  builder: (_) => FxSheet(open: open),
);

class FxSheet extends StatefulWidget {
  final FxCat? open;
  const FxSheet({super.key, this.open});
  @override
  State<FxSheet> createState() => _FxSheetState();
}

class _FxSheetState extends State<FxSheet> {
  final fx = LiveFx.I;
  late FxCat? cat = widget.open;

  @override
  void initState() {
    super.initState();
    fx.load();
  }

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    return ListenableBuilder(
      listenable: fx,
      builder: (context, _) => Container(
        padding: EdgeInsets.fromLTRB(0, 10, 0, pad.bottom + 14),
        decoration: BoxDecoration(
          color: UC.inkA(.98),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(9)),
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutCubic,
              alignment: Alignment.bottomCenter,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                switchInCurve: Curves.easeOutCubic,
                transitionBuilder: (child, a) => FadeTransition(
                  opacity: a,
                  child: SlideTransition(
                    position: Tween(begin: const Offset(0, .06), end: Offset.zero).animate(a),
                    child: child,
                  ),
                ),
                child: cat == null
                    ? _Home(key: const ValueKey('home'), onOpen: (c) => setState(() => cat = c))
                    : _CatPage(key: ValueKey(cat), cat: cat!, onBack: () => setState(() => cat = null)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _note(LiveFx fx) {
  if (fx.native && !fx.engineFailed) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
    child: Text(
      fx.engineFailed
          ? 'Filters could not start on this phone, so your live is shown without them.'
          : 'Preview only here. On Android phones viewers see your filters too.',
      textAlign: TextAlign.center,
      style: ts(11.5, w: FontWeight.w600, c: Colors.white60),
    ),
  );
}

/// Scales carousel pages down the further they are from the centre.
Widget _carouselItem(PageController c, int i, Widget child, {double min = .78}) => AnimatedBuilder(
  animation: c,
  builder: (_, child) {
    var page = c.initialPage.toDouble();
    if (c.hasClients && c.position.haveDimensions) page = c.page ?? page;
    final d = (page - i).abs().clamp(0.0, 1.0);
    return Transform.scale(scale: 1 - (1 - min) * d, child: Opacity(opacity: 1 - .35 * d, child: child));
  },
  child: child,
);

// ---------------- categories ----------------

class _Home extends StatefulWidget {
  final ValueChanged<FxCat> onOpen;
  const _Home({super.key, required this.onOpen});
  @override
  State<_Home> createState() => _HomeState();
}

class _HomeState extends State<_Home> {
  final pages = PageController(viewportFraction: .34, initialPage: FxCat.beauty.index);

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fx = LiveFx.I;
    final s = fx.settings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 76,
              child: s.any
                  ? TextButton(
                      onPressed: () => fx.set(const FxSettings()),
                      child: Text('Reset', style: ts(13, w: FontWeight.w800, c: UC.gold)),
                    )
                  : null,
            ),
            Expanded(
              child: Text(
                'FILTERS',
                textAlign: TextAlign.center,
                style: ts(14, w: FontWeight.w800, c: Colors.white).copyWith(letterSpacing: 1.4),
              ),
            ),
            SizedBox(
              width: 76,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.close_rounded, color: Colors.white, size: 26),
              ),
            ),
          ],
        ),
        _note(fx),
        SizedBox(
          height: 168,
          child: PageView.builder(
            controller: pages,
            itemCount: FxCat.values.length,
            onPageChanged: (_) => HapticFeedback.selectionClick(),
            itemBuilder: (_, i) {
              final c = FxCat.values[i];
              final n = c.applied(s);
              return _carouselItem(
                pages,
                i,
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => widget.onOpen(c),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 96,
                        height: 96,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: .08),
                          shape: BoxShape.circle,
                          border: Border.all(color: n > 0 ? UC.primary : Colors.transparent, width: 2),
                        ),
                        child: SvgPicture.asset(c.art),
                      ),
                      const SizedBox(height: 8),
                      Text(c.label, style: ts(15, w: FontWeight.w800, c: Colors.white)),
                      const SizedBox(height: 2),
                      Text(
                        n > 0 ? '$n Applied' : 'Off',
                        style: ts(11.5, w: FontWeight.w700, c: n > 0 ? Colors.white70 : Colors.white38),
                      ),
                    ],
                  ),
                ),
                min: .8,
              );
            },
          ),
        ),
      ],
    );
  }
}

// ---------------- one category ----------------

/// One filter in a category carousel.
class _Item {
  final String id, label;
  final Widget Function(bool on) art;
  final bool Function(FxSettings) active;
  final FxSettings Function(FxSettings) pick;
  final FxDial? dial;
  const _Item(this.id, this.label, this.art, this.active, this.pick, {this.dial});
}

Widget _round(Widget child, {required bool on, Color? fill}) => Container(
  width: 62,
  height: 62,
  alignment: Alignment.center,
  clipBehavior: Clip.antiAlias,
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    color: fill ?? (on ? UC.primary.withValues(alpha: .32) : Colors.white.withValues(alpha: .1)),
  ),
  child: child,
);

List<_Item> _items(FxCat cat) {
  _Item off(FxCat c) => _Item(
    'off',
    'Off',
    (on) => _round(const Icon(Icons.block_rounded, color: Colors.white70, size: 26), on: false),
    (s) => c.applied(s) == 0,
    c.clear,
  );
  _Item dial(FxDial d) => _Item(
    d.id,
    d.label,
    (on) => _round(Icon(d.icon, color: Colors.white, size: 26), on: on),
    (s) => d.get(s) > 0,
    (s) => d.get(s) > 0 ? s : d.put(s, d.start),
    dial: d,
  );
  switch (cat) {
    case FxCat.beauty:
      return [off(cat), for (final d in kBeautyDials) dial(d)];
    case FxCat.makeup:
      return [
        off(cat),
        for (final d in kMakeupDials) dial(d),
        for (final m in kMakeupLooks)
          _Item(
            m.id,
            m.label,
            (on) => _round(
              const Icon(Icons.brush_rounded, color: Colors.white, size: 24),
              on: on,
              fill: Color.lerp(UC.accent, UC.primary, m.lips / (m.lips + m.blush))!.withValues(alpha: on ? .95 : .55),
            ),
            (s) => s.lips == m.lips && s.blush == m.blush,
            (s) => s.copyWith(lips: m.lips, blush: m.blush),
          ),
      ];
    case FxCat.masks:
      return [
        for (final st in kStickers)
          _Item(
            st.id,
            st.label,
            (on) => _round(
              st.icon == null
                  ? const Icon(Icons.block_rounded, color: Colors.white70, size: 26)
                  : Padding(padding: const EdgeInsets.all(9), child: Image.asset(st.icon!, fit: BoxFit.contain)),
              on: on,
              // light backdrop so dark masks (nose, mustache) stay visible
              fill: st.icon == null ? null : (on ? const Color(0xFFFDE8EE) : const Color(0xFFEDE6EF)),
            ),
            (s) => s.sticker == st.id,
            (s) => s.copyWith(sticker: st.id),
          ),
      ];
    case FxCat.looks:
      return [
        for (final l in kLooks)
          _Item(
            l.id,
            l.label,
            (on) {
              Widget thumb = Image.asset('assets/img/ava.jpg', width: 62, height: 62, fit: BoxFit.cover);
              if (l.matrix != null) thumb = ColorFiltered(colorFilter: ColorFilter.matrix(l.matrix!), child: thumb);
              return ClipOval(child: thumb);
            },
            (s) => s.look == l.id,
            (s) => s.copyWith(look: l.id),
          ),
      ];
  }
}

class _CatPage extends StatefulWidget {
  final FxCat cat;
  final VoidCallback onBack;
  const _CatPage({super.key, required this.cat, required this.onBack});
  @override
  State<_CatPage> createState() => _CatPageState();
}

class _CatPageState extends State<_CatPage> {
  final fx = LiveFx.I;
  late final items = _items(widget.cat);
  late int sel;
  late final PageController pages;

  // masks and looks apply as you swipe; beauty and makeup apply on tap, so swiping
  // past "Off" doesn't wipe everything
  bool get swipeApplies => widget.cat == FxCat.masks || widget.cat == FxCat.looks;

  @override
  void initState() {
    super.initState();
    final s = fx.settings;
    if (swipeApplies) {
      sel = items.indexWhere((it) => it.active(s)).clamp(0, items.length - 1);
    } else {
      final on = items.indexWhere((it) => it.dial != null && it.active(s));
      sel = on >= 0 ? on : 1;
    }
    pages = PageController(viewportFraction: .2, initialPage: sel);
  }

  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  void _select(int i, {required bool apply}) {
    HapticFeedback.selectionClick();
    setState(() => sel = i);
    if (apply) fx.set(items[i].pick(fx.settings));
  }

  @override
  Widget build(BuildContext context) {
    final s = fx.settings;
    final it = items[sel];
    final d = it.dial;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            SizedBox(
              width: 76,
              child: IconButton(
                tooltip: 'Back',
                onPressed: widget.onBack,
                icon: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 30),
              ),
            ),
            Expanded(
              child: Text(
                widget.cat.label.toUpperCase(),
                textAlign: TextAlign.center,
                style: ts(14, w: FontWeight.w800, c: Colors.white).copyWith(letterSpacing: 1.4),
              ),
            ),
            SizedBox(
              width: 76,
              child: TextButton(
                onPressed: widget.cat.applied(s) > 0 ? () => fx.set(widget.cat.clear(s)) : null,
                child: Text(
                  'Reset',
                  style: ts(13, w: FontWeight.w800, c: widget.cat.applied(s) > 0 ? UC.gold : Colors.white38),
                ),
              ),
            ),
          ],
        ),
        _note(fx),
        // strength slider for the filter in the middle
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          child: d == null
              ? const SizedBox(height: 4, width: double.infinity)
              : Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 16, 4),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 74,
                        child: Text(d.label, style: ts(12.5, w: FontWeight.w700, c: Colors.white)),
                      ),
                      Expanded(
                        child: SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            activeTrackColor: UC.primary,
                            inactiveTrackColor: Colors.white24,
                            thumbColor: Colors.white,
                            overlayShape: SliderComponentShape.noOverlay,
                            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 9),
                          ),
                          child: Slider(value: d.get(s), onChanged: (v) => fx.set(d.put(fx.settings, v))),
                        ),
                      ),
                      SizedBox(
                        width: 34,
                        child: Text(
                          '${(d.get(s) * 100).round()}',
                          textAlign: TextAlign.right,
                          style: ts(12, w: FontWeight.w800, c: Colors.white70),
                        ),
                      ),
                    ],
                  ),
                ),
        ),
        SizedBox(
          height: 112,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // fixed ring in the middle: whatever sits in it is the chosen filter
              Positioned(
                top: 2,
                child: IgnorePointer(
                  child: Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2.5),
                    ),
                  ),
                ),
              ),
              PageView.builder(
                controller: pages,
                itemCount: items.length,
                onPageChanged: (i) => _select(i, apply: swipeApplies),
                itemBuilder: (_, i) {
                  final item = items[i];
                  final on = item.active(s);
                  return _carouselItem(
                    pages,
                    i,
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        if (i != sel) pages.animateToPage(i, duration: const Duration(milliseconds: 260), curve: Curves.easeOutCubic);
                        _select(i, apply: true);
                      },
                      child: Column(
                        children: [
                          const SizedBox(height: 7),
                          item.art(on),
                          const SizedBox(height: 8),
                          Text(
                            item.label,
                            maxLines: 1,
                            overflow: TextOverflow.fade,
                            softWrap: false,
                            style: ts(11.5, w: FontWeight.w800, c: i == sel ? Colors.white : Colors.white70),
                          ),
                          const SizedBox(height: 4),
                          Container(
                            width: 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: on && item.id != 'off' && item.id != 'none' ? UC.primary : Colors.transparent,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ],
                      ),
                    ),
                    min: .82,
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}
