import 'package:flutter/foundation.dart';
import 'package:speech_to_text/speech_to_text.dart';

/// Dịch vụ nhận dạng giọng nói tiếng Việt (`vi_VN`) trên thiết bị với fallback an toàn.
class SpeechInputService {
  SpeechInputService({SpeechToText? speech})
      : _speech = speech ?? SpeechToText();

  final SpeechToText _speech;
  bool _initialized = false;
  bool _available = false;
  String? _viLocaleId;

  bool get isAvailable => _available;
  bool get isListening => _speech.isListening;

  Future<bool> init({
    required ValueChanged<bool> onListeningChanged,
    required ValueChanged<String> onError,
  }) async {
    if (_initialized) return _available;
    _initialized = true;

    try {
      _available = await _speech.initialize(
        onStatus: (status) {
          onListeningChanged(status == SpeechToText.listeningStatus);
        },
        onError: (err) {
          onListeningChanged(false);
          onError(mapErrorMessage(err.errorMsg));
        },
        options: [
          SpeechToText.androidNoBluetooth,
          SpeechToText.iosNoBluetooth,
        ],
      );

      if (_available) {
        try {
          final locales = await _speech.locales();
          final exact = locales
              .where(
                (l) =>
                    l.localeId.toLowerCase() == 'vi_vn' ||
                    l.localeId.toLowerCase() == 'vi-vn',
              )
              .firstOrNull;
          final partial = locales
              .where((l) => l.localeId.toLowerCase().startsWith('vi'))
              .firstOrNull;
          _viLocaleId = exact?.localeId ?? partial?.localeId ?? 'vi_VN';
        } catch (_) {
          _viLocaleId = 'vi_VN';
        }
      }
    } catch (_) {
      _available = false;
    }

    return _available;
  }

  Future<bool> startListening({
    required ValueChanged<String> onResult,
    ValueChanged<double>? onSoundLevel,
  }) async {
    if (!_available) return false;
    try {
      await _speech.listen(
        onResult: (result) {
          onResult(result.recognizedWords);
        },
        onSoundLevelChange: onSoundLevel,
        listenOptions: SpeechListenOptions(
          localeId: _viLocaleId ?? 'vi_VN',
          partialResults: true,
          cancelOnError: true,
          listenMode: ListenMode.dictation,
          listenFor: const Duration(seconds: 20),
          pauseFor: const Duration(seconds: 3),
        ),
      );
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> stop() async {
    if (!_available) return;
    try {
      await _speech.stop();
    } catch (_) {
      // Bỏ qua lỗi khi dừng trên nền tảng không hỗ trợ
    }
  }

  Future<void> cancel() async {
    if (!_available) return;
    try {
      await _speech.cancel();
    } catch (_) {
      // Bỏ qua lỗi khi hủy trên nền tảng không hỗ trợ
    }
  }

  static String mapErrorMessage(String code) {
    final lower = code.toLowerCase();
    if (lower.contains('permission')) {
      return 'Chưa có quyền Micro. Hãy cấp quyền Micro trong Cài đặt hoặc gõ câu trực tiếp bên dưới.';
    }
    if (lower.contains('no_match') || lower.contains('speech_timeout')) {
      return 'Chưa nghe rõ câu nói. Hãy bấm Micro nói lại hoặc gõ câu trực tiếp bên dưới.';
    }
    if (lower.contains('network')) {
      return 'Dịch vụ giọng nói cần kết nối mạng. Bạn vẫn có thể gõ câu tiếng Việt offline bên dưới.';
    }
    if (lower.contains('language')) {
      return 'Thiết bị chưa cài gói giọng nói tiếng Việt. Bạn vẫn có thể gõ câu nhanh bên dưới.';
    }
    if (lower.contains('audio')) {
      return 'Không thể thu âm từ micro thiết bị. Bạn vẫn có thể gõ câu nhanh bên dưới.';
    }
    return 'Không thể nhận dạng giọng nói lúc này ($code). Bạn hãy gõ câu trực tiếp bên dưới nhé.';
  }
}
