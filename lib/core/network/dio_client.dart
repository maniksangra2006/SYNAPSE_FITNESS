import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'auth_interceptor.dart';

class DioClient {
  final Dio dio;

  /// Cloud Render Backend URL:
  static const String renderBaseUrl = 'https://synapse-fitness.onrender.com';

  /// Resolves the backend URL strictly to the Render cloud server.
  static String get localBaseUrl {
    return renderBaseUrl;
  }

  DioClient({String? baseUrl})
      : dio = Dio(BaseOptions(
          baseUrl: baseUrl ?? localBaseUrl,
          connectTimeout: const Duration(seconds: 90),
          receiveTimeout: const Duration(seconds: 90),
        )) {
    dio.interceptors.add(AuthInterceptor(dio: dio, storage: const FlutterSecureStorage()));
  }
}
