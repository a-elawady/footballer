import 'package:dio/dio.dart';

class FootballApiClient {
  final Dio dio;
  FootballApiClient({Dio? dio, String? baseUrl})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl:
                  baseUrl ??
                  const String.fromEnvironment(
                    'FOOTBALL_BACKEND_URL',
                    defaultValue: 'http://127.0.0.1:8000',
                  ),
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              headers: {'Accept': 'application/json'},
            ),
          );

  /// Independent provider adapter. Configure a provider-specific base URL and
  /// authentication headers in this method without changing feature UI.
  Future<Map<String, dynamic>> getConfigurableData(String path) async {
    try {
      final response = await dio.get<Map<String, dynamic>>(path);
      return response.data ?? {};
    } on DioException catch (error) {
      throw FootballApiException(
        error.response?.statusCode,
        error.message ?? 'Unable to reach football data provider',
      );
    }
  }
}

class FootballApiException implements Exception {
  final int? statusCode;
  final String message;
  const FootballApiException(this.statusCode, this.message);
  @override
  String toString() => 'Football API $statusCode: $message';
}
