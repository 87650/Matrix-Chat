import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:matrix/matrix.dart';
import 'services/matrix_service.dart';
import 'screens/login_screen.dart';
import 'screens/room_list_screen.dart';
import 'screens/call_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  final matrixService = MatrixService();
  await matrixService.init();

  runApp(
    ChangeNotifierProvider(
      create: (_) => matrixService,
      child: const MatrixApp(),
    ),
  );
}

class MatrixApp extends StatelessWidget {
  const MatrixApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Matrix Chat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.deepPurple,
          brightness: Brightness.dark,
          surface: const Color(0xFF1A1A1A),
        ),
        scaffoldBackgroundColor: const Color(0xFF121212),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF1A1A1A),
          elevation: 0,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: const Color(0xFF252525),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: const Color(0xFF252525),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        ),
      ),
            home: Consumer<MatrixService>(
              builder: (context, matrix, _) {
                if (!matrix.isInitialized) {
                  return const Scaffold(
                    body: Center(child: CircularProgressIndicator()),
                  );
                }
                final child = matrix.isLoggedIn ? const RoomListScreen() : const LoginScreen();
                return IncomingCallHandler(child: child);
              },
            ),
          );
        }
      }
      
      class IncomingCallHandler extends StatefulWidget {
        final Widget child;
        const IncomingCallHandler({super.key, required this.child});
      
        @override
        State<IncomingCallHandler> createState() => _IncomingCallHandlerState();
      }
      
      class _IncomingCallHandlerState extends State<IncomingCallHandler> {
        @override
        void initState() {
          super.initState();
          final matrixService = context.read<MatrixService>();
          matrixService.addListener(_handleCall);
        }
      
          void _handleCall() {
      
            final call = context.read<MatrixService>().currentCall;
      
            if (call != null && call.state == CallState.kRinging && call.direction == CallDirection.kIncoming) {
      
              // Logic to show call screen if not already showing
      
            }
      
          }
      
        
      
          @override
      
          void dispose() {
      
            context.read<MatrixService>().removeListener(_handleCall);
      
            super.dispose();
      
          }
      
        
      
          @override
      
          Widget build(BuildContext context) {
      
            final call = context.watch<MatrixService>().currentCall;
      
            return Stack(
      
              children: [
      
                widget.child,
      
                if (call != null && call.state == CallState.kRinging && call.direction == CallDirection.kIncoming)
      
        
                Material(
                  color: Colors.black54,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: Theme.of(context).cardColor,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Incoming Call from ${call.room.getLocalizedDisplayname()}',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 24),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              ElevatedButton.icon(
                                onPressed: () => context.read<MatrixService>().rejectCall(),
                                icon: const Icon(Icons.call_end),
                                label: const Text('Decline'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.red, foregroundColor: Colors.white),
                              ),
                              ElevatedButton.icon(
                                onPressed: () {
                                  context.read<MatrixService>().answerCall();
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(builder: (_) => const CallScreen()),
                                  );
                                },
                                icon: const Icon(Icons.call),
                                label: const Text('Answer'),
                                style: ElevatedButton.styleFrom(backgroundColor: Colors.green, foregroundColor: Colors.white),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        }
      }
      