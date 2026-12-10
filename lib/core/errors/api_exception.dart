/// Error terstruktur dari backend REST API.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  /// Error validasi per field dari server (status 422 / 409).
  final Map<String, String> fieldErrors;

  const ApiException(
    this.message, {
    this.statusCode,
    this.fieldErrors = const {},
  });

  @override
  String toString() => message;
}
