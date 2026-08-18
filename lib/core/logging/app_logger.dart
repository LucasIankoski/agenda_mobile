import 'dart:developer' as developer;
import 'dart:math';

import 'package:flutter/foundation.dart';

const correlationIdExtraKey = 'correlationId';

enum AppLogLevel { debug, info, warning, error }

typedef AppLogSink = void Function(AppLogRecord record);

class AppLogRecord {
  final AppLogLevel level;
  final String event;
  final String? correlationId;
  final Map<String, Object?> metadata;

  const AppLogRecord({
    required this.level,
    required this.event,
    required this.correlationId,
    required this.metadata,
  });

  @override
  String toString() {
    final correlation =
        correlationId == null ? '' : ' correlationId=$correlationId';
    return '${level.name} $event$correlation metadata=$metadata';
  }
}

class CorrelationIdGenerator {
  final Random _random;

  CorrelationIdGenerator({Random? random})
      : _random = random ?? Random.secure();

  String next() {
    final bytes = List<int>.generate(12, (_) => _random.nextInt(256));
    final value =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return 'corr_$value';
  }

  static bool isValid(String? value) {
    return value != null && RegExp(r'^corr_[a-f0-9]{24}$').hasMatch(value);
  }
}

class TelemetrySanitizer {
  static const redacted = '[REDACTED]';

  static const _sensitiveKeyFragments = <String>{
    'address',
    'aluno',
    'authorization',
    'child',
    'crianca',
    'diario',
    'diary',
    'email',
    'endereco',
    'foto',
    'image',
    'imagem',
    'message',
    'mobile',
    'name',
    'nome',
    'note',
    'password',
    'payload',
    'phone',
    'photo',
    'recado',
    'secret',
    'student',
    'telefone',
    'token',
  };

  static final _bearerPattern = RegExp(r'\bBearer\s+\S+', caseSensitive: false);
  static final _jwtPattern = RegExp(
    r'\beyJ[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\.[A-Za-z0-9_-]+\b',
  );
  static final _emailPattern = RegExp(
    r'\b[A-Z0-9._%+-]+@[A-Z0-9.-]+\.[A-Z]{2,}\b',
    caseSensitive: false,
  );
  static final _phonePattern = RegExp(r'(?<!\w)(?:\+?\d[\s().-]?){8,15}(?!\w)');

  static Map<String, Object?> sanitizeMetadata(Map<String, Object?> metadata) {
    return Map.unmodifiable(
      metadata.map(
        (key, value) => MapEntry(key, _sanitizeValue(value, key: key)),
      ),
    );
  }

  static Object? _sanitizeValue(Object? value, {String? key}) {
    if (key != null && _isSensitiveKey(key)) return redacted;
    if (value == null || value is num || value is bool) return value;
    if (value is String) return _sanitizeString(value);
    if (value is Map) {
      return Map.unmodifiable(
        value.map((nestedKey, nestedValue) {
          final safeKey = nestedKey.toString();
          return MapEntry(safeKey, _sanitizeValue(nestedValue, key: safeKey));
        }),
      );
    }
    if (value is Iterable) {
      return List.unmodifiable(value.map((item) => _sanitizeValue(item)));
    }
    return value.runtimeType.toString();
  }

  static bool _isSensitiveKey(String key) {
    final normalized = key.toLowerCase();
    return _sensitiveKeyFragments.any(normalized.contains);
  }

  static String _sanitizeString(String value) {
    var sanitized = value
        .replaceAll(_bearerPattern, 'Bearer $redacted')
        .replaceAll(_jwtPattern, redacted)
        .replaceAll(_emailPattern, redacted)
        .replaceAll(_phonePattern, redacted);
    if (sanitized.length > 160) {
      sanitized = '${sanitized.substring(0, 160)}...';
    }
    return sanitized;
  }
}

class AppLogger {
  final bool enabled;
  final AppLogSink _sink;

  AppLogger({bool? enabled, AppLogSink? sink})
      : enabled = enabled ?? !kReleaseMode,
        _sink = sink ?? _writeToDeveloperLog;

  void debug(
    String event, {
    String? correlationId,
    Map<String, Object?> metadata = const {},
  }) {
    _log(
      AppLogLevel.debug,
      event,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  void info(
    String event, {
    String? correlationId,
    Map<String, Object?> metadata = const {},
  }) {
    _log(
      AppLogLevel.info,
      event,
      correlationId: correlationId,
      metadata: metadata,
    );
  }

  void warning(
    String event, {
    String? correlationId,
    Map<String, Object?> metadata = const {},
    Object? error,
  }) {
    _log(
      AppLogLevel.warning,
      event,
      correlationId: correlationId,
      metadata: metadata,
      error: error,
    );
  }

  void error(
    String event, {
    String? correlationId,
    Map<String, Object?> metadata = const {},
    Object? error,
  }) {
    _log(
      AppLogLevel.error,
      event,
      correlationId: correlationId,
      metadata: metadata,
      error: error,
    );
  }

  void _log(
    AppLogLevel level,
    String event, {
    required String? correlationId,
    required Map<String, Object?> metadata,
    Object? error,
  }) {
    if (!enabled) return;

    final safeEvent =
        RegExp(r'^[a-z0-9_.-]+$').hasMatch(event) ? event : 'invalid_event';
    final safeMetadata = TelemetrySanitizer.sanitizeMetadata({
      ...metadata,
      if (error != null) 'errorType': error.runtimeType.toString(),
    });

    _sink(
      AppLogRecord(
        level: level,
        event: safeEvent,
        correlationId: CorrelationIdGenerator.isValid(correlationId)
            ? correlationId
            : null,
        metadata: safeMetadata,
      ),
    );
  }

  static void _writeToDeveloperLog(AppLogRecord record) {
    developer.log(
      record.toString(),
      name: 'agenda_online.telemetry',
      level: _developerLevel(record.level),
    );
  }

  static int _developerLevel(AppLogLevel level) {
    switch (level) {
      case AppLogLevel.debug:
        return 500;
      case AppLogLevel.info:
        return 800;
      case AppLogLevel.warning:
        return 900;
      case AppLogLevel.error:
        return 1000;
    }
  }
}

final appLogger = AppLogger();
