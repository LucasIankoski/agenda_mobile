import 'package:dio/dio.dart';

import '../config/env.dart';
import '../errors/app_exception.dart';
import '../logging/app_logger.dart';
import 'providers.dart';

class ApiClient {
  final Dio dio;

  ApiClient({required this.dio});

  factory ApiClient.create({required TokenProvider tokenProvider}) {
    final correlationIds = CorrelationIdGenerator();
    final dio = Dio(
      BaseOptions(
        baseUrl: Env.apiBaseUrl,
        connectTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 15),
        headers: {'Content-Type': 'application/json'},
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final suppliedCorrelationId =
              options.extra[correlationIdExtraKey]?.toString();
          final correlationId =
              CorrelationIdGenerator.isValid(suppliedCorrelationId)
                  ? suppliedCorrelationId!
                  : correlationIds.next();
          options.extra[correlationIdExtraKey] = correlationId;

          final token = await tokenProvider.getToken();
          if (token != null && token.isNotEmpty) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          handler.next(options);
        },
        onError: (e, handler) {
          handler.next(e);
        },
      ),
    );

    return ApiClient(dio: dio);
  }

  AppException mapDioError(
    DioException e, {
    String fallback = 'Erro ao comunicar com o servidor.',
  }) {
    final status = e.response?.statusCode;
    final message = switch (status) {
      401 => 'Não foi possível autenticar ou sua sessão expirou.',
      403 => 'Você não tem permissão para realizar esta ação.',
      404 => 'O recurso solicitado não foi encontrado.',
      _ when status != null && status >= 500 =>
        'O serviço está temporariamente indisponível.',
      _
          when e.type == DioExceptionType.connectionTimeout ||
              e.type == DioExceptionType.sendTimeout ||
              e.type == DioExceptionType.receiveTimeout =>
        'O servidor demorou para responder. Tente novamente.',
      _ when e.type == DioExceptionType.connectionError =>
        'Não foi possível conectar ao servidor.',
      _ => fallback,
    };

    return AppException(message, statusCode: status, cause: e);
  }
}
