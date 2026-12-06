/// Result of release-integrity verification. Platform adapters may use signed
/// update metadata, Android Play Integrity, or Windows code-signing evidence.
enum IntegrityStatus { verified, unavailable, tampered }

class IntegrityResult {
  const IntegrityResult(this.status, {this.message});
  final IntegrityStatus status;
  final String? message;

  bool get allowed => status == IntegrityStatus.verified;
}

/// App-level seam for platform attestation. Never put a secret key in the
/// Flutter bundle: production verification must be backed by platform signing
/// and a server-issued, short-lived decision.
abstract interface class IntegrityVerifier {
  Future<IntegrityResult> verify();
}

/// Safe development default. Release wiring must supply a platform verifier.
class DevelopmentIntegrityVerifier implements IntegrityVerifier {
  const DevelopmentIntegrityVerifier();

  @override
  Future<IntegrityResult> verify() async =>
      const IntegrityResult(IntegrityStatus.verified);
}

class IntegrityGate {
  const IntegrityGate(this.verifier);
  final IntegrityVerifier verifier;

  Future<IntegrityResult> check() async {
    try {
      final result = await verifier.verify();
      if (!result.allowed) return result;
      return result;
    } on Object {
      return const IntegrityResult(
        IntegrityStatus.unavailable,
        message: 'HESABU could not verify this installation. Update the app and try again.',
      );
    }
  }
}
