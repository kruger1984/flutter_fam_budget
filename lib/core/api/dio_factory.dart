import 'dart:io';

import 'package:dio/dio.dart';
import 'package:talker/talker.dart';
import 'package:talker_dio_logger/talker_dio_logger.dart';

/// Builds a configured [Dio] for the app. Keeps routing and features out of core.
class DioFactory {
  DioFactory._();

  static const _bearerPrefix = 'Bearer ';

  /// Endpoints that carry credentials or tokens in the body: never logged.
  static const _unloggedPaths = {'auth/login', 'auth/social'};


  /// [onUnauthorized] receives the token of the rejected request. It is not called
  /// for requests sent without a token, such as a failed sign-in.
  static Dio create({
    required String baseUrl,
    Duration connectTimeout = const Duration(seconds: 10),
    Duration receiveTimeout = const Duration(seconds: 60),
    Future<String> Function()? getToken,
    void Function(String token)? onUnauthorized,
    Talker? talker,
    Future<String?> Function()? getFamilyId,
  }) {
    final dio = Dio(
      BaseOptions(
        baseUrl: baseUrl,
        connectTimeout: connectTimeout,
        receiveTimeout: receiveTimeout,
        headers: const {
          Headers.acceptHeader: 'application/json',
          Headers.contentTypeHeader: 'application/json',
        },
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          if (getToken != null) {
            try {
              final token = await getToken();
              if (token.isNotEmpty) {
                options.headers[HttpHeaders.authorizationHeader] = '$_bearerPrefix$token';
              } else {
                talker?.warning('HTTP client: auth token is empty');
              }
            } catch (e, st) {
              talker?.handle(e, st, 'HTTP client: failed to read auth token');
            }
          }

          if (getFamilyId != null) {
            final familyId = await getFamilyId();
            if (familyId != null && familyId.isNotEmpty) {
              options.headers['X-Family-Id'] = familyId;
            }
          }

          return handler.next(options);
        },
        onError: (e, handler) {
          final authorization = e.requestOptions.headers[HttpHeaders.authorizationHeader];
          if (e.response?.statusCode == 401 && authorization is String && authorization.startsWith(_bearerPrefix)) {
            onUnauthorized?.call(authorization.substring(_bearerPrefix.length));
          }
          return handler.next(e);
        },
      ),
    );

    if (talker != null) {
      dio.interceptors.add(
        TalkerDioLogger(
          talker: talker,
          settings: TalkerDioLoggerSettings(
            printRequestHeaders: true,
            printResponseData: true,
            printResponseHeaders: false,
            printErrorData: true,
            hiddenHeaders: const {HttpHeaders.authorizationHeader},
            requestFilter: (options) => !_unloggedPaths.contains(options.path),
            responseFilter: (response) => !_unloggedPaths.contains(response.requestOptions.path),
            errorFilter: (e) => !_unloggedPaths.contains(e.requestOptions.path),
          ),
        ),
      );
    }

    return dio;
  }
}
