import 'package:agenda_online/core/http/api_client.dart';
import 'package:agenda_online/core/logging/app_logger.dart';
import 'package:agenda_online/features/diaries/data/diary_repository.dart';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('keeps an unavailable item when a diary cannot be parsed', () async {
    final dio = Dio(BaseOptions(baseUrl: 'https://example.test'));
    late RequestOptions capturedRequest;
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          capturedRequest = options;
          handler.resolve(
            Response<dynamic>(
              requestOptions: options,
              statusCode: 200,
              data: {
                'content': [
                  {
                    'id': 'diary-1',
                    'studentId': 'student-1',
                    'createdById': 'teacher-1',
                    'createdByName': 'Pessoa responsável',
                    'createdAt': '2026-08-18T12:00:00Z',
                    'read': false,
                    'version': 2,
                    'payload': <String, dynamic>{},
                  },
                  {
                    'id': 'diary-2',
                    'studentId': 'student-1',
                    'createdAt': '2026-08-18T13:00:00Z',
                    'payload': 'private-child-data',
                  },
                ],
                'number': 0,
                'size': 10,
                'totalPages': 1,
                'totalElements': 2,
              },
            ),
          );
        },
      ),
    );

    final records = <AppLogRecord>[];
    final repository = DiaryRepository(
      ApiClient(dio: dio),
      logger: AppLogger(enabled: true, sink: records.add),
    );

    final page = await repository.listByStudent('student-private-id');

    expect(page.items, hasLength(2));
    expect(page.items.first.isAvailable, isTrue);
    expect(page.items.last.isAvailable, isFalse);
    expect(
      CorrelationIdGenerator.isValid(page.items.last.parsingCorrelationId),
      isTrue,
    );
    expect(
      page.items.last.listSummary,
      contains(page.items.last.parsingCorrelationId!),
    );

    final requestCorrelationId =
        capturedRequest.extra[correlationIdExtraKey]?.toString();
    expect(CorrelationIdGenerator.isValid(requestCorrelationId), isTrue);
    expect(capturedRequest.extra[correlationIdExtraKey], requestCorrelationId);

    final parsingRecords = records.where(
      (record) => record.event == 'diary.parse_failed',
    );
    expect(parsingRecords, hasLength(1));
    expect(parsingRecords.single.metadata['itemIndex'], 1);
    expect(parsingRecords.single.metadata['errorType'], 'FormatException');

    final serializedLogs = records.join('\n');
    expect(serializedLogs, isNot(contains('private-child-data')));
    expect(serializedLogs, isNot(contains('student-private-id')));
    expect(serializedLogs, isNot(contains('Pessoa responsável')));
  });
}
