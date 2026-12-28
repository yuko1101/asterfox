import 'dart:async';
import 'dart:io';

import 'package:http/io_client.dart';
import 'package:youtube_explode_dart/youtube_explode_dart.dart';

YoutubeExplode createYouTubeClient() {
  final httpClient = HttpClient()..connectionFactory = _connect;
  return YoutubeExplode(httpClient: YoutubeHttpClient(IOClient(httpClient)));
}

Future<ConnectionTask<Socket>> _connect(
  Uri uri,
  String? proxyHost,
  int? proxyPort,
) async {
  final addresses = await InternetAddress.lookup(uri.host);
  final ipv6 = addresses.where((a) => a.type == InternetAddressType.IPv6);
  final ipv4 = addresses.where((a) => a.type == InternetAddressType.IPv4);
  Object? lastError;

  for (final address in [...ipv6, ...ipv4]) {
    try {
      final task = await Socket.startConnect(address, uri.port);
      final socket = await task.socket.timeout(const Duration(seconds: 8));
      if (uri.scheme != 'https') {
        return ConnectionTask.fromSocket(Future.value(socket), task.cancel);
      }
      final secure = await SecureSocket.secure(
        socket,
        host: uri.host,
        supportedProtocols: const ['http/1.1'],
      ).timeout(const Duration(seconds: 8));
      return ConnectionTask.fromSocket(Future.value(secure), task.cancel);
    } catch (e) {
      lastError = e;
    }
  }
  throw lastError ?? SocketException("Could not connect to ${uri.host}");
}
