import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';

import '../../../core/providers/repository_providers.dart';
import '../../bible/domain/models/bible_verse.dart';
import '../../bible/presentation/providers/bible_reader_target.dart';
import '../../bible/presentation/providers/bible_reader_target_provider.dart';
import '../../settings/presentation/providers/settings_providers.dart';
import 'reader_tools_provider.dart';

class NarrationState {
  const NarrationState({
    this.verses = const [],
    this.index = 0,
    this.playing = false,
    this.error,
    this.sleepUntil,
  });
  final List<BibleVerse> verses;
  final int index;
  final bool playing;
  final String? error;
  final DateTime? sleepUntil;
  BibleVerse? get current => index < verses.length ? verses[index] : null;
}

final narrationProvider =
    StateNotifierProvider<NarrationController, NarrationState>(
      (ref) => NarrationController(ref),
    );

class NarrationController extends StateNotifier<NarrationState> {
  NarrationController(this.ref) : super(const NarrationState()) {
    _channel.setMethodCallHandler((call) async {
      if (call.arguments != _utterance || !state.playing) return;
      if (call.method == 'done') {
        if (state.index + 1 >= state.verses.length) {
          stop();
        } else {
          state = NarrationState(
            verses: state.verses,
            index: state.index + 1,
            playing: true,
            sleepUntil: state.sleepUntil,
          );
          await _speak();
        }
      } else if (call.method == 'error') {
        _fail('Speech playback failed. Check device voice settings.');
      }
    });
  }
  final Ref ref;
  static const _channel = MethodChannel('bible_app/speech');
  Timer? _sleep;
  String _utterance = '';
  int _generation = 0;
  String _language = 'en';
  double _rate = 1;

  Future<void> start(int version, int book, int chapter, int verse) async {
    final generation = ++_generation;
    await _channel.invokeMethod<void>('stop').catchError((Object _) {});
    try {
      final repo = ref.read(bibleRepositoryProvider);
      final verses = await repo.getVerses(
        versionId: version,
        bookId: book,
        chapterNumber: chapter,
      );
      final versions = await repo.getVersions();
      final settings = await ref.read(appSettingsProvider.future);
      if (generation != _generation || !mounted) return;
      final index = verses.indexWhere((v) => v.verseNumber >= verse);
      if (index < 0) return;
      _language =
          versions
                  .where((v) => v.id == version)
                  .firstOrNull
                  ?.code
                  .toUpperCase() ==
              'SWA'
          ? 'sw'
          : 'en';
      _rate = (double.tryParse(settings['narration_speed'] ?? '') ?? 1)
          .clamp(.5, 2.0)
          .toDouble();
      state = NarrationState(
        verses: verses,
        index: index,
        playing: true,
        sleepUntil: state.sleepUntil,
      );
      await _speak();
    } catch (e) {
      if (mounted && generation == _generation) _fail('$e');
    }
  }

  Future<void> _speak() async {
    final verse = state.current;
    if (verse == null || !state.playing) return;
    final generation = _generation;
    _utterance = '$generation:${verse.verseNumber}';
    ref.read(narrationVerseProvider.notifier).state = (
      version: verse.versionId,
      book: verse.bookId,
      chapter: verse.chapterNumber,
      verse: verse.verseNumber,
    );
    ref
        .read(bibleReaderTargetProvider.notifier)
        .setTarget(
          BibleReaderTarget(
            versionId: verse.versionId,
            bookId: verse.bookId,
            chapterNumber: verse.chapterNumber,
            verseNumber: verse.verseNumber,
          ),
        );
    for (var attempt = 0; attempt < 8; attempt++) {
      try {
        await _channel.invokeMethod<void>('speak', {
          'id': _utterance,
          'text': verse.text,
          'language': _language,
          'rate': _rate,
        });
        return;
      } on PlatformException catch (e) {
        if (e.code == 'not_ready' && attempt < 7) {
          await Future<void>.delayed(const Duration(milliseconds: 400));
          if (!mounted || generation != _generation || !state.playing) return;
        } else {
          if (mounted && generation == _generation) {
            _fail(e.message ?? 'Speech unavailable.');
          }
          return;
        }
      } on MissingPluginException {
        if (mounted) _fail('Audio reading is available on Android.');
        return;
      }
    }
  }

  void _fail(String error) {
    ref.read(narrationVerseProvider.notifier).state = null;
    state = NarrationState(
      verses: state.verses,
      index: state.index,
      error: error,
      sleepUntil: state.sleepUntil,
    );
  }

  void pause() {
    ++_generation;
    _channel.invokeMethod<void>('stop').catchError((Object _) {});
    ref.read(narrationVerseProvider.notifier).state = null;
    state = NarrationState(
      verses: state.verses,
      index: state.index,
      sleepUntil: state.sleepUntil,
    );
  }

  Future<void> resume() async {
    if (state.current == null) return;
    ++_generation;
    state = NarrationState(
      verses: state.verses,
      index: state.index,
      playing: true,
      sleepUntil: state.sleepUntil,
    );
    await _speak();
  }

  void stop() {
    ++_generation;
    _sleep?.cancel();
    _channel.invokeMethod<void>('stop').catchError((Object _) {});
    ref.read(narrationVerseProvider.notifier).state = null;
    state = const NarrationState();
  }

  void setSleep(Duration? duration) {
    _sleep?.cancel();
    final until = duration == null ? null : DateTime.now().add(duration);
    if (duration != null) _sleep = Timer(duration, stop);
    state = NarrationState(
      verses: state.verses,
      index: state.index,
      playing: state.playing,
      error: state.error,
      sleepUntil: until,
    );
  }

  @override
  void dispose() {
    _sleep?.cancel();
    _channel.setMethodCallHandler(null);
    _channel.invokeMethod<void>('stop').catchError((Object _) {});
    super.dispose();
  }
}

class NarrationSheet extends ConsumerWidget {
  const NarrationSheet({
    required this.version,
    required this.book,
    required this.chapter,
    required this.verse,
    super.key,
  });
  final int version, book, chapter, verse;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(narrationProvider);
    final controller = ref.read(narrationProvider.notifier);
    final same =
        state.current?.bookId == book &&
        state.current?.chapterNumber == chapter &&
        state.current?.versionId == version;
    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Audio reading',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (state.error != null)
                Text(
                  state.error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (same)
                Text('Verse ${state.current!.verseNumber} of this chapter'),
              FilledButton.icon(
                icon: Icon(
                  same && state.playing ? Icons.pause : Icons.play_arrow,
                ),
                label: Text(same && state.playing ? 'Pause' : 'Read aloud'),
                onPressed: () {
                  if (same && state.playing) {
                    controller.pause();
                  } else if (same) {
                    controller.resume();
                  } else {
                    controller.start(version, book, chapter, verse);
                  }
                },
              ),
              if (state.current != null)
                TextButton.icon(
                  onPressed: controller.stop,
                  icon: const Icon(Icons.stop),
                  label: const Text('Stop'),
                ),
              Wrap(
                spacing: 8,
                children: [
                  const Chip(label: Text('Sleep timer')),
                  for (final minutes in [5, 15, 30])
                    ActionChip(
                      label: Text('$minutes min'),
                      onPressed: () =>
                          controller.setSleep(Duration(minutes: minutes)),
                    ),
                  if (state.sleepUntil != null)
                    ActionChip(
                      label: const Text('Cancel timer'),
                      onPressed: () => controller.setSleep(null),
                    ),
                ],
              ),
              if (state.sleepUntil != null)
                Text(
                  'Sleep timer active until ${TimeOfDay.fromDateTime(state.sleepUntil!).format(context)}',
                ),
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
