import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'services/stealth_storage_service.dart';
import 'services/vpn_service.dart';
import 'views/browser_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Set immersive status bar
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));

  final storage = await StealthStorageService.init();
  final vpnManager = VpnServiceManager(storage);

  runApp(SecretBrowserApp(storage: storage, vpnManager: vpnManager));
}

class SecretBrowserApp extends StatelessWidget {
  final StealthStorageService storage;
  final VpnServiceManager vpnManager;

  const SecretBrowserApp({
    super.key,
    required this.storage,
    required this.vpnManager,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Browser',
      debugShowCheckedModeBanner: false,
      themeMode: ThemeMode.system,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF2979FF),
          brightness: Brightness.light,
        ),
        fontFamily: 'Roboto',
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D1117),
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.cyanAccent,
          brightness: Brightness.dark,
        ),
        fontFamily: 'Roboto',
      ),
      home: BrowserScreen(
        storage: storage,
        vpnManager: vpnManager,
      ),
    );
  }
}
