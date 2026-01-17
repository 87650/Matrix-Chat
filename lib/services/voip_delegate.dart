import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:webrtc_interface/webrtc_interface.dart' as webrtc_interface;
import 'package:matrix/matrix.dart';

class MatrixVoIPDelegate extends WebRTCDelegate {
  @override
  webrtc_interface.MediaDevices get mediaDevices => webrtc.navigator.mediaDevices;

  @override
  Future<webrtc.RTCPeerConnection> createPeerConnection(
    Map<String, dynamic> configuration, [
    Map<String, dynamic> constraints = const {},
  ]) {
    return webrtc.createPeerConnection(configuration, constraints);
  }

  @override
  Future<void> playRingtone() async {
  }

  @override
  Future<void> stopRingtone() async {
  }

  @override
  Future<void> registerListeners(CallSession session) async {
  }

  @override
  Future<void> handleNewCall(CallSession session) async {
  }

  @override
  Future<void> handleCallEnded(CallSession session) async {
  }

  @override
  Future<void> handleMissedCall(CallSession session) async {
  }

  @override
  Future<void> handleNewGroupCall(GroupCallSession groupCall) async {
  }

  @override
  Future<void> handleGroupCallEnded(GroupCallSession groupCall) async {
  }

  @override
  bool get isWeb => false;

  @override
  bool get canHandleNewCall => true;

  @override
  EncryptionKeyProvider? get keyProvider => null;
}