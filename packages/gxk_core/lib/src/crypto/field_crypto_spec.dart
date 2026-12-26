/// AES-256-CBC / PKCS#7 parameters reverse-engineered from gxkgame.com.
///
/// See `docs/data/crypto-spec.json` for the machine-readable spec and test vectors.
class FieldCryptoSpec {
  const FieldCryptoSpec({required this.keyBase64, required this.ivBase64});

  /// Base64 encoded 32-byte AES-256 key.
  final String keyBase64;

  /// Base64 encoded 16-byte initialization vector.
  final String ivBase64;

  /// Parameters used by `https://gxkgame.com` (bundle `assets/crypt-BuNAf9OA.js`).
  static const FieldCryptoSpec gxkgame = FieldCryptoSpec(
    keyBase64: 'W3+vDU7PIu/Pj0mL4M/GQfsyFTsqvn/LMsjZ2Di38rA=',
    ivBase64: 'MDmhg+JBqZ9Z0AwIDEeeGA==',
  );
}
