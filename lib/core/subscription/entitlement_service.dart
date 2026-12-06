/// Subscription state is deliberately separate from business data. A future
/// provider adapter may verify Google Play purchases or another billing
/// provider, but it must return entitlement metadata only.
abstract interface class EntitlementService {
  Future<Entitlement> refresh();
}

class Entitlement {
  const Entitlement({
    required this.plan,
    this.expiresAt,
    this.valid = true,
    this.failureReason,
  });
  final Plan plan;
  final DateTime? expiresAt;
  final bool valid;
  final String? failureReason;

  bool get isPremium => valid && plan == Plan.premium;
}

enum Plan { free, premium }

/// Current local provider for development. It is not billing or access
/// security; production must replace it with verified Play/App Store state.
class DemoEntitlementService implements EntitlementService {
  DemoEntitlementService(this.read);
  final String? Function(String key) read;

  @override
  Future<Entitlement> refresh() async =>
      Entitlement(plan: read('demo_paid') == 'true' ? Plan.premium : Plan.free);
}

/// Production boundary for a server-verified entitlement. A failure is
/// deliberately fail-closed: premium actions must be unavailable when the
/// signed entitlement is expired, invalid or cannot be verified. The server is
/// allowed to know only the account identifier and subscription status.
class VerifiedEntitlementService implements EntitlementService {
  const VerifiedEntitlementService(this.verify);
  final Future<Entitlement> Function() verify;

  @override
  Future<Entitlement> refresh() async {
    try {
      final value = await verify();
      if (!value.valid ||
          (value.expiresAt != null && value.expiresAt!.isBefore(DateTime.now().toUtc()))) {
        return Entitlement(
          plan: Plan.free,
          valid: false,
          failureReason: value.failureReason ?? 'Subscription verification failed.',
        );
      }
      return value;
    } on Object {
      return const Entitlement(
        plan: Plan.free,
        valid: false,
        failureReason: 'Subscription service unavailable.',
      );
    }
  }
}
