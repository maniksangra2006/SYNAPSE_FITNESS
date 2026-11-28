import 'package:dio/dio.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'auth_interceptor.dart';

import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class DioClient {
  final Dio dio;

  /// Cloud Render Backend URL:
  static const String renderBaseUrl = 'https://synapse-fitness.onrender.com';

  /// Resolves the backend URL:
  /// Uses the Render cloud backend so the physical phone can connect from anywhere (4G/5G/Wi-Fi).
  static String get localBaseUrl {
    return renderBaseUrl;
  }

  DioClient({String? baseUrl}) : dio = Dio(BaseOptions(
    baseUrl: baseUrl ?? localBaseUrl,
    connectTimeout: const Duration(seconds: 90),
    receiveTimeout: const Duration(seconds: 90),
  )) {
    dio.interceptors.add(AuthInterceptor(dio: dio, storage: const FlutterSecureStorage()));
  }
}