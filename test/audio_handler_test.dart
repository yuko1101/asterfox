import 'dart:async';

import 'package:asterfox/main.dart';
import 'package:asterfox/music/manager/audio_handler.dart';
import 'package:asterfox/music/manager/audio_player.dart';
import 'package:asterfox/music/manager/music_manager.dart';
import 'package:asterfox/music/music_data/music_data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:media_kit/media_kit.dart';

class _Player extends Fake implements AudioPlayer {
  @override
  final musicManager = MusicManager(false);

  @override
  final _Events stream = _Events();

  @override
  PlayerState state = const PlayerState();

  void update(Playlist playlist, {Duration? duration}) {
    state = state.copyWith(playlist: playlist);
    stream.playlists.add(playlist);
    if (duration != null) stream.durations.add(duration);
  }
}

class _Events extends Fake implements PlayerStream {
  final playlists = StreamController<Playlist>.broadcast(sync: true);
  final durations = StreamController<Duration>.broadcast(sync: true);

  @override
  Stream<Playlist> get playlist => playlists.stream;

  @override
  Stream<Duration> get duration => durations.stream;
}

Media _song(String id) {
  final song = MusicData<CachingEnabled>(
    type: MusicType.url,
    remoteAudioUrl: 'https://example.com/$id',
    remoteImageUrl: '',
    title: id,
    description: '',
    author: '',
    keywords: const [],
    audioId: id,
    duration: const Duration(minutes: 1),
    volume: 1,
    lyrics: '',
    songStoredAt: null,
    size: null,
    caching: CachingEnabled(id),
  );
  addTearDown(song.destroy);
  return Media(song.remoteAudioUrl, extras: {'key': id});
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => localPath = '/nonexistent');

  test('removing the current song in shuffle changes the media item once',
      () async {
    final player = _Player();
    final handler = SessionAudioHandler(player, true, true);
    addTearDown(player.stream.playlists.close);
    addTearDown(player.stream.durations.close);
    final a = _song('a'), b = _song('b'), c = _song('c');

    final changes =
        handler.mediaItem.map((item) => item?.id).distinct().toList();

    player.update(Playlist([a, b, c]), duration: const Duration(seconds: 60));
    // Shuffling moves A to index 1. Removing it puts C at the same index.
    player.update(Playlist([b, a, c], index: 1));
    player.update(Playlist([b, c], index: 1),
        duration: const Duration(seconds: 62));
    await handler.mediaItem.close();

    expect(await changes, [null, 'a', 'c']);
    expect(handler.queue.value.map((item) => item.id), ['b', 'c']);
    expect(handler.mediaItem.value?.duration, const Duration(seconds: 62));
  });

  test('removing the song above the current song keeps Now Playing in sync',
      () async {
    final player = _Player();
    final handler = SessionAudioHandler(player, true, true);
    addTearDown(player.stream.playlists.close);
    addTearDown(player.stream.durations.close);
    final a = _song('a'), b = _song('b'), c = _song('c');

    // Start with a shuffled queue and A already playing at index 1.
    player.update(Playlist([b, a, c], index: 1),
        duration: const Duration(seconds: 60));
    expect(handler.mediaItem.value?.id, 'a');
    final changes =
        handler.mediaItem.map((item) => item?.id).distinct().toList();

    // Removing B shifts A to index 0 without starting a new track.
    player.update(Playlist([a, c]));
    await handler.mediaItem.close();

    expect(await changes, ['a']);
    expect(handler.queue.value.map((item) => item.id), ['a', 'c']);
  });
}
