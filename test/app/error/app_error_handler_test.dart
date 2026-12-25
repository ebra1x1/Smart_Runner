import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/app/error/app_error_handler.dart';
import 'package:smart_runner/app/error/app_error_messages.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_ar.dart';
import 'package:smart_runner/core/localization/generated/app_localizations_en.dart';

import '../../helpers/test_helpers.dart';

void main() {
  late RecordingLogger logger;
  late AppErrorHandler handler;

  setUp(() {
    logger = RecordingLogger();
    handler = AppErrorHandler(logger: logger, isProduction: true);
  });

  test('framework errors are logged', () {
    handler.handleFlutterError(
      FlutterErrorDetails(
        exception: StateError('x'),
        stack: StackTrace.current,
      ),
    );

    expect(logger.errors, hasLength(1));
  });

  test('async errors are logged and reported as handled', () {
    final handled = handler.handleAsyncError(
      StateError('x'),
      StackTrace.current,
    );

    expect(handled, isTrue);
    expect(logger.errors, hasLength(1));
  });

  test('install replaces the global handlers and uninstall restores them', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    addTearDown(handler.uninstall);

    handler.install();
    handler.install(); // installing twice must not lose the original handlers
    expect(FlutterError.onError, isNot(same(previousFlutterHandler)));

    handler.uninstall();
    expect(FlutterError.onError, same(previousFlutterHandler));
    expect(PlatformDispatcher.instance.onError, same(previousPlatformHandler));
  });

  test('a second handler cannot replace the active original installation', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    final second = AppErrorHandler(
      logger: RecordingLogger(),
      isProduction: true,
    );
    addTearDown(handler.uninstall);
    addTearDown(second.uninstall);

    handler.install();
    second.install();

    expect(FlutterError.onError, isNot(same(previousFlutterHandler)));
    handler.uninstall();
    expect(FlutterError.onError, same(previousFlutterHandler));
    expect(PlatformDispatcher.instance.onError, same(previousPlatformHandler));
  });

  test('non-owner uninstall does not affect active installation', () {
    final second = AppErrorHandler(
      logger: RecordingLogger(),
      isProduction: true,
    );
    handler.install();
    addTearDown(handler.uninstall);

    second.uninstall();

    expect(FlutterError.onError, isNotNull);
    expect(PlatformDispatcher.instance.onError, isNotNull);
  });

  test('external Flutter handler replacement is preserved', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    void externalHandler(FlutterErrorDetails _) {}
    handler.install();
    FlutterError.onError = externalHandler;
    addTearDown(() {
      handler.uninstall();
      FlutterError.onError = previousFlutterHandler;
      PlatformDispatcher.instance.onError = previousPlatformHandler;
    });

    handler.uninstall();

    expect(FlutterError.onError, same(externalHandler));
  });

  test('external platform handler replacement is preserved', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    bool externalHandler(Object _, StackTrace __) => true;
    handler.install();
    PlatformDispatcher.instance.onError = externalHandler;
    addTearDown(() {
      handler.uninstall();
      FlutterError.onError = previousFlutterHandler;
      PlatformDispatcher.instance.onError = previousPlatformHandler;
    });

    handler.uninstall();

    expect(PlatformDispatcher.instance.onError, same(externalHandler));
  });

  test('installation works again after completed uninstall', () {
    final previousFlutterHandler = FlutterError.onError;
    final previousPlatformHandler = PlatformDispatcher.instance.onError;
    addTearDown(() {
      handler.uninstall();
      FlutterError.onError = previousFlutterHandler;
      PlatformDispatcher.instance.onError = previousPlatformHandler;
    });

    handler.install();
    handler.uninstall();
    handler.install();

    expect(FlutterError.onError, isNot(same(previousFlutterHandler)));
    expect(
      PlatformDispatcher.instance.onError,
      isNot(same(previousPlatformHandler)),
    );
  });

  test('user messages depend on the error kind only, in both languages', () {
    final en = AppLocalizationsEn();
    final ar = AppLocalizationsAr();
    final startup = AppError(
      kind: AppErrorKind.startup,
      cause: StateError('national id 123'),
    );
    const unexpected = AppError(kind: AppErrorKind.unexpected);

    expect(startup.userMessage(en), en.errorStartup);
    expect(startup.userMessage(ar), ar.errorStartup);
    expect(unexpected.userMessage(en), en.errorUnexpected);
    expect(startup.userMessage(en), isNot(contains('123')));
  });
}
