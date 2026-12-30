class ApiException implements Exception {
  ApiException(this.message, this.code);

  final dynamic message;
  final dynamic code;

  @override
  String toString() => 'ApiException: $message (code: $code)';
}

/// The request may have reached the server, but its result is unknown.
bool isUnanswered(Object error) => error is! ApiException || error.code is! int || error.code == 0;
