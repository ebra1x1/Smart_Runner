import 'dart:developer' as developer;

import 'package:smart_runner/core/logging/app_logger.dart';

/// Receives finished log records. Replaceable so tests can capture output.
typedef LogSink =
    void Function(
      LogLevel level,
      String message, {
      Object? error,
      StackTrace? stackTrace,
    });

/// Logger backed by `dart:developer`.
///
/// In production it hides debug records and reduces any error object to its
/// type name, because an exception's text can carry customer data
/// (for example a value that failed to parse).
class DeveloperLogger implements AppLogger {
  DeveloperLogger({required this.isProduction, LogSink? sink})
    : _sink = sink ?? _developerSink;

  final bool isProduction;
  final LogSink _sink;

  @override
  void debug(String message) {
    if (isProduction) return;
    _sinkSafely(LogLevel.debug, message);
  }

  @override
  void info(String message) => _sinkSafely(LogLevel.info, message);

  @override
  void warning(String message, {Object? error, StackTrace? stackTrace}) =>
      _write(LogLevel.warning, message, error, stackTrace);

  @override
  void error(String message, {Object? error, StackTrace? stackTrace}) =>
      _write(LogLevel.error, message, error, stackTrace);

  void _write(
    LogLevel level,
    String message,
    Object? error,
    StackTrace? stackTrace,
  ) {
    final Object? safeError = isProduction && error != null
        ? error.runtimeType.toString()
        : error;
    _sinkSafely(
      level,
      message,
      error: safeError,
      stackTrace: isProduction ? null : stackTrace,
    );
  }

  void _sinkSafely(
    LogLevel level,
    String message, {
    Object? error,
    StackTrace? stackTrace,
  }) {
    try {
      _sink(level, message, error: error, stackTrace: stackTrace);
    } catch (_) {
      // Logging must never disrupt application control flow.
    }
  }
}

void _developerSink(
  LogLevel level,
  String message, {
  Object? error,
  StackTrace? stackTrace,
}) {
  developer.log(
    message,
    name: 'smart_runner',
    level: switch (level) {
      LogLevel.debug => 500,
      LogLevel.info => 800,
      LogLevel.warning => 900,
      LogLevel.error => 1000,
    },
    error: error,
    stackTrace: stackTrace,
  );
}
