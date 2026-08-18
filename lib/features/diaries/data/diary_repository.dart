import 'package:dio/dio.dart';

import '../../../core/errors/app_exception.dart';
import '../../../core/http/api_client.dart';
import '../../../core/logging/app_logger.dart';
import 'diary_models.dart';

class DiaryRepository {
  final ApiClient _client;
  final AppLogger _logger;
  final CorrelationIdGenerator _correlationIds;

  DiaryRepository(
    this._client, {
    AppLogger? logger,
    CorrelationIdGenerator? correlationIds,
  })  : _logger = logger ?? appLogger,
        _correlationIds = correlationIds ?? CorrelationIdGenerator();

  List<dynamic> _extractDiaryList(dynamic data) {
    if (data is List) return List<dynamic>.unmodifiable(data);
    if (data is! Map) {
      throw const FormatException('Formato de resposta de diários inválido.');
    }

    final map = data.cast<String, dynamic>();
    final content = map['content'];
    if (content is List) return List<dynamic>.unmodifiable(content);
    if (content != null) {
      throw const FormatException('Conteúdo da resposta de diários inválido.');
    }

    final embedded = map['_embedded'];
    if (embedded is Map) {
      for (final value in embedded.values) {
        if (value is List) return List<dynamic>.unmodifiable(value);
      }
    } else if (embedded != null) {
      throw const FormatException('Conteúdo incorporado de diários inválido.');
    }

    return const [];
  }

  int _readInt(Map<String, dynamic> map, String key, int fallback) {
    final value = map[key];
    if (value is int) return value;
    if (value is num) return value.toInt();
    return fallback;
  }

  List<Diary> _parseDiaries(List<dynamic> items) {
    final diaries = <Diary>[];
    for (var index = 0; index < items.length; index++) {
      try {
        final item = items[index];
        if (item is! Map) {
          throw const FormatException('Registro de diário inválido.');
        }

        final diary = Diary.fromJson(item.cast<String, dynamic>());
        if (diary.id.isEmpty ||
            diary.studentId.isEmpty ||
            diary.createdAt.millisecondsSinceEpoch == 0) {
          throw const FormatException(
            'Campos obrigatórios do diário ausentes.',
          );
        }
        diaries.add(diary);
      } catch (error) {
        final correlationId = _correlationIds.next();
        _logger.warning(
          'diary.parse_failed',
          correlationId: correlationId,
          metadata: {'itemIndex': index},
          error: error,
        );
        diaries.add(Diary.unavailable(correlationId: correlationId));
      }
    }
    return diaries;
  }

  Options _requestOptions(String correlationId) {
    return Options(extra: {correlationIdExtraKey: correlationId});
  }

  void _logRequestError(
    String event,
    String correlationId,
    DioException error,
  ) {
    _logger.error(
      event,
      correlationId: correlationId,
      metadata: {
        'statusCode': error.response?.statusCode,
        'dioType': error.type.name,
      },
      error: error,
    );
  }

  Future<void> create(DiaryCreateRequest req) async {
    final correlationId = _correlationIds.next();
    try {
      await _client.dio.post(
        '/api/v2/diaries',
        data: req.toJson(),
        options: _requestOptions(correlationId),
      );
      _logger.info('diary.create_completed', correlationId: correlationId);
    } on DioException catch (error) {
      _logRequestError('diary.create_failed', correlationId, error);
      throw _client.mapDioError(
        error,
        fallback: 'Não foi possível criar o diário.',
      );
    }
  }

  Future<Diary> get(String id) async {
    final correlationId = _correlationIds.next();
    try {
      final response = await _client.dio.get(
        '/api/v2/diaries/$id',
        options: _requestOptions(correlationId),
      );
      final diary = Diary.fromJson(
        (response.data as Map).cast<String, dynamic>(),
      );
      _logger.info('diary.get_completed', correlationId: correlationId);
      return diary;
    } on DioException catch (error) {
      _logRequestError('diary.get_failed', correlationId, error);
      throw _client.mapDioError(
        error,
        fallback: 'Não foi possível carregar o diário.',
      );
    } catch (error) {
      _logger.error(
        'diary.get_parse_failed',
        correlationId: correlationId,
        error: error,
      );
      throw AppException('Falha ao processar o diário.');
    }
  }

  Future<PageResult<Diary>> listByStudent(
    String studentId, {
    int page = 0,
    int size = 10,
  }) async {
    final correlationId = _correlationIds.next();
    try {
      final response = await _client.dio.get(
        '/api/v2/diaries/student/$studentId',
        queryParameters: {'page': page, 'size': size},
        options: _requestOptions(correlationId),
      );

      final raw = response.data;
      final map =
          raw is Map ? raw.cast<String, dynamic>() : <String, dynamic>{};
      final items = _extractDiaryList(raw);
      final diaries = _parseDiaries(items);
      final invalidCount = diaries.where((diary) => !diary.isAvailable).length;
      final pageInfo = map['page'] is Map
          ? (map['page'] as Map).cast<String, dynamic>()
          : <String, dynamic>{};
      final totalPages = _readInt(
        map,
        'totalPages',
        _readInt(pageInfo, 'totalPages', diaries.isEmpty ? 0 : 1),
      );

      _logger.info(
        'diary.list_completed',
        correlationId: correlationId,
        metadata: {
          'page': page,
          'pageSize': size,
          'receivedCount': items.length,
          'parsedCount': diaries.length - invalidCount,
          'invalidCount': invalidCount,
        },
      );

      return PageResult(
        items: diaries,
        page: _readInt(map, 'number', _readInt(pageInfo, 'number', page)),
        size: _readInt(map, 'size', _readInt(pageInfo, 'size', size)),
        totalPages: totalPages <= 0 ? 1 : totalPages,
        totalElements: _readInt(
          map,
          'totalElements',
          _readInt(pageInfo, 'totalElements', diaries.length),
        ),
      );
    } on DioException catch (error) {
      _logRequestError('diary.list_failed', correlationId, error);
      throw _client.mapDioError(
        error,
        fallback: 'Não foi possível carregar os diários.',
      );
    } catch (error) {
      _logger.error(
        'diary.list_parse_failed',
        correlationId: correlationId,
        error: error,
      );
      throw AppException('Falha ao processar a lista de diários.');
    }
  }
}
