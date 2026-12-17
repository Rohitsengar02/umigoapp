import 'package:flutter_test/flutter_test.dart';
import 'package:umigo/live/fx.dart';
import 'package:umigo/live/live_session.dart';

void main() {
  test('filter settings survive a save and load', () {
    final s = FxSettings.glam.copyWith(look: 'vintage', sticker: 'crown');
    final back = FxSettings.fromJson(s.toJson());
    expect(back, s);
    expect(back.any, isTrue);
    expect(const FxSettings().any, isFalse);
  });

  test('presets keep the chosen look and sticker', () {
    final s = const FxSettings(look: 'mono', sticker: 'cat').withBeauty(FxSettings.natural);
    expect(s.look, 'mono');
    expect(s.sticker, 'cat');
    expect(s.smooth, FxSettings.natural.smooth);
  });

  test('filter categories count and clear only their own filters', () {
    final s = FxSettings.glam.copyWith(look: 'pop', sticker: 'dog');
    expect(FxCat.beauty.applied(s), 5);
    expect(FxCat.makeup.applied(s), 2);
    expect(FxCat.masks.applied(s), 1);
    expect(FxCat.looks.applied(s), 1);
    final noBeauty = FxCat.beauty.clear(s);
    expect(FxCat.beauty.applied(noBeauty), 0);
    expect(noBeauty.lips, s.lips);
    expect(noBeauty.sticker, 'dog');
    expect(FxCat.masks.clear(s).sticker, 'none');
    expect(FxSettings.fromJson(s.toJson()).glow, s.glow);
  });

  test('every mask has a picture and every dial writes what it reads', () {
    for (final st in kStickers.skip(1)) {
      expect(st.icon, isNotNull);
    }
    for (final d in [...kBeautyDials, ...kMakeupDials]) {
      expect(d.get(d.put(const FxSettings(), .4)), .4);
    }
  });

  test('nudity thresholds', () {
    expect(LiveSession.unsafeScores({'Neutral': .9, 'Porn': .05}), isFalse);
    expect(LiveSession.unsafeScores({'Porn': .5, 'Hentai': .25}), isTrue);
    expect(LiveSession.unsafeScores({'Sexy': .95}), isTrue);
    expect(LiveSession.unsafeScores({'Sexy': .8, 'Neutral': .2}), isFalse);
  });

  test('viewer identities map to one user', () {
    expect(LiveSession.userKey('u123456~4821'), 'u123456');
    expect(LiveSession.userKey('u123456'), 'u123456');
  });
}
