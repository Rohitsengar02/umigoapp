import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../data/photo_edit.dart';
import '../theme.dart';
import 'skeleton.dart';

/// Filter presets: name and colour matrix (null = no change).
const photoFilters = <(String, List<double>?)>[
  ('Normal', null),
  ('Warm', [1.15, 0, 0, 0, 12, 0, 1.02, 0, 0, 4, 0, 0, .88, 0, -6, 0, 0, 0, 1, 0]),
  ('Cool', [.9, 0, 0, 0, -4, 0, 1.0, 0, 0, 2, 0, 0, 1.15, 0, 10, 0, 0, 0, 1, 0]),
  ('Mono', [.33, .59, .11, 0, 0, .33, .59, .11, 0, 0, .33, .59, .11, 0, 0, 0, 0, 0, 1, 0]),
  ('Vivid', [1.35, -.2, -.15, 0, 0, -.12, 1.3, -.18, 0, 0, -.12, -.2, 1.32, 0, 0, 0, 0, 0, 1, 0]),
  ('Fade', [.85, .1, .05, 0, 22, .05, .85, .1, 0, 22, .05, .1, .85, 0, 22, 0, 0, 0, 1, 0]),
  ('Rose', [1.12, .05, 0, 0, 10, 0, .95, 0, 0, 0, .04, 0, 1.0, 0, 8, 0, 0, 0, 1, 0]),
  ('Noir', [.45, .7, .15, 0, -30, .45, .7, .15, 0, -30, .45, .7, .15, 0, -30, 0, 0, 0, 1, 0]),
  ('Golden', [1.2, .08, 0, 0, 14, .05, 1.08, 0, 0, 8, 0, 0, .78, 0, -10, 0, 0, 0, 1, 0]),
];

const _id = <double>[1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0];

/// a after b, for 4x5 colour matrices.
List<double> _mul(List<double> a, List<double> b) {
  final r = List<double>.filled(20, 0);
  for (var i = 0; i < 4; i++) {
    for (var j = 0; j < 5; j++) {
      var s = j == 4 ? a[i * 5 + 4] : 0.0;
      for (var k = 0; k < 4; k++) {
        s += a[i * 5 + k] * b[k * 5 + j];
      }
      r[i * 5 + j] = s;
    }
  }
  return r;
}

/// Filter plus Adjust sliders in one matrix, or null when nothing changed.
List<double>? photoMatrix(PhotoEdit e) {
  var m = photoFilters[e.filter].$2 ?? _id;
  var changed = photoFilters[e.filter].$2 != null;
  final b = e.get('brightness'), c = e.get('contrast'), s = e.get('saturation'), w = e.get('warmth'), f = e.get('fade');
  if (s != 0) {
    final v = 1 + s;
    const lr = .2126, lg = .7152, lb = .0722;
    m = _mul([
      lr * (1 - v) + v, lg * (1 - v), lb * (1 - v), 0, 0, //
      lr * (1 - v), lg * (1 - v) + v, lb * (1 - v), 0, 0,
      lr * (1 - v), lg * (1 - v), lb * (1 - v) + v, 0, 0,
      0, 0, 0, 1, 0,
    ], m);
    changed = true;
  }
  if (c != 0) {
    final k = 1 + c * .6, o = 128 * (1 - k);
    m = _mul([k, 0, 0, 0, o, 0, k, 0, 0, o, 0, 0, k, 0, o, 0, 0, 0, 1, 0], m);
    changed = true;
  }
  if (b != 0 || w != 0) {
    m = _mul([1, 0, 0, 0, b * 60 + w * 22, 0, 1, 0, 0, b * 60 + w * 6, 0, 0, 1, 0, b * 60 - w * 26, 0, 0, 0, 1, 0], m);
    changed = true;
  }
  if (f != 0) {
    final k = 1 - f * .28, o = f * 42;
    m = _mul([k, 0, 0, 0, o, 0, k, 0, 0, o, 0, 0, k, 0, o, 0, 0, 0, 1, 0], m);
    changed = true;
  }
  return changed ? m : null;
}

/// Text colour that reads on a filled pill of [bg].
Color onFill(Color bg) => bg.computeLuminance() > .55 ? const Color(0xFF111111) : Colors.white;

TextStyle layerFont(EditLayer l, double size) {
  final c = Color(l.color);
  final fg = l.style == 1 ? onFill(c) : c;
  final shadow = l.style == 0 ? const [Shadow(color: Color(0x66000000), blurRadius: 8)] : null;
  return switch (l.font) {
    1 => ds(size, c: fg).copyWith(shadows: shadow, height: 1.15),
    2 => TextStyle(fontFamily: 'serif', fontSize: size, color: fg, fontWeight: FontWeight.w600, fontStyle: FontStyle.italic, shadows: shadow, height: 1.2),
    3 => TextStyle(fontFamily: 'monospace', fontSize: size * .92, color: fg, fontWeight: FontWeight.w600, shadows: shadow, height: 1.25),
    _ => ts(size, w: FontWeight.w800, c: fg).copyWith(shadows: shadow, height: 1.2),
  };
}

/// One text or sticker layer, drawn at its own scale and rotation.
Widget layerView(EditLayer l, double canvasW) {
  final u = canvasW / 360;
  if (l.sticker) {
    return Text(l.value, style: TextStyle(fontSize: 64 * u, height: 1));
  }
  final align = [TextAlign.center, TextAlign.left, TextAlign.right][l.align];
  final c = Color(l.color);
  final text = Text(l.value, textAlign: align, style: layerFont(l, 26 * u));
  if (l.style == 0) return text;
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 12 * u, vertical: 6 * u),
    decoration: BoxDecoration(color: l.style == 1 ? c : Colors.black.withValues(alpha: .5), borderRadius: BorderRadius.circular(10 * u)),
    child: text,
  );
}

/// The photo with every edit drawn on it: crop, rotate, flip, zoom, filter,
/// adjust, vignette, drawing, text and stickers. Used by the editor, the
/// publish screens and the feed.
class EditedPhoto extends StatelessWidget {
  final PhotoEdit e;

  /// Wraps each layer, so the editor can add drag, pinch and tap.
  final Widget Function(EditLayer l, Widget child, Size canvas)? wrap;

  /// Layer being typed in the text editor, hidden from the canvas.
  final int? hide;

  /// Extra on top (crop grid, live stroke).
  final Widget? overlay;
  const EditedPhoto(this.e, {super.key, this.wrap, this.hide, this.overlay});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) {
      final w = k.maxWidth, h = k.maxHeight;
      final m = photoMatrix(e);
      Widget photo = photoBase(e, w, h);
      if (m != null) photo = ColorFiltered(colorFilter: ColorFilter.matrix(m), child: photo);
      final v = e.get('vignette');
      return ClipRect(
        child: Stack(
          fit: StackFit.expand,
          children: [
            photo,
            if (v > 0)
              IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      colors: [
                        Colors.transparent,
                        Colors.black.withValues(alpha: v * .75),
                      ],
                      stops: const [.5, 1],
                      radius: .85,
                    ),
                  ),
                ),
              ),
            if (e.strokes.isNotEmpty) IgnorePointer(child: CustomPaint(painter: StrokesPainter(e.strokes))),
            for (final l in e.layers)
              if (l.id != hide)
                Positioned(
                  key: ValueKey(l.id),
                  left: l.pos.dx * w,
                  top: l.pos.dy * h,
                  child: FractionalTranslation(
                    translation: const Offset(-.5, -.5),
                    child: Builder(
                      builder: (_) {
                        final child = Transform.rotate(
                          angle: l.rot,
                          child: Transform.scale(
                            scale: l.scale,
                            child: ConstrainedBox(
                              constraints: BoxConstraints(maxWidth: w * .9),
                              child: layerView(l, w),
                            ),
                          ),
                        );
                        return wrap?.call(l, child, Size(w, h)) ?? child;
                      },
                    ),
                  ),
                ),
            ?overlay,
          ],
        ),
      );
    },
  );
}

/// Scale that keeps a w x h frame covered after rotating by [a] radians.
double coverScale(double w, double h, double a) {
  final ca = math.cos(a).abs(), sa = math.sin(a).abs();
  return math.max((w * ca + h * sa) / w, (w * sa + h * ca) / h);
}

/// Photo only, with crop, rotate, flip and zoom applied (no colours or layers).
Widget photoBase(PhotoEdit e, double w, double h) {
  final odd = e.turns.isOdd;
  final bw = odd ? h : w, bh = odd ? w : h;
  final a = e.angle * math.pi / 180;
  Widget img = fadeInAsset(e.img, w: bw, h: bh);
  if (e.flip) img = Transform.flip(flipX: true, child: img);
  return Transform.translate(
    offset: Offset(e.pan.dx * w, e.pan.dy * h),
    child: Transform.scale(
      scale: e.zoom * coverScale(w, h, a),
      child: OverflowBox(
        minWidth: bw,
        maxWidth: bw,
        minHeight: bh,
        maxHeight: bh,
        child: Transform.rotate(angle: e.turns * math.pi / 2 + a, child: img),
      ),
    ),
  );
}

class StrokesPainter extends CustomPainter {
  final List<EditStroke> strokes;
  StrokesPainter(this.strokes);
  @override
  void paint(Canvas c, Size s) {
    for (final st in strokes) {
      if (st.pts.isEmpty) continue;
      final path = Path()..moveTo(st.pts.first.dx * s.width, st.pts.first.dy * s.height);
      for (final p in st.pts.skip(1)) {
        path.lineTo(p.dx * s.width, p.dy * s.height);
      }
      if (st.pts.length == 1) path.lineTo(st.pts.first.dx * s.width + .1, st.pts.first.dy * s.height);
      final width = st.width * s.width;
      Paint p(Color col, double wd) => Paint()
        ..color = col
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round
        ..strokeWidth = wd;
      final col = Color(st.color);
      switch (st.brush) {
        case 1:
          c.drawPath(path, p(col.withValues(alpha: .5), width * 2.2)..strokeCap = StrokeCap.square);
        case 2:
          c.drawPath(path, p(col, width * 2)..maskFilter = MaskFilter.blur(BlurStyle.normal, width));
          c.drawPath(path, p(Colors.white, width * .6));
        default:
          c.drawPath(path, p(col, width));
      }
    }
  }

  @override
  bool shouldRepaint(StrokesPainter o) => true;
}
