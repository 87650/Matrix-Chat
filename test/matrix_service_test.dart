import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:matrix_chat/services/matrix_service.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'dart:io';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    
    // Mock path_provider
    const MethodChannel('plugins.flutter.io/path_provider')
        .setMockMethodCallHandler((MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationSupportDirectory') {
        return Directory.systemTemp.path;
      }
      return null;
    });
  });

  group('MatrixService Tests', () {
    late MatrixService matrixService;

    setUp(() {
      matrixService = MatrixService();
    });

    test('Initial state should be uninitialized and not logged in', () {
      expect(matrixService.isInitialized, false);
      expect(matrixService.isLoggedIn, false);
      expect(matrixService.client, isNull);
    });

    test('init() should set isInitialized to true', () async {
      await matrixService.init();
      expect(matrixService.isInitialized, true);
      expect(matrixService.client, isNotNull);
    });
  });
}
