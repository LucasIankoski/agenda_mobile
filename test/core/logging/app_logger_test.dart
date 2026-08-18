import 'dart:math';

import 'package:agenda_online/core/logging/app_logger.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppLogger', () {
    test(
      'redacts sensitive metadata and never serializes the error message',
      () {
        final records = <AppLogRecord>[];
        final logger = AppLogger(enabled: true, sink: records.add);

        logger.error(
          'diary.request_failed',
          correlationId: 'child-name-as-correlation',
          metadata: {
            'statusCode': 422,
            'authorization': 'Bearer token-value',
            'phone': '+55 (41) 99999-1111',
            'studentName': 'Nome da criança',
            'nested': {
              'photoUrl': 'https://example.test/private-photo.jpg',
              'detail': 'contato@example.test',
            },
          },
          error: StateError('conteúdo privado do diário'),
        );

        expect(records, hasLength(1));
        final record = records.single;
        final nested = record.metadata['nested']! as Map;

        expect(record.correlationId, isNull);
        expect(record.metadata['statusCode'], 422);
        expect(record.metadata['authorization'], TelemetrySanitizer.redacted);
        expect(record.metadata['phone'], TelemetrySanitizer.redacted);
        expect(record.metadata['studentName'], TelemetrySanitizer.redacted);
        expect(nested['photoUrl'], TelemetrySanitizer.redacted);
        expect(nested['detail'], TelemetrySanitizer.redacted);
        expect(record.metadata['errorType'], 'StateError');

        final serialized = record.toString();
        expect(serialized, isNot(contains('token-value')));
        expect(serialized, isNot(contains('99999')));
        expect(serialized, isNot(contains('Nome da criança')));
        expect(serialized, isNot(contains('private-photo')));
        expect(serialized, isNot(contains('conteúdo privado')));
      },
    );

    test('does not emit records when disabled', () {
      final records = <AppLogRecord>[];
      final logger = AppLogger(enabled: false, sink: records.add);

      logger.info('diary.list_completed', metadata: {'receivedCount': 1});

      expect(records, isEmpty);
    });
  });

  test('correlation ids are opaque and unique', () {
    final generator = CorrelationIdGenerator(random: Random(42));

    final first = generator.next();
    final second = generator.next();

    expect(CorrelationIdGenerator.isValid(first), isTrue);
    expect(CorrelationIdGenerator.isValid(second), isTrue);
    expect(first, isNot(second));
  });
}
