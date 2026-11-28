import 'package:asterfox/data/custom_colors.dart';
import 'package:asterfox/data/database.dart';
import 'package:asterfox/l10n/app_localizations.dart';
import 'package:asterfox/main.dart';
import 'package:asterfox/music/lyrics/closed_caption_lyrics_provider.dart';
import 'package:asterfox/music/music_data/music_data.dart';
import 'package:asterfox/music/music_data/youtube_music_data.dart';
import 'package:asterfox/system/theme/theme.dart';
import 'package:asterfox/widget/music_widgets/lyrics_button.dart';
import 'package:drift/drift.dart' hide isNull;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart' hide MusicData;

// Language is not exported, but it is what a track's language is made of.
// ignore: implementation_imports
import 'package:youtube_explode_dart/src/videos/closed_captions/language.dart';

final track = ClosedCaptionTrackInfo(
  Uri.parse("https://example.com/ja"),
  const Language("ja", "Japanese"),
  format: ClosedCaptionFormat.srv3,
);

class FakeCaptionSource extends CaptionSource {
  final asked = <String>[];

  @override
  Future<List<ClosedCaptionTrackInfo>> tracks(String videoId) async {
    asked.add(videoId);
    return [track];
  }

  @override
  Future<List<ClosedCaption>> captions(ClosedCaptionTrackInfo track) async => [
        ClosedCaption(
            "字幕の歌詞", Duration.zero, const Duration(seconds: 1), const []),
      ];
}

YouTubeMusicData<CachingDisabled> youTubeSong() => YouTubeMusicData(
      id: "video",
      remoteImageUrl: "https://example.com/video.png",
      title: "トリノコシティ",
      description: "",
      author: "40mP",
      keywords: const [],
      duration: const Duration(minutes: 3),
      volume: 1,
      lyrics: "",
      songStoredAt: null,
      size: null,
      caching: CachingDisabled(),
      authorId: "channel",
    );

MusicData<CachingDisabled> urlSong() => MusicData<CachingDisabled>(
      type: MusicType.url,
      remoteAudioUrl: "https://example.com/a.mp3",
      remoteImageUrl: "https://example.com/a.png",
      title: "Song",
      description: "",
      author: "Author",
      keywords: const [],
      audioId: "a",
      duration: const Duration(minutes: 3),
      volume: 1,
      lyrics: "",
      songStoredAt: null,
      size: null,
      caching: CachingDisabled(),
    );

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late AppDatabase db;
  final toasts = <String>[];

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    AppDatabase.setInstanceForTest(db);
    await CustomColors.init();
    l10n.value = lookupAppLocalizations(const Locale("ja"));
    LyricsPanel.close();
    toasts.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel("PonnamKarthik/fluttertoast"), (call) async {
      if (call.method == "showToast") {
        toasts.add((call.arguments as Map)["msg"] as String);
      }
      return true;
    });
  });

  tearDown(() async {
    AppDatabase.clearInstanceForTest();
    await db.close();
  });

  Future<void> openDialog(WidgetTester tester, FindLyricsDialog dialog) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.themes[0],
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => dialog.show(context),
            child: const Text("open"),
          ),
        ),
      ),
    ));
    await tester.tap(find.text("open"));
    await tester.pumpAndSettle();
  }

  testWidgets("a YouTube song's lyrics come from its captions without a title",
      (tester) async {
    final source = FakeCaptionSource();
    final song = youTubeSong();
    final dialog = FindLyricsDialog(song,
        closedCaptions: ClosedCaptionLyricsProvider(
            source: () => source, preferredLanguage: "ja"));
    await openDialog(tester, dialog);

    expect(dialog.songTitle, isEmpty);
    await tester.tap(find.text("YouTube の字幕から取得"));
    await tester.pumpAndSettle();

    expect(source.asked, ["video"]);
    expect(song.lyrics, startsWith("[00:00.00] 字幕の歌詞"));
    expect(toasts, ["YouTube の字幕 からタイミング付きの歌詞を取得しました"]);
    expect(find.byType(AlertDialog), findsNothing);
    expect(LyricsPanel.shown.value, isTrue);
  });

  testWidgets("a song that is not a YouTube video has no captions button",
      (tester) async {
    await openDialog(tester, FindLyricsDialog(urlSong()));
    expect(find.byType(AlertDialog), findsOneWidget);
    expect(find.text("YouTube の字幕から取得"), findsNothing);
  });
}
