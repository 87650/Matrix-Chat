import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:matrix/matrix.dart';
import 'package:provider/provider.dart';
import '../services/matrix_service.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key});

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  final RTCVideoRenderer _localRenderer = RTCVideoRenderer();
  final RTCVideoRenderer _remoteRenderer = RTCVideoRenderer();

  @override
  void initState() {
    super.initState();
    _initRenderers();
  }

  Future<void> _initRenderers() async {
    await _localRenderer.initialize();
    await _remoteRenderer.initialize();
    
    final call = context.read<MatrixService>().currentCall;
    if (call != null) {
      _updateStreams(call);
      
      call.onCallStateChanged.stream.listen((event) {
        if (call.state == CallState.kEnded) {
          if (mounted) Navigator.pop(context);
        }
        if (mounted) setState(() {});
      });

      call.onCallStreamsChanged.stream.listen((event) {
        if (mounted) {
          setState(() {
            _updateStreams(call);
          });
        }
      });
    }
  }

  void _updateStreams(CallSession call) {
    _localRenderer.srcObject = call.localUserMediaStream?.stream;
    _remoteRenderer.srcObject = call.remoteUserMediaStream?.stream;
  }

  @override
  void dispose() {
    _localRenderer.dispose();
    _remoteRenderer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final matrixService = context.watch<MatrixService>();
    final call = matrixService.currentCall;

    if (call == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) Navigator.pop(context);
      });
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final isVideo = call.type == CallType.kVideo;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (isVideo) ...[
            RTCVideoView(_remoteRenderer, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
            Positioned(
              right: 20,
              top: 40,
              width: 100,
              height: 150,
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: RTCVideoView(_localRenderer, mirror: true, objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover),
                ),
              ),
            ),
          ] else
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 50,
                    child: Icon(Icons.person, size: 50),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    call.room.getLocalizedDisplayname(),
                    style: const TextStyle(color: Colors.white, fontSize: 24),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    call.state.name,
                    style: const TextStyle(color: Colors.white70),
                  ),
                ],
              ),
            ),
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                if (call.state == CallState.kRinging && call.direction == CallDirection.kIncoming)
                  FloatingActionButton(
                    backgroundColor: Colors.green,
                    onPressed: () => matrixService.answerCall(),
                    child: const Icon(Icons.call),
                  ),
                FloatingActionButton(
                  backgroundColor: Colors.red,
                  onPressed: () => matrixService.hangup(),
                  child: const Icon(Icons.call_end),
                ),
                if (isVideo)
                  FloatingActionButton(
                    onPressed: () {
                      final track = call.localUserMediaStream?.stream?.getVideoTracks().firstOrNull;
                      if (track != null) {
                        track.enabled = !track.enabled;
                        setState(() {});
                      }
                    },
                    child: Icon(
                      (call.localUserMediaStream?.stream?.getVideoTracks().firstOrNull?.enabled ?? true)
                          ? Icons.videocam
                          : Icons.videocam_off,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}