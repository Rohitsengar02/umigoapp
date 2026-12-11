import 'dart:ui';

/// A text or sticker placed on a photo. Position is the centre, as a fraction
/// of the canvas, so the layer lands in the same spot at any size.
class EditLayer {
  final int id;
  final bool sticker;
  String value;
  Offset pos;
  double scale, rot;
  int color; // ARGB
  int style; // text: 0 plain, 1 filled pill, 2 soft dark pill
  int font; // text: 0 modern, 1 display, 2 classic, 3 typewriter
  int align; // text: 0 centre, 1 left, 2 right
  EditLayer(
    this.id, {
    required this.sticker,
    required this.value,
    this.pos = const Offset(.5, .5),
    this.scale = 1,
    this.rot = 0,
    this.color = 0xFFFFFFFF,
    this.style = 0,
    this.font = 0,
    this.align = 0,
  });
  EditLayer copy() => EditLayer(id, sticker: sticker, value: value, pos: pos, scale: scale, rot: rot, color: color, style: style, font: font, align: align);
}

/// One finger stroke from the Draw tool, in canvas fractions.
class EditStroke {
  final List<Offset> pts;
  final int color;
  final double width; // fraction of canvas width
  final int brush; // 0 pen, 1 marker, 2 neon
  EditStroke(this.pts, {required this.color, required this.width, required this.brush});
  EditStroke copy() => EditStroke([...pts], color: color, width: width, brush: brush);
}

/// Adjust sliders, each -1..1 (vignette and fade 0..1).
const adjustKeys = ['brightness', 'contrast', 'saturation', 'warmth', 'fade', 'vignette'];

/// Everything the editor changed. Kept on the post so the feed shows the edited photo.
class PhotoEdit {
  String img;
  double natural = 4 / 5; // the photo's own width / height
  double ratio; // canvas width / height
  int ratioIx; // which crop chip is picked
  int turns = 0; // quarter turns
  double angle = 0; // straighten, degrees
  bool flip = false;
  double zoom = 1;
  Offset pan = Offset.zero; // fraction of canvas
  int filter = 0;
  Map<String, double> adj = {};
  List<EditLayer> layers = [];
  List<EditStroke> strokes = [];
  PhotoEdit(this.img, {required this.ratio, this.ratioIx = 0});

  double get(String k) => adj[k] ?? 0;
  bool get cropped => turns != 0 || angle != 0 || flip || zoom != 1 || pan != Offset.zero;

  PhotoEdit copy() => PhotoEdit(img, ratio: ratio, ratioIx: ratioIx)..restore(this);

  void restore(PhotoEdit o) {
    img = o.img;
    natural = o.natural;
    ratio = o.ratio;
    ratioIx = o.ratioIx;
    turns = o.turns;
    angle = o.angle;
    flip = o.flip;
    zoom = o.zoom;
    pan = o.pan;
    filter = o.filter;
    adj = {...o.adj};
    layers = [for (final l in o.layers) l.copy()];
    strokes = [for (final s in o.strokes) s.copy()];
  }
}
