import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/database/app_database.dart';
import 'package:plezy/media/ids.dart';
import 'package:plezy/media/library_query.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_hub.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/media/media_playlist.dart';
import 'package:plezy/media/media_server_client.dart';
import 'package:plezy/media/playlist_hub_item.dart';
import 'package:plezy/services/data_aggregation_service.dart';
import 'package:plezy/services/jellyfin_api_cache.dart';
import 'package:plezy/services/multi_server_manager.dart';
import 'package:plezy/services/plex_api_cache.dart';
import 'package:plezy/services/settings_service.dart';
import 'package:plezy/utils/global_key_utils.dart';
import 'package:plezy/utils/media_server_http_client.dart';

import '../test_helpers/media_items.dart';
import '../test_helpers/prefs.dart';

/// Client with one movie library whose hubs and playlists are canned.
class _PlaylistsClient implements MediaServerClient {
  _PlaylistsClient(String id, {this.playlists = const [], this.playlistsError})
    : serverId = ServerId(id),
      serverName = 'Server $id';

  @override
  final ServerId serverId;

  @override
  final String serverName;

  @override
  final MediaBackend backend = MediaBackend.jellyfin;

  final List<MediaPlaylist> playlists;
  final Object? playlistsError;
  final playlistRequests = <({String playlistType, int? size})>[];

  late final MediaLibrary movies = MediaLibrary(
    id: 'movies',
    backend: backend,
    title: 'Movies',
    kind: MediaKind.movie,
    serverId: serverId.value,
    serverName: serverName,
  );

  @override
  Future<List<MediaLibrary>> fetchLibraries() async => [movies];

  @override
  Future<List<MediaHub>> fetchLibraryHubs(
    String libraryId, {
    String? libraryName,
    int limit = defaultHubPreviewLimit,
    bool includePlaybackHubs = true,
    MediaKind? libraryKind,
    HubFetchDiagnostics? diagnostics,
  }) async => [
    MediaHub(
      id: '$libraryId.recent',
      identifier: 'library.$libraryId.recent',
      title: 'Recently Added',
      type: 'movie',
      items: [
        testMediaItem(id: 'movie-1', backend: backend, kind: MediaKind.movie, libraryId: libraryId, serverId: serverId),
      ],
      libraryId: libraryId,
      serverId: serverId.value,
    ),
  ];

  @override
  Future<LibraryPage<MediaPlaylist>> fetchPlaylistsPage({
    String playlistType = 'video',
    bool? smart,
    int? start,
    int? size,
    AbortController? abort,
  }) async {
    playlistRequests.add((playlistType: playlistType, size: size));
    if (playlistsError != null) throw playlistsError!;
    return LibraryPage<MediaPlaylist>(items: playlists, totalCount: playlists.length, offset: start ?? 0);
  }

  @override
  void close() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MediaPlaylist _playlist(String id, String serverId) => MediaPlaylist(
  id: id,
  backend: MediaBackend.jellyfin,
  title: 'Playlist $id',
  playlistType: 'audio',
  serverId: serverId,
);

void main() {
  late AppDatabase db;
  late MultiServerManager manager;
  late DataAggregationService service;

  setUp(() {
    resetSharedPreferencesForTest();
    SettingsService.resetForTesting();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    PlexApiCache.initialize(db);
    JellyfinApiCache.initialize(db);
    manager = MultiServerManager();
    service = DataAggregationService(manager);
  });

  tearDown(() async {
    manager.dispose();
    await db.close();
  });

  group('Playlists entry in the library list', () {
    test('is left out unless asked for', () async {
      manager.debugRegisterClientForTesting(_PlaylistsClient('a'));

      final result = await service.getMediaLibrariesFromAllServers();

      expect(result.libraries.map((l) => l.id), ['movies']);
    });

    test('tops each answering server', () async {
      manager.debugRegisterClientForTesting(_PlaylistsClient('a'));
      manager.debugRegisterClientForTesting(_PlaylistsClient('b'));

      final result = await service.getMediaLibrariesFromAllServers(playlistsTitle: 'Playlists');

      expect(result.libraries.map((l) => '${l.serverId}/${l.id}'), [
        'a/${MediaLibrary.playlistsId}',
        'a/movies',
        'b/${MediaLibrary.playlistsId}',
        'b/movies',
      ]);
      final entry = result.libraries.first;
      expect(entry.isPlaylists, isTrue);
      expect(entry.title, 'Playlists');
      expect(entry.backend, MediaBackend.jellyfin);
      expect(entry.serverName, 'Server a');
      expect(result.succeededServerIds, {'a', 'b'});
    });
  });

  group('home Playlists row', () {
    test('is left out unless asked for', () async {
      final client = _PlaylistsClient('a', playlists: [_playlist('p1', 'a')]);
      manager.debugRegisterClientForTesting(client);

      final result = await service.getHubsFromAllServers(useGlobalHubs: false, includePlaybackHubs: false);

      expect(result.hubs.map((h) => h.identifier), ['library.movies.recent']);
      expect(client.playlistRequests, isEmpty);
    });

    test('follows the server rows and holds every playlist type', () async {
      final client = _PlaylistsClient('a', playlists: [_playlist('p1', 'a'), _playlist('p2', 'a')]);
      manager.debugRegisterClientForTesting(client);

      final result = await service.getHubsFromAllServers(
        useGlobalHubs: false,
        includePlaybackHubs: false,
        playlistsTitle: 'Playlists',
      );

      expect(result.hubs.map((h) => h.identifier), ['library.movies.recent', playlistsHubIdentifier]);
      final row = result.hubs.last;
      expect(row.title, 'Playlists');
      expect(row.serverId, 'a');
      expect(row.items.map((item) => playlistFromHubItem(item)?.id), ['p1', 'p2']);
      expect(client.playlistRequests.single.playlistType, '');
      expect(client.playlistRequests.single.size, DataAggregationService.playlistsHubLimit);
      // Playlist cards carry no watch state.
      expect(result.observedItems.map((row) => row.item.id), ['movie-1']);
    });

    test('is skipped while the server Playlists entry is hidden', () async {
      final client = _PlaylistsClient('a', playlists: [_playlist('p1', 'a')]);
      manager.debugRegisterClientForTesting(client);

      final result = await service.getHubsFromAllServers(
        useGlobalHubs: false,
        includePlaybackHubs: false,
        playlistsTitle: 'Playlists',
        hiddenLibraryKeys: {buildGlobalKey(ServerId('a'), MediaLibrary.playlistsId)},
      );

      expect(result.hubs.map((h) => h.identifier), ['library.movies.recent']);
      expect(client.playlistRequests, isEmpty);
    });

    test('is skipped for a server without playlists', () async {
      manager.debugRegisterClientForTesting(_PlaylistsClient('a'));

      final result = await service.getHubsFromAllServers(
        useGlobalHubs: false,
        includePlaybackHubs: false,
        playlistsTitle: 'Playlists',
      );

      expect(result.hubs.map((h) => h.identifier), ['library.movies.recent']);
    });

    test('a failed playlists fetch costs the server nothing else', () async {
      manager.debugRegisterClientForTesting(_PlaylistsClient('a', playlistsError: StateError('boom')));

      final result = await service.getHubsFromAllServers(
        useGlobalHubs: false,
        includePlaybackHubs: false,
        playlistsTitle: 'Playlists',
      );

      expect(result.hubs.map((h) => h.identifier), ['library.movies.recent']);
      expect(result.succeededServerIds, {'a'});
      expect(result.failedServerIds, isEmpty);
    });
  });
}
