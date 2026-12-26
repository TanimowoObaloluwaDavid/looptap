import 'dart:async';

import 'package:flutter/services.dart';

/// Thin typed wrapper around the Android accessibility engine.
class NativeBridge {
  static const MethodChannel _method = MethodChannel('looptap/native');
  static const EventChannel _events = EventChannel('looptap/events');

  Stream<Map<String, dynamic>> get events => _events
      .receiveBroadcastStream()
      .map((event) => Map<String, dynamic>.from(event as Map));

  Future<bool> isEngineEnabled() async {
    try {
      return await _method.invokeMethod<bool>('isEngineEnabled') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<Map<String, dynamic>> getStatus() async {
    try {
      final raw = await _method.invokeMethod<Map>('getStatus');
      return raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(raw);
    } on PlatformException {
      return <String, dynamic>{};
    } on MissingPluginException {
      return <String, dynamic>{};
    }
  }

  Future<Map<String, dynamic>> getScreenInfo() async {
    try {
      final raw = await _method.invokeMethod<Map>('getScreenInfo');
      return raw == null ? <String, dynamic>{} : Map<String, dynamic>.from(raw);
    } on PlatformException {
      return <String, dynamic>{};
    } on MissingPluginException {
      return <String, dynamic>{};
    }
  }

  Future<bool> startRecording({
    int countdownMs = 4000,
    bool manualStart = false,
  }) async {
    try {
      return await _method.invokeMethod<bool>('startRecording', {
            'countdownMs': countdownMs,
            'manualStart': manualStart,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stopRecording() async {
    try {
      await _method.invokeMethod<void>('stopRecording');
    } on PlatformException {
      // No-op: the controller re-syncs status on resume.
    } on MissingPluginException {
      // Running on a non-Android host.
    }
  }

  Future<bool> startPlayback({
    required String macroJson,
    required String optionsJson,
  }) async {
    try {
      return await _method.invokeMethod<bool>('startPlayback', {
            'macro': macroJson,
            'options': optionsJson,
          }) ??
          false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> stopPlayback() async {
    try {
      await _method.invokeMethod<void>('stopPlayback');
    } on PlatformException {
      // No-op.
    } on MissingPluginException {
      // Running on a non-Android host.
    }
  }

  Future<String?> getLastRecording() async {
    try {
      return await _method.invokeMethod<String>('getLastRecording');
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _method.invokeMethod<void>('openAccessibilitySettings');
    } on PlatformException {
      // Settings could not be opened; the UI keeps the manual instructions visible.
    } on MissingPluginException {
      // Non-Android host.
    }
  }

  Future<void> openAppDetails() async {
    try {
      await _method.invokeMethod<void>('openAppDetails');
    } on PlatformException {
      // No-op.
    } on MissingPluginException {
      // Non-Android host.
    }
  }

  Future<void> minimizeApp() async {
    try {
      await _method.invokeMethod<void>('minimizeApp');
    } on PlatformException {
      // No-op.
    } on MissingPluginException {
      // Non-Android host.
    }
  }
}
