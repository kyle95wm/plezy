import '../utils/global_key_utils.dart';
import 'ids.dart';
import 'media_backend.dart';
import 'media_kind.dart';

/// A top-level browseable section on a server (Plex library section, Jellyfin
/// view).
class MediaLibrary {
  /// Backend-opaque identifier (Plex section id like `"5"`, Jellyfin view UUID).
  final String id;
  final MediaBackend backend;
  final String title;

  /// Primary media kind held by this library — drives default UI affordances
  /// (poster shape, sort options). For mixed libraries this is [MediaKind.unknown].
  final MediaKind kind;

  /// Explicit item kinds for this library's flat root browse. Mixed libraries
  /// use this when no single [kind] can describe the server's root view.
  final List<MediaKind> defaultBrowseKinds;

  /// Optional ISO language code of the library's metadata locale.
  final String? language;

  /// Server-side last-update timestamp in seconds.
  final int? updatedAt;
  final int? createdAt;

  /// Whether the user has hidden this library from the home browser.
  final bool hidden;

  /// True for individually-shared items presented as a virtual library
  /// (Plex's "shared with me" surface). Jellyfin returns no such marker.
  final bool isShared;

  final String? serverId;
  final String? serverName;

  const MediaLibrary({
    required this.id,
    required this.backend,
    required this.title,
    this.kind = MediaKind.unknown,
    this.defaultBrowseKinds = const [],
    this.language,
    this.updatedAt,
    this.createdAt,
    this.hidden = false,
    this.isShared = false,
    this.serverId,
    this.serverName,
  });

  String get globalKey => serverId != null ? buildGlobalKey(ServerId(serverId!), id) : id;

  /// Reserved [id] of the app-made Playlists entry that sits beside each
  /// server's real libraries (see [MediaLibrary.playlists]). No Plex section
  /// id or Jellyfin view id can take this shape.
  static const playlistsId = '__plezy_playlists__';

  /// The app-made "Playlists" entry for one server. It lists the server's
  /// playlists without opening a real library first, and is shown, hidden
  /// and reordered like a library. It is not a server section: nothing that
  /// talks to the server about a library (scan, refresh, hubs, shuffle,
  /// filters) applies to it — check [isPlaylists].
  const MediaLibrary.playlists({required this.backend, required this.title, required this.serverId, this.serverName})
    : id = playlistsId,
      kind = MediaKind.playlist,
      defaultBrowseKinds = const [],
      language = null,
      updatedAt = null,
      createdAt = null,
      hidden = false,
      isShared = false;

  /// Whether this is the app-made Playlists entry rather than a server
  /// library.
  bool get isPlaylists => id == playlistsId;
}
