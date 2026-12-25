import 'package:speech_to_text/speech_to_text.dart';

/// Lightweight wrapper around speech_to_text tuned for Bangla (bn_BD / bn_IN).
class VoiceService {
  VoiceService._();
  static final VoiceService instance = VoiceService._();

  final SpeechToText _speech = SpeechToText();
  bool _initialized = false;
  String? _preferredLocaleId;

  bool get isListening => _speech.isListening;
  String? get activeLocaleId => _preferredLocaleId;

  Future<({bool available, String? errorMessage})> ensureInitialized({
    void Function(String status)? onStatus,
    void Function(String error)? onError,
  }) async {
    try {
      final ok = await _speech.initialize(
        onStatus: (s) => onStatus?.call(s),
        onError: (e) => onError?.call(e.errorMsg),
      );
      _initialized = ok;
      if (!ok) {
        return (
          available: false,
          errorMessage:
              'ভয়েস ইনপুট চালু করা যায়নি। মাইক্রোফোন পারমিশন ও Google Speech সার্ভিস চেক করুন।',
        );
      }

      if (_preferredLocaleId == null) {
        try {
          final locales = await _speech.locales();
          final bnBd = locales.where(
            (l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'bn_bd',
          );
          final bnIn = locales.where(
            (l) => l.localeId.toLowerCase().replaceAll('-', '_') == 'bn_in',
          );
          final anyBn = locales.where(
            (l) => l.localeId.toLowerCase().startsWith('bn'),
          );
          if (bnBd.isNotEmpty) {
            _preferredLocaleId = bnBd.first.localeId;
          } else if (bnIn.isNotEmpty) {
            _preferredLocaleId = bnIn.first.localeId;
          } else if (anyBn.isNotEmpty) {
            _preferredLocaleId = anyBn.first.localeId;
          } else {
            _preferredLocaleId = 'bn_BD';
          }
        } catch (_) {
          _preferredLocaleId = 'bn_BD';
        }
      }
      return (available: true, errorMessage: null);
    } catch (e) {
      return (
        available: false,
        errorMessage: 'ভয়েস সার্ভিস পাওয়া যায়নি: $e',
      );
    }
  }

  Future<void> startListening({
    required void Function(String words, bool isFinal) onResult,
  }) async {
    if (!_initialized) {
      final init = await ensureInitialized();
      if (!init.available) {
        throw StateError(init.errorMessage ?? 'Voice unavailable');
      }
    }
    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        localeId: _preferredLocaleId ?? 'bn_BD',
        partialResults: true,
        cancelOnError: true,
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 4),
        listenMode: ListenMode.dictation,
      ),
    );
  }

  Future<void> stop() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }

  Future<void> cancel() async {
    if (_speech.isListening) {
      await _speech.cancel();
    }
  }
}
