import 'package:cashflow/core/theme/app_theme.dart';
import 'package:cashflow/features/auth/login_screen.dart';
import 'package:cashflow/providers/core_providers.dart';
import 'package:cashflow/services/auth_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuthService extends AuthService {
  _FakeAuthService() : super(null);

  bool googleCalled = false;
  bool facebookCalled = false;

  @override
  Future<void> signInWithGoogle() async {
    googleCalled = true;
  }

  @override
  Future<void> signInWithFacebook() async {
    facebookCalled = true;
    throw const AuthException('Facebook sign-in failed in test.');
  }
}

Future<void> _pumpLogin(WidgetTester tester, AuthService service) async {
  SharedPreferences.setMockInitialValues({});
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        firebaseInitializedProvider.overrideWithValue(true),
        authServiceProvider.overrideWithValue(service),
      ],
      child: MaterialApp(
        theme: AppTheme.light,
        debugShowCheckedModeBanner: false,
        home: const LoginScreen(),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  final finder = find.widgetWithText(OutlinedButton, label);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Google button starts provider sign-in', (tester) async {
    final service = _FakeAuthService();
    await _pumpLogin(tester, service);

    await _tapButton(tester, 'Google');

    expect(service.googleCalled, isTrue);
  });

  testWidgets('Facebook provider error is shown to the user', (tester) async {
    final service = _FakeAuthService();
    await _pumpLogin(tester, service);

    await _tapButton(tester, 'Facebook');

    expect(service.facebookCalled, isTrue);
    expect(find.text('Facebook sign-in failed in test.'), findsOneWidget);
  });
}
