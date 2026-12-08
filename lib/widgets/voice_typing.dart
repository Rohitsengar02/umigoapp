import 'package:material_ui/material_ui.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Tap the mic, speak, and the words appear in [field] as you talk.
/// Uses the phone's own speech recogniser (Google on Android, Apple on iOS,
/// the browser's on web), so it is free and needs no server.
class VoiceTyping extends ChangeNotifier {
  final TextEditingController field;
  VoiceTyping(this.field);

  final _stt = SpeechToText();
  bool _ready = false;
  bool listening = false;
  String _before = '';

  /// Returns a message for the user when voice typing cannot start.
  Future<String?> toggle() async {
    if (listening) {
      await _stt.stop();
      _set(false);
      return null;
    }
    if (!_ready) {
      try {
        _ready = await _stt.initialize(
          onStatus: (s) {
            if (s == SpeechToText.doneStatus || s == SpeechToText.notListeningStatus) _set(false);
          },
          onError: (_) => _set(false),
        );
      } catch (_) {
        _ready = false;
      }
      if (!_ready) return 'Voice typing is not available. Allow the microphone and try again.';
    }
    _before = field.text.trim();
    _set(true);
    await _stt.listen(
      onResult: (r) {
        final said = r.recognizedWords;
        final text = _before.isEmpty ? said : '$_before $said';
        field.value = TextEditingValue(
          text: text,
          selection: TextSelection.collapsed(offset: text.length),
        );
      },
      listenOptions: SpeechListenOptions(
        partialResults: true,
        cancelOnError: true,
        autoPunctuation: true,
        listenMode: ListenMode.dictation,
        pauseFor: const Duration(seconds: 3),
        listenFor: const Duration(seconds: 30),
      ),
    );
    return null;
  }

  void _set(bool on) {
    if (listening == on) return;
    listening = on;
    notifyListeners();
  }

  @override
  void dispose() {
    _stt.cancel();
    super.dispose();
  }
}

/// A row of quick emojis that drop into the chat box.
class EmojiStrip extends StatelessWidget {
  final ValueChanged<String> onPick;
  const EmojiStrip({super.key, required this.onPick});

  static const emojis = ['😍', '🔥', '❤️', '😂', '👏', '🥰', '😘', '🎶', '💯', '✨', '🙏', '😮', '🌹', '💖', '😎', '🤩', '👍', '🎉', '💃', '😢'];

  @override
  Widget build(BuildContext context) => Container(
    height: 44,
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: .45), borderRadius: BorderRadius.circular(22)),
    child: ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      children: [
        for (final e in emojis)
          InkWell(
            customBorder: const CircleBorder(),
            onTap: () => onPick(e),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Center(child: Text(e, style: const TextStyle(fontSize: 22))),
            ),
          ),
      ],
    ),
  );
}

/// Inserts [text] at the cursor of [c].
void insertAtCursor(TextEditingController c, String text) {
  final v = c.value;
  final start = v.selection.isValid ? v.selection.start : v.text.length;
  final end = v.selection.isValid ? v.selection.end : v.text.length;
  final t = v.text.replaceRange(start, end, text);
  c.value = TextEditingValue(
    text: t,
    selection: TextSelection.collapsed(offset: start + text.length),
  );
}
