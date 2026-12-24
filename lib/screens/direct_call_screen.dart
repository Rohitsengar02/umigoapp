import 'dart:async';

import 'package:livekit_client/livekit_client.dart';
import 'package:material_ui/material_ui.dart';

import '../data/social_data.dart' show Creator;
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/motion.dart';
import '../widgets/ui.dart';

/// Opens a voice or video call with someone from a chat.
void openDirectCall(BuildContext context, Creator c, {required bool video}) =>
    Navigator.push(context, umiRoute((_) => DirectCallScreen(person: c, video: video)));

/// One-to-one call from a chat: rings, then connects.
/// The other side is a demo (their photo) until calls go through the backend.
class DirectCallScreen extends StatefulWidget {
  final Creator person;
  final bool video;
  const DirectCallScreen({super.key, required this.person, required this.video});
  @override
  State<DirectCallScreen> createState() => _DirectCallScreenState();
}

class _DirectCallScreenState extends State<DirectCallScreen> {
  LocalVideoTrack? cam;
  bool connected = false, mic = true, speaker = true, ended = false;
  late bool video = widget.video;
  int secs = 0;
  Timer? ring, tick;

  Creator get p => widget.person;
  String get first => p.name.split(' ').first;

  @override
  void initState() {
    super.initState();
    if (video) _openCamera();
    ring = Timer(const Duration(milliseconds: 3200), () {
      if (!mounted) return;
      setState(() => connected = true);
      tick = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => secs++);
      });
    });
  }

  Future<void> _openCamera() async {
    try {
      final t = await LocalVideoTrack.createCameraTrack(const CameraCaptureOptions(cameraPosition: CameraPosition.front));
      if (!mounted || ended) {
        await t.stop();
        return;
      }
      setState(() => cam = t);
    } catch (_) {
      // no camera: your photo stands in
    }
  }

  @override
  void dispose() {
    ring?.cancel();
    tick?.cancel();
    cam?.stop();
    super.dispose();
  }

  void _hangUp() {
    if (ended) return;
    ended = true;
    ring?.cancel();
    tick?.cancel();
    cam?.stop();
    if (connected) toast(context, 'Call ended · ${_clock(secs)}');
    Navigator.of(context).pop(); // pop, not maybePop: PopScope blocks maybePop
  }

  Future<void> _toggleVideo() async {
    setState(() => video = !video);
    if (video && cam == null) return _openCamera();
    try {
      video ? await cam?.unmute() : await cam?.mute();
    } catch (_) {}
  }

  static String _clock(int s) => '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final pad = MediaQuery.paddingOf(context);
    final status = connected ? _clock(secs) : (video ? 'Video calling…' : 'Calling…');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (did, _) {
        if (!did) _hangUp();
      },
      child: Scaffold(
        backgroundColor: UC.night,
        body: Stack(
          fit: StackFit.expand,
          children: [
            // the other person: full screen photo on video calls, soft backdrop on voice calls
            if (video && connected) Image.asset(p.img, fit: BoxFit.cover) else Opacity(opacity: .35, child: Image.asset(p.img, fit: BoxFit.cover)),
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0x99000000), Color(0x00000000), Color(0x00000000), Color(0xAA000000)],
                    stops: [0, .25, .65, 1],
                  ),
                ),
              ),
            ),
            if (!(video && connected))
              Align(
                alignment: const Alignment(0, -.35),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Avatar(img: p.img, size: 120, border: Colors.white.withValues(alpha: .7), borderW: 3),
                    const SizedBox(height: 18),
                    Text(p.name, style: ds(28, c: Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                      status,
                      style: ts(15, w: FontWeight.w600, c: Colors.white.withValues(alpha: .85)),
                    ),
                  ],
                ),
              )
            else
              Positioned(
                top: pad.top + 14,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    Text(
                      p.name,
                      style: ts(18, w: FontWeight.w800, c: Colors.white),
                    ),
                    Text(
                      status,
                      style: ts(13.5, w: FontWeight.w600, c: Colors.white.withValues(alpha: .85)),
                    ),
                  ],
                ),
              ),
            // your own camera, small in the corner on video calls
            if (video)
              Positioned(
                right: 14,
                top: pad.top + (connected ? 70 : 14),
                width: 104,
                height: 148,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: cam != null
                      ? VideoTrackRenderer(cam!, fit: VideoViewFit.cover, mirrorMode: VideoViewMirrorMode.mirror)
                      : Image.asset('assets/img/me.jpg', fit: BoxFit.cover),
                ),
              ),
            Positioned(
              left: 24,
              right: 24,
              bottom: pad.bottom + 28,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _btn(mic ? Icons.mic_none_rounded : Icons.mic_off_rounded, mic ? 'Mute' : 'Unmute', () => setState(() => mic = !mic), on: mic),
                  _btn(video ? Icons.videocam_rounded : Icons.videocam_off_rounded, video ? 'Camera off' : 'Camera on', _toggleVideo, on: video),
                  _btn(
                    speaker ? Icons.volume_up_rounded : Icons.volume_off_rounded,
                    speaker ? 'Speaker off' : 'Speaker on',
                    () => setState(() => speaker = !speaker),
                    on: speaker,
                  ),
                  _btn(Icons.call_end_rounded, 'Hang up', _hangUp, fill: UC.red),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _btn(IconData i, String label, VoidCallback onTap, {bool on = true, Color? fill}) => Pressable(
    label: label,
    onTap: onTap,
    child: Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(shape: BoxShape.circle, color: fill ?? (on ? Colors.white.withValues(alpha: .18) : Colors.white)),
      child: Icon(i, size: 27, color: fill != null || on ? Colors.white : UC.night),
    ),
  );
}
