import 'package:youtube_explode_dart/youtube_explode_dart.dart';

import 'youtube_client_stub.dart' if (dart.library.io) 'youtube_client_io.dart'
    as platform;

/// A YouTube client for the current platform.
///
/// On platforms with dart:io, connections prefer IPv6 over IPv4. YouTube
/// answers IPv4 with a bot check for some videos, live stream archives among
/// them, while the same videos play over IPv6.
YoutubeExplode createYouTubeClient() => platform.createYouTubeClient();
