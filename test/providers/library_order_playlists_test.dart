import 'package:flutter_test/flutter_test.dart';
import 'package:plezy/media/media_backend.dart';
import 'package:plezy/media/media_kind.dart';
import 'package:plezy/media/media_library.dart';
import 'package:plezy/providers/libraries_provider.dart';

MediaLibrary _lib(String serverId, String id) =>
    MediaLibrary(id: id, backend: MediaBackend.plex, title: id, kind: MediaKind.movie, serverId: serverId);

MediaLibrary _playlists(String serverId) =>
    MediaLibrary.playlists(backend: MediaBackend.plex, title: 'Playlists', serverId: serverId);

List<String> _keys(List<MediaLibrary> libraries) => [for (final library in libraries) library.globalKey];

void main() {
  group('applyLibraryOrder', () {
    test('without a saved order keeps the fetched order', () {
      final libraries = [_playlists('a'), _lib('a', '1'), _lib('a', '2')];
      expect(applyLibraryOrder(libraries, null), same(libraries));
      expect(applyLibraryOrder(libraries, const []), same(libraries));
    });

    test('puts a Playlists entry the saved order does not name at the top of its server', () {
      final libraries = [_playlists('a'), _lib('a', '1'), _lib('a', '2'), _playlists('b'), _lib('b', '3')];
      // Saved before the Playlists entries existed, with the servers swapped.
      final saved = _keys([_lib('b', '3'), _lib('a', '2'), _lib('a', '1')]);

      final ordered = applyLibraryOrder(libraries, saved);

      expect(_keys(ordered), _keys([_playlists('b'), _lib('b', '3'), _playlists('a'), _lib('a', '2'), _lib('a', '1')]));
    });

    test('keeps a Playlists entry where the user moved it', () {
      final libraries = [_playlists('a'), _lib('a', '1'), _lib('a', '2')];
      final saved = _keys([_lib('a', '1'), _lib('a', '2'), _playlists('a')]);

      expect(_keys(applyLibraryOrder(libraries, saved)), saved);
    });

    test('new server libraries still go to the end', () {
      final libraries = [_playlists('a'), _lib('a', '1'), _lib('a', 'new')];
      final saved = _keys([_playlists('a'), _lib('a', '1')]);

      expect(_keys(applyLibraryOrder(libraries, saved)), _keys(libraries));
    });

    test('a Playlists entry for a server with no other library goes last', () {
      final libraries = [_lib('a', '1'), _playlists('b')];
      final saved = _keys([_lib('a', '1')]);

      expect(_keys(applyLibraryOrder(libraries, saved)), _keys(libraries));
    });
  });
}
