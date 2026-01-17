import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:matrix/matrix.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart' as sqlite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:url_launcher/url_launcher.dart';
import 'storage_service.dart';
import 'voip_delegate.dart';

/// Service responsible for managing Matrix client state, authentication, and VoIP.
class MatrixService extends ChangeNotifier {
  Client? _client;
  VoIP? _voip;
  final AppDatabase _db = AppDatabase();
  bool _isInitialized = false;
  CallSession? _currentCall;

  /// The active Matrix client instance.
  Client? get client => _client;

  /// The VoIP controller for handling calls.
  VoIP? get voip => _voip;

  /// Whether the service has finished initialization.
  bool get isInitialized => _isInitialized;

  /// Whether a user is currently logged in.
  bool get isLoggedIn => _client?.isLogged() == true;

  /// The currently active call session, if any.
  CallSession? get currentCall => _currentCall;

  /// Initializes the Matrix client and database.
  /// Sets up SQLite for the appropriate platform.
  Future<void> init() async {
    if (Platform.isLinux || Platform.isWindows || Platform.isMacOS) {
      sqfliteFfiInit();
      sqlite.databaseFactory = databaseFactoryFfi;
    }

    final directory = await getApplicationSupportDirectory();
    final dbPath = p.join(directory.path, 'matrix_client.sqlite');
    
    final matrixDatabase = await MatrixSdkDatabase.init(
      'matrix_chat_db',
      database: await sqlite.openDatabase(dbPath),
    );

    _client = Client(
      'MatrixChat',
      database: matrixDatabase,
    );

    await _client!.init();

    if (_client!.isLogged()) {
      _initVoip();
    }

    _isInitialized = true;
    notifyListeners();
  }

  void _initVoip() {
    _voip = VoIP(_client!, MatrixVoIPDelegate());
    
    _client!.onSync.stream.listen((sync) {
      // VoIP handles its own events usually but we might need to notify
    });

    // In the new SDK, we might need to listen to onIncomingCallSetup or similar
    _voip!.onIncomingCallSetup.stream.listen((session) {
      _currentCall = session;
      _setupCallListeners(session);
      notifyListeners();
    });
  }

  void _setupCallListeners(CallSession session) {
    session.onCallStateChanged.stream.listen((event) {
      if (session.state == CallState.kEnded) {
        _currentCall = null;
      }
      notifyListeners();
    });
  }

  Future<void> startCall(Room room, {required bool video}) async {
    // We need to pick a user to call in 1:1. 
    // In a direct room, it's the other user.
    final participants = room.getParticipants().where((p) => p.id != _client!.userID).toList();
    if (participants.isEmpty) throw Exception('No one to call');
    
    final session = await _voip!.inviteToCall(room, video ? CallType.kVideo : CallType.kVoice, userId: participants.first.id);
    _currentCall = session;
    _setupCallListeners(session);
    notifyListeners();
  }

  void answerCall() {
    _currentCall?.answer();
  }

  void rejectCall() {
    _currentCall?.reject(reason: CallErrorCode.userHangup);
    _currentCall = null;
    notifyListeners();
  }

  void hangup() {
    _currentCall?.hangup(reason: CallErrorCode.userHangup);
    _currentCall = null;
    notifyListeners();
  }

  /// Initiates an SSO login flow by starting a local HTTP server to capture the token.
  Future<void> loginWithSSO(String homeserver) async {
    if (_client == null) return;
    if (!homeserver.startsWith('http')) {
      homeserver = 'https://$homeserver';
    }

    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
    
    try {
      await _client!.checkHomeserver(Uri.parse(homeserver));
      
      final baseUrl = _client!.homeserver.toString();
      final redirectUrl = Uri.encodeComponent('http://localhost:8080/');
      final ssoUri = Uri.parse('$baseUrl/_matrix/client/r0/login/sso/redirect?redirectUrl=$redirectUrl');

      if (Platform.isLinux) {
        try {
          await Process.run('google-chrome', [ssoUri.toString()]);
        } catch (e) {
          await launchUrl(ssoUri, mode: LaunchMode.externalApplication);
        }
      } else {
        await launchUrl(ssoUri, mode: LaunchMode.externalApplication);
      }

      await for (HttpRequest request in server) {
        final token = request.uri.queryParameters['loginToken'];
        if (token != null) {
          request.response
            ..statusCode = HttpStatus.ok
            ..headers.contentType = ContentType.html
            ..write('<h1>Success!</h1><p>You can close this window now.</p>');
          await request.response.close();
          
          await _client!.login(
            AuthenticationTypes.token,
            token: token,
          );

          await _db.saveSession(
            _client!.homeserver!.toString(),
            _client!.userID!,
            _client!.accessToken!,
            _client!.deviceID!,
          );

          _initVoip();
          notifyListeners();
          break;
        } else {
          request.response
            ..statusCode = HttpStatus.notFound
            ..write('No token found');
          await request.response.close();
        }
      }
    } catch (e) {
      rethrow;
    } finally {
      await server.close();
    }
  }

  /// Logs in using a username and password.
  Future<void> login(String homeserver, String username, String password) async {
    if (_client == null) return;

    if (!homeserver.startsWith('http')) {
      homeserver = 'https://$homeserver';
    }

    try {
      await _client!.checkHomeserver(Uri.parse(homeserver));
      await _client!.login(
        LoginType.mLoginPassword,
        password: password,
        identifier: AuthenticationUserIdentifier(user: username),
      );

      await _db.saveSession(
        _client!.homeserver!.toString(),
        _client!.userID!,
        _client!.accessToken!,
        _client!.deviceID!,
      );

      _initVoip();
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  /// Logs out the current user and clears the session from storage.
  Future<void> logout() async {
    await _client?.logout();
    await _db.deleteSession();
    _voip = null;
    notifyListeners();
  }

  Stream<List<Room>> get roomsStream => _client?.onSync.stream.map((_) => _client!.rooms) ?? const Stream.empty();
  
  List<Room> get rooms => _client?.rooms ?? [];
}