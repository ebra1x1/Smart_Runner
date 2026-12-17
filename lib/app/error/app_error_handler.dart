import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:smart_runner/app/error/app_error.dart';
import 'package:smart_runner/core/logging/app_logger.dart';

/// Routes framework errors and uncaught asynchronous errors to the logger.
///
/// `install` / `uninstall` are symmetric so tests (and any future restart of
/// the app root) can restore the previous global handlers.
class AppErrorHandler {
  AppErrorHandler({required AppLogger logger, required bool isProduction})
    : _logger = logger,
      _isProduction = isProduction;

  final AppLogger _logger;
  final bool _isProduction;

  static AppErrorHandler? _installedOwner;
  static FlutterExceptionHandler? _installedPreviousFlutterHandler;
  static ErrorCallback? _installedPreviousPlatformHandler;
  static FlutterExceptionHandler? _installedFlutterHandler;
  static ErrorCallback? _installedPlatformHandler;
  bool _installed = false;

  void install() {
    if (_installed || identical(_installedOwner, this)) return;
    if (_installedOwner != null) return;
    _installedPreviousFlutterHandler = FlutterError.onError;
    _installedPreviousPlatformHandler = PlatformDispatcher.instance.onError;
    _installedOwner = this;
    _installedFlutterHandler = handleFlutterError;
    _installedPlatformHandler = handleAsyncError;
    FlutterError.onError = _installedFlutterHandler;
    PlatformDispatcher.instance.onError = _installedPlatformHandler;
    _installed = true;
  }

  void uninstall() {
    if (!_installed || !identical(_installedOwner, this)) return;
    if (identical(FlutterError.onError, _installedFlutterHandler)) {
      FlutterError.onError = _installedPreviousFlutterHandler;
    }
    if (identical(
      PlatformDispatcher.instance.onError,
      _installedPlatformHandler,
    )) {
      PlatformDispatcher.instance.onError = _installedPreviousPlatformHandler;
    }
    _installedOwner = null;
    _installed = false;
    _installedPreviousFlutterHandler = null;
    _installedPreviousPlatformHandler = null;
    _installedFlutterHandler = null;
    _installedPlatformHandler = null;
  }

  void handleFlutterError(FlutterErrorDetails details) {
    final error = AppError(
      kind: AppErrorKind.unexpected,
      cause: details.exception,
      stackTrace: details.stack,
    );
    _logger.error(
      'Flutter framework error',
      error: error.cause,
      stackTrace: error.stackTrace,
    );
    // Keep the full, readable report in the console while developing.
    if (!_isProduction) {
      try {
        FlutterError.presentError(details);
      } catch (_) {
        // Diagnostics must not replace application error handling.
      }
    }
  }

  /// Returns `true` to mark the error as handled.
  bool handleAsyncError(Object error, StackTrace stackTrace) {
    _logger.error(
      'Unhandled asynchronous error',
      error: error,
      stackTrace: stackTrace,
    );
    return true;
  }
}
