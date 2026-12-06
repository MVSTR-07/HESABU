import 'package:flutter_test/flutter_test.dart';
import 'package:hesabu/core/auth/auth_service.dart';
import 'package:hesabu/core/subscription/entitlement_service.dart';
import 'package:hesabu/core/security/integrity_gate.dart';

void main() {
  test(
    'demo authentication stores identity state but never a password',
    () async {
      final values = <String, String>{};
      final auth = DemoAuthService(
        read: (key) => values[key],
        write: (key, value) => values[key] = value,
        remove: values.remove,
      );
      await auth.createAccount('shop@example.test');
      expect(values['account_email'], 'shop@example.test');
      expect(values.containsKey('password'), isFalse);
      expect(values.containsKey('password_hash'), isFalse);
      await auth.signOut();
      expect(values['signed_in'], 'false');
      await auth.deleteAccount();
      expect(values, isEmpty);
    },
  );

  test('demo entitlement is local preview state only', () async {
    final entitlement = DemoEntitlementService(
      (key) => key == 'demo_paid' ? 'true' : null,
    );
    expect((await entitlement.refresh()).isPremium, isTrue);
  });

  test('verified entitlement fails closed when verification breaks', () async {
    const entitlement = VerifiedEntitlementService(_throwingVerifier);
    final value = await entitlement.refresh();
    expect(value.valid, isFalse);
    expect(value.isPremium, isFalse);
    expect(value.failureReason, isNotNull);
  });

  test('google sign-in remains disabled until OAuth is configured', () async {
    await expectLater(
      const DisabledGoogleAuthService().signInWithGoogle(),
      throwsA(isA<StateError>()),
    );
  });

  test('integrity failures fail closed without exposing business data', () async {
    final gate = IntegrityGate(_TamperedVerifier());
    final result = await gate.check();
    expect(result.allowed, isFalse);
    expect(result.status, IntegrityStatus.tampered);
  });
}

Future<Entitlement> _throwingVerifier() async => throw StateError('offline');

class _TamperedVerifier implements IntegrityVerifier {
  @override
  Future<IntegrityResult> verify() async =>
      const IntegrityResult(IntegrityStatus.tampered, message: 'invalid');
}
