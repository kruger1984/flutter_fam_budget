/// Base URL for [DioFactory] (includes `api/`, trailing slash required).
const String kApiBaseUrl = String.fromEnvironment(
  'API_BASE_URL',
  defaultValue: 'https://api.example.com/api/',
);
