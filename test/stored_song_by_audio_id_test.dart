import 'dart:io';

import 'package:asterfox/data/local_musics_data.dart';
import 'package:asterfox/main.dart';
import 'package:asterfox/music/music_data/music_data.dart';
import 'package:flutter_test/flutter_test.dart';

/// Playing a song from the history looks it up by its audio id.
void main() {
  // Any request fails, as it does offline or for a video that is gone.
  setUpAll(() {
    localPath = Directory.systemTemp.path;
    HttpOverrides.global = _NoNetwork();
  });

  tearDownAll(() => HttpOverrides.global = null);

  tearDown(() => LocalMusicsData.getStoredData().clear());

  test('a stored song is loaded without asking YouTube', () async {
    const audioId = "dQw4w9WgXcQ";
    LocalMusicsData.getStoredData()[audioId] = <String, dynamic>{
      "type": "youtube",
      "remoteImageUrl": "https://example.com/image.png",
      "title": "Stored",
      "description": "",
      "author": "Author",
      "audioId": audioId,
      "id": audioId,
      "authorId": "channel",
      "duration": 1000,
      "keywords": const <String>[],
      "volume": 0.5,
      "lyrics": "la la",
      "songStoredAt": 1,
      "size": null,
    };

    final caching = CachingEnabled.random();
    final song =
        await MusicData.getByAudioId(audioId: audioId, caching: caching);

    expect(song.title, "Stored");
    expect(song.volume, 0.5);
    expect(song.lyrics, "la la");
    // The player finds the song of a queue entry by this key.
    expect(MusicData.fromKey(caching.key), same(song));
  });
}

class _NoNetwork extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      throw const SocketException("no network in this test");
}
