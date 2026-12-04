import 'media_hub.dart';
import 'media_item.dart';
import 'media_kind.dart';
import 'media_library.dart';
import 'media_playlist.dart';

/// Home rows ([MediaHub]) hold [MediaItem]s, so the home Playlists row
/// carries each [MediaPlaylist] as a playlist-kind item that keeps the whole
/// playlist in its `raw` map. Cards and navigation turn it back with
/// [playlistFromHubItem] and use the existing playlist card, context menu and
/// detail screen.
const _rawKey = 'plezy.playlist';

/// [MediaHub.identifier] of a server's home Playlists row.
const playlistsHubIdentifier = 'plezy.playlists';

/// [playlist] as an item of the home Playlists row. Its library is the
/// server's Playlists entry, so hiding that entry also drops the row.
MediaItem playlistHubItem(MediaPlaylist playlist) {
  return MediaItem(
    id: playlist.id,
    backend: playlist.backend,
    kind: MediaKind.playlist,
    title: playlist.title,
    summary: playlist.summary,
    thumbPath: playlist.displayImagePath,
    durationMs: playlist.durationMs,
    leafCount: playlist.leafCount,
    libraryId: MediaLibrary.playlistsId,
    serverId: playlist.serverId,
    serverName: playlist.serverName,
    raw: {
      _rawKey: <String, Object?>{
        'playlistType': playlist.playlistType,
        'smart': playlist.smart,
        'guid': playlist.guid,
        'viewCount': playlist.viewCount,
        'addedAt': playlist.addedAt,
        'updatedAt': playlist.updatedAt,
        'lastViewedAt': playlist.lastViewedAt,
        'compositeImagePath': playlist.compositeImagePath,
        'thumbPath': playlist.thumbPath,
      },
    },
  );
}

/// The playlist an item of the home Playlists row stands for, or null for
/// any other item.
MediaPlaylist? playlistFromHubItem(MediaItem item) {
  if (item.kind != MediaKind.playlist) return null;
  final data = item.raw?[_rawKey];
  if (data is! Map) return null;
  return MediaPlaylist(
    id: item.id,
    backend: item.backend,
    title: item.title ?? '',
    summary: item.summary,
    playlistType: data['playlistType'] as String? ?? 'video',
    smart: data['smart'] as bool? ?? false,
    guid: data['guid'] as String?,
    durationMs: item.durationMs,
    leafCount: item.leafCount,
    viewCount: data['viewCount'] as int?,
    addedAt: data['addedAt'] as int?,
    updatedAt: data['updatedAt'] as int?,
    lastViewedAt: data['lastViewedAt'] as int?,
    compositeImagePath: data['compositeImagePath'] as String?,
    thumbPath: data['thumbPath'] as String?,
    serverId: item.serverId,
    serverName: item.serverName,
  );
}

/// What a card or navigation should use for [item]: its [MediaPlaylist] for
/// an item of the home Playlists row, otherwise [item] itself.
Object hubCardSubject(MediaItem item) => playlistFromHubItem(item) ?? item;

/// [serverId]'s home Playlists row, or null when it has no playlists.
MediaHub? playlistsHub(
  List<MediaPlaylist> playlists, {
  required String title,
  required String serverId,
  String? serverName,
}) {
  if (playlists.isEmpty) return null;
  final items = [for (final playlist in playlists) playlistHubItem(playlist)];
  return MediaHub(
    id: '$playlistsHubIdentifier:$serverId',
    identifier: playlistsHubIdentifier,
    title: title,
    type: 'playlist',
    items: items,
    size: items.length,
    libraryId: MediaLibrary.playlistsId,
    serverId: serverId,
    serverName: serverName,
  );
}
