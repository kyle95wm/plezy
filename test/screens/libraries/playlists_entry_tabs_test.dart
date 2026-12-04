import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/screens/libraries/libraries_screen.dart';
import 'package:plezy/screens/libraries/tabs/library_playlists_tab.dart';

const _playlistsEntry = MediaLibrary.playlists(backend: MediaBackend.plex, title: 'Playlists', serverId: 'srv-1');

MediaLibrary _library(MediaKind kind) =>
    MediaLibrary(id: '1', backend: MediaBackend.plex, title: 'Library', kind: kind, serverId: 'srv-1');

void main() {
  test('a server Playlists entry shows only the Playlists tab', () {
    expect(visibleLibraryTabs(_playlistsEntry), [LibraryTabType.playlists]);
  });

  test('server libraries keep their tabs', () {
    expect(visibleLibraryTabs(_library(MediaKind.movie)), contains(LibraryTabType.browse));
    expect(visibleLibraryTabs(_library(MediaKind.movie)), contains(LibraryTabType.playlists));
  });

  test('a server Playlists entry lists every playlist type', () {
    expect(playlistTypeForLibrary(_playlistsEntry), '');
  });

  test('libraries keep their own playlist type', () {
    expect(playlistTypeForLibrary(_library(MediaKind.artist)), 'audio');
    expect(playlistTypeForLibrary(_library(MediaKind.movie)), 'video');
    expect(playlistTypeForLibrary(_library(MediaKind.show)), 'video');
  });

  test('the screen opens a real library before a Playlists entry', () {
    final movies = _library(MediaKind.movie);
    expect(defaultLibraryOf([_playlistsEntry, movies]), same(movies));
    expect(defaultLibraryOf([_playlistsEntry]), same(_playlistsEntry));
  });
}
