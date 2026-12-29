import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart';
import 'common.dart';
import 'ui.dart';

/// How long a card is held before it is selected.
const kSelectHold = Duration(seconds: 2);

/// Hold-to-select for pages of cards: hold one card for 2 seconds, tap more to add them,
/// then Remove at the top takes them all off the page.
mixin CardSelection<T extends StatefulWidget> on State<T> {
  final selected = <String>{};
  bool get selecting => selected.isNotEmpty;

  void clearSelection() => setState(selected.clear);

  void _toggle(String id) => setState(() => selected.contains(id) ? selected.remove(id) : selected.add(id));

  /// Wraps a card so it can be selected.
  Widget selectable(String id, Widget card, {double radius = 14}) => _SelectCard(
    key: ValueKey('select-$id'),
    on: selected.contains(id),
    selecting: selecting,
    radius: radius,
    onHold: () => _toggle(id),
    onTap: () => _toggle(id),
    child: card,
  );

  /// The page header: its normal title, or "2 selected · Cancel · Remove" while selecting.
  /// [remove] takes one card off and returns how to put it back.
  Widget selectHeader(String title, {String? eyebrow, bool back = true, List<Widget> actions = const [], required VoidCallback? Function(String id) remove}) =>
      LargeTitle(
        selecting ? '${selected.length} selected' : title,
        eyebrow: eyebrow,
        back: back,
        actions: !selecting
            ? actions
            : [
                TextButton(
                  onPressed: clearSelection,
                  child: Text(
                    'Cancel',
                    style: ts(14, w: FontWeight.w700, c: UC.ink),
                  ),
                ),
                const SizedBox(width: 4),
                Pressable(
                  label: 'Remove selected',
                  onTap: () => _remove(remove),
                  child: Container(
                    height: 40,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(color: UC.primary, borderRadius: BorderRadius.circular(99)),
                    child: Row(
                      children: [
                        const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.white),
                        const SizedBox(width: 6),
                        Text(
                          'Remove',
                          style: ts(14, w: FontWeight.w800, c: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
      );

  void _remove(VoidCallback? Function(String id) remove) {
    final undos = [for (final id in selected.toList()) ?remove(id)];
    clearSelection();
    undoToast(context, undos.length == 1 ? '1 item removed' : '${undos.length} items removed', () {
      for (final undo in undos.reversed) {
        undo();
      }
    });
  }

  /// Back leaves selecting first, then the page.
  Widget selectScope(Widget page) => PopScope(
    canPop: !selecting,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) clearSelection();
    },
    child: page,
  );
}

class _SelectCard extends StatelessWidget {
  final bool on, selecting;
  final double radius;
  final VoidCallback onHold, onTap;
  final Widget child;
  const _SelectCard({
    super.key,
    required this.on,
    required this.selecting,
    required this.radius,
    required this.onHold,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) => Semantics(
    selected: selecting ? on : null,
    child: RawGestureDetector(
      behavior: HitTestBehavior.opaque,
      gestures: {
        if (selecting)
          TapGestureRecognizer: GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(TapGestureRecognizer.new, (r) => r.onTap = onTap)
        else
          LongPressGestureRecognizer: GestureRecognizerFactoryWithHandlers<LongPressGestureRecognizer>(
            () => LongPressGestureRecognizer(duration: kSelectHold),
            (r) => r.onLongPress = () {
              HapticFeedback.mediumImpact();
              onHold();
            },
          ),
      },
      child: Stack(
        fit: StackFit.passthrough,
        children: [
          // while selecting, taps pick cards instead of opening them
          AbsorbPointer(absorbing: selecting, child: child),
          if (selecting)
            Positioned.fill(
              child: IgnorePointer(
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  alignment: Alignment.topRight,
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: on ? UC.primary.withValues(alpha: .18) : null,
                    borderRadius: BorderRadius.circular(radius),
                    border: Border.all(color: on ? UC.primary : Colors.transparent, width: 3),
                  ),
                  child: Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: on ? UC.primary : Colors.black.withValues(alpha: .35),
                      border: Border.all(color: Colors.white, width: 1.8),
                    ),
                    child: on ? const Icon(Icons.check_rounded, size: 15, color: Colors.white) : null,
                  ),
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
