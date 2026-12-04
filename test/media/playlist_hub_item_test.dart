import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/media/media_playlist.dart';
import 'package:plezy/media/playlist_hub_item.dart';
import 'package:plezy/utils/global_key_utils.dart';

import '../test_helpers/media_items.dart';

MediaPlaylist _playlist({
  String id = 'pl1',
  MediaBackend backend = MediaBackend.plex,
  String playlistType = 'audio',
  bool smart = true,
}) => MediaPlaylist(
  id: id,
  backend: backend,
  title: 'Road Trip',
  summary: 'Songs for the car',
  playlistType: playlistType,
  smart: smart,
  guid: 'guid-1',
  durationMs: 3600000,
  leafCount: 12,
  viewCount: 3,
  addedAt: 100,
  updatedAt: 200,
  lastViewedAt: 300,
  compositeImagePath: '/playlists/pl1/composite/1',
  thumbPath: '/thumb/pl1',
  serverId: 'srv-1',
  serverName: 'Home',
);

void main() {
  group('MediaLibrary.playlists', () {
    test('is a server-scoped Playlists entry with a reserved id', () {
      const library = MediaLibrary.playlists(
        backend: MediaBackend.jellyfin,
        title: 'Playlists',
        serverId: 'srv-1',
        serverName: 'Home',
      );

      expect(library.isPlaylists, isTrue);
      expect(library.kind, MediaKind.playlist);
      expect(library.isShared, isFalse);
      expect(library.globalKey, buildGlobalKey(ServerId('srv-1'), MediaLibrary.playlistsId));
    });

    test('a server library is not the Playlists entry', () {
      const library = MediaLibrary(id: '1', backend: MediaBackend.plex, title: 'Movies', serverId: 'srv-1');
      expect(library.isPlaylists, isFalse);
    });
  });

  group('playlist hub items', () {
    test('round-trip a playlist through a hub item', () {
      final playlist = _playlist();
      final item = playlistHubItem(playlist);

      expect(item.kind, MediaKind.playlist);
      expect(item.libraryId, MediaLibrary.playlistsId);
      expect(item.thumbPath, '/thumb/pl1');

      final back = playlistFromHubItem(item)!;
      expect(back.id, 'pl1');
      expect(back.backend, MediaBackend.plex);
      expect(back.title, 'Road Trip');
      expect(back.summary, 'Songs for the car');
      expect(back.playlistType, 'audio');
      expect(back.smart, isTrue);
      expect(back.guid, 'guid-1');
      expect(back.durationMs, 3600000);
      expect(back.leafCount, 12);
      expect(back.viewCount, 3);
      expect(back.addedAt, 100);
      expect(back.updatedAt, 200);
      expect(back.lastViewedAt, 300);
      expect(back.compositeImagePath, '/playlists/pl1/composite/1');
      expect(back.thumbPath, '/thumb/pl1');
      expect(back.serverId, 'srv-1');
      expect(back.serverName, 'Home');
      expect(back.globalKey, playlist.globalKey);
    });

    test('keeps the Jellyfin backend', () {
      final item = playlistHubItem(_playlist(backend: MediaBackend.jellyfin));
      expect(playlistFromHubItem(item)!.backend, MediaBackend.jellyfin);
    });

    test('other items are not playlists', () {
      final movie = testMediaItem(id: 'm1', backend: MediaBackend.plex, kind: MediaKind.movie, title: 'Movie');
      expect(playlistFromHubItem(movie), isNull);
      expect(hubCardSubject(movie), same(movie));
    });

    test('a playlist-kind item without the playlist record is left alone', () {
      final item = testMediaItem(id: 'p1', backend: MediaBackend.plex, kind: MediaKind.playlist, title: 'Search hit');
      expect(playlistFromHubItem(item), isNull);
      expect(hubCardSubject(item), same(item));
    });

    test('hubCardSubject turns a hub item into its playlist', () {
      expect(hubCardSubject(playlistHubItem(_playlist())), isA<MediaPlaylist>());
    });
  });

  group('playlistsHub', () {
    test('is null for a server without playlists', () {
      expect(playlistsHub(const [], title: 'Playlists', serverId: 'srv-1'), isNull);
    });

    test('holds every playlist under the server Playlists entry', () {
      final hub = playlistsHub(
        [_playlist(id: 'a'), _playlist(id: 'b')],
        title: 'Playlists',
        serverId: 'srv-1',
        serverName: 'Home',
      )!;

      expect(hub.identifier, playlistsHubIdentifier);
      expect(hub.id, '$playlistsHubIdentifier:srv-1');
      expect(hub.title, 'Playlists');
      expect(hub.libraryId, MediaLibrary.playlistsId);
      expect(hub.serverId, 'srv-1');
      expect(hub.serverName, 'Home');
      expect(hub.more, isFalse);
      expect(hub.size, 2);
      expect(hub.items.map((item) => item.id), ['a', 'b']);
      // Not a resume row, so its cards open the playlist instead of playing.
      expect(hub.isContinueWatchingHub, isFalse);
      expect(hub.usesContinueWatchingAction, isFalse);
    });
  });
}
