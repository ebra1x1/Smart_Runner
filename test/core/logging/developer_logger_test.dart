import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/core/logging/app_logger.dart';
import 'package:smart_runner/core/logging/developer_logger.dart';

void main() {
  late List<({LogLevel level, String message, Object? error})> records;

  LogSink collect() =>
      (level, message, {error, stackTrace}) =>
          records.add((level: level, message: message, error: error));

  setUp(() => records = []);

  test('production keeps only the error type, never its text', () {
    final logger = DeveloperLogger(isProduction: true, sink: collect());

    logger.error('failed', error: StateError('national id 29801011234567'));

    expect(records.single.error, 'StateError');
  });

  test('production hides debug records but keeps info and errors', () {
    final logger = DeveloperLogger(isProduction: true, sink: collect());

    logger.debug('details');
    logger.info('started');

    expect(records.map((r) => r.level), [LogLevel.info]);
  });

  test('development keeps debug records and the full error object', () {
    final logger = DeveloperLogger(isProduction: false, sink: collect());
    final error = StateError('details');

    logger.debug('details');
    logger.warning('careful', error: error);

    expect(records.map((r) => r.level), [LogLevel.debug, LogLevel.warning]);
    expect(records.last.error, same(error));
  });

  test(
    'production removes stack traces and logging sink failures are safe',
    () {
      final logger = DeveloperLogger(
        isProduction: true,
        sink: (level, message, {error, stackTrace}) {
          expect(stackTrace, isNull);
          throw StateError('sink failure');
        },
      );

      expect(
        () => logger.error(
          'failed',
          error: StateError('national id 29801011234567'),
          stackTrace: StackTrace.current,
        ),
        returnsNormally,
      );
    },
  );
}
