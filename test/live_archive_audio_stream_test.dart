import 'package:asterfox/music/utils/youtube_music_utils.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

/// A live stream archive is sometimes served with only a muxed stream.
void main() {
  Map<String, dynamic> muxedStream({required int tag, required int bitrate}) {
    return {
      'videoId': {'value': 'abcdefghijk'},
      'tag': tag,
      'url': 'https://example.com/video',
      'container': {'name': 'mp4'},
      'size': {'totalBytes': 100},
      'bitrate': {'bitsPerSecond': bitrate},
      'audioCodec': 'mp4a.40.2',
      'videoCodec': 'avc1.4D401E',
      'qualityLabel': '360p',
      'videoQuality': 'medium360',
      'videoResolution': {'width': 640, 'height': 360},
      'framerate': {'framesPerSecond': 30},
      'codec': 'video/mp4; codecs="avc1.4D401E, mp4a.40.2"',
    };
  }

  Map<String, dynamic> audioOnlyStream(
      {required int tag, required int bitrate}) {
    return {
      'videoId': {'value': 'abcdefghijk'},
      'tag': tag,
      'url': 'https://example.com/audio',
      'container': {'name': 'webm'},
      'size': {'totalBytes': 100},
      'bitrate': {'bitsPerSecond': bitrate},
      'audioCodec': 'opus',
      'qualityLabel': 'medium',
      'fragments': const <dynamic>[],
      'codec': 'audio/webm; codecs="opus"',
    };
  }

  test('the sound of a muxed stream is used when no audio-only stream is left',
      () {
    final manifest = StreamManifest([
      MuxedStreamInfo.fromJson(muxedStream(tag: 18, bitrate: 128000)),
    ]);

    final selected = YouTubeMusicUtils.selectAudioStream(manifest);

    expect(selected, isA<MuxedStreamInfo>());
    expect(selected!.tag, 18);
  });

  test('an audio-only stream is preferred over a muxed one', () {
    final manifest = StreamManifest([
      MuxedStreamInfo.fromJson(muxedStream(tag: 18, bitrate: 1000000)),
      AudioOnlyStreamInfo.fromJson(audioOnlyStream(tag: 251, bitrate: 160000)),
    ]);

    final selected = YouTubeMusicUtils.selectAudioStream(manifest);

    expect(selected, isA<AudioOnlyStreamInfo>());
    expect(selected!.tag, 251);
  });

  test('the highest bitrate audio-only stream is picked', () {
    final manifest = StreamManifest([
      AudioOnlyStreamInfo.fromJson(audioOnlyStream(tag: 249, bitrate: 64000)),
      AudioOnlyStreamInfo.fromJson(audioOnlyStream(tag: 251, bitrate: 160000)),
    ]);

    final selected = YouTubeMusicUtils.selectAudioStream(manifest);

    expect(selected!.tag, 251);
  });

  test('a manifest without sound selects nothing', () {
    expect(YouTubeMusicUtils.selectAudioStream(StreamManifest([])), isNull);
  });
}
