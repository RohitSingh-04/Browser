import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:secret_browser/models/quick_link.dart';
import 'package:secret_browser/services/stealth_storage_service.dart';
import 'package:secret_browser/services/vpn_service.dart';
import 'package:secret_browser/main.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Stealth passcode verification logic', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StealthStorageService.init();

    // Default passcode should be #007
    expect(storage.getStealthPasscode(), equals('#007'));
    expect(storage.verifyPasscode('#007'), isTrue);
    expect(storage.verifyPasscode('*#007#'), isTrue);
    expect(storage.verifyPasscode('wrongcode'), isFalse);

    // Setting new passcode
    await storage.setStealthPasscode('secret99');
    expect(storage.getStealthPasscode(), equals('secret99'));
    expect(storage.verifyPasscode('secret99'), isTrue);
  });

  test('Personalized links include required default sites', () async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StealthStorageService.init();

    final links = storage.getPersonalizedLinks();
    final urls = links.map((l) => l.url.toLowerCase()).toList();

    expect(urls.any((u) => u.contains('google.com')), isTrue);
    expect(urls.any((u) => u.contains('duckduckgo.com')), isTrue);
    expect(urls.any((u) => u.contains('youtube.com')), isTrue);
    expect(urls.any((u) => u.contains('instagram.com') || u.contains('ig.com')), isTrue);
    expect(urls.any((u) => u.contains('x.com')), isTrue);
  });

  testWidgets('App renders decoy normal browser initially', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    final storage = await StealthStorageService.init();
    final vpnManager = VpnServiceManager(storage);

    await tester.pumpWidget(SecretBrowserApp(
      storage: storage,
      vpnManager: vpnManager,
    ));
    await tester.pumpAndSettle();

    // Decoy browser title visible
    expect(find.text('Apex Browser'), findsOneWidget);
    // Secret vault text should NOT be visible initially
    expect(find.text('SECRET VAULT INSTANCE'), findsNothing);
  });
}
