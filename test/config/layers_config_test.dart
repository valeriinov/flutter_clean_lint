import 'package:analyzer/file_system/file_system.dart';
import 'package:analyzer/file_system/memory_file_system.dart';
import 'package:flutter_clean_lint/src/config/layers_config.dart';
import 'package:path/path.dart' as p;
import 'package:test/test.dart';

void main() {
  group('LayersConfig.of', () {
    test('has no layers without the options file', () {
      final config = LayersConfig.of(_createRoot(null));

      expect(config.layers, isEmpty);
    });

    test('keeps the last valid layers while the YAML is broken', () {
      final root = _createRoot(_optionsOf('ui: {path: lib/ui}'));
      final options = root.getFile(_optionsName);

      expect(LayersConfig.of(root).layerOf('lib/ui/a.dart')?.name, 'ui');

      options.writeAsStringSync(_optionsOf('ui: {path: lib/ui, can_import: ['));

      expect(LayersConfig.of(root).layerOf('lib/ui/a.dart')?.name, 'ui');

      options.writeAsStringSync(_optionsOf('data: {path: lib/data}'));

      expect(LayersConfig.of(root).layerOf('lib/ui/a.dart'), isNull);
    });

    test('has no layers when the first YAML is broken', () {
      final config = LayersConfig.of(_createRoot(_optionsOf('ui: {path: [')));

      expect(config.layers, isEmpty);
    });
  });

  group('LayersConfig.layerOf', () {
    test('reads a path with extra marks', () {
      for (final path in ['lib/ui/', './lib/ui', 'lib//ui']) {
        final config = _parse("ui: {path: '$path'}");

        expect(config.layerOf('lib/ui/a.dart')?.name, 'ui', reason: path);
      }
    });

    test('tells a folder from a longer name', () {
      final config = _parse('ui: {path: lib/ui}');

      expect(config.layerOf('lib/ui_kit/a.dart'), isNull);
    });

    test('compares the paths of every layer', () {
      final config = _parse(
        '{ui: {path: lib/ui}, '
        'cards: {path: [lib/ui/trip, lib/ui/parcel, lib/ui/bar/trip_bar.dart]}}',
      );

      expect(config.layerOf('lib/ui/trip/card.dart')?.name, 'cards');
      expect(config.layerOf('lib/ui/parcel/card.dart')?.name, 'cards');
      expect(config.layerOf('lib/ui/bar/trip_bar.dart')?.name, 'cards');
      expect(config.layerOf('lib/ui/bar/app_bar.dart')?.name, 'ui');
    });

    test('compares only the paths that hold the file', () {
      final config = _parse(
        '{ui: {path: [lib/ui, lib/ui/trip/parts]}, cards: {path: lib/ui/trip}}',
      );

      expect(config.layerOf('lib/ui/trip/card.dart')?.name, 'cards');
      expect(config.layerOf('lib/ui/trip/parts/tile.dart')?.name, 'ui');
    });
  });

  group('LayersConfig.ownersOf', () {
    test('tells a package from a longer name', () {
      final config = _parse('data: {path: lib/data, own_packages: [dio]}');

      expect(config.ownersOf('package:dio/dio.dart'), ['data']);
      expect(config.ownersOf('package:dio_cache/dio_cache.dart'), isEmpty);
    });
  });

  group('Layer', () {
    test('has no list for an absent key', () {
      final layer = _parseLayer('path: lib/ui');

      expect(layer.canImport, isNull);
      expect(layer.allowedPackages, isNull);
      expect(layer.closedFolders, isNull);
      expect(layer.ownPackages, isEmpty);
    });

    test('has an empty list for a key without a value', () {
      final layer = _parseLayer('path: lib/ui, can_import: , closed_folders: ');

      expect(layer.canImport, isEmpty);
      expect(layer.closedFolders, isEmpty);
    });

    test('has a list of one item for a single value', () {
      final layer = _parseLayer('path: lib/ui, can_import: domain');

      expect(layer.canImport, {'domain'});
    });

    test('forbids each platform library outside the closed list', () {
      final layer = _parseLayer('path: lib/ui, allowed_packages: [dart:io]');

      expect(layer.leavesOut('dart:io'), isFalse);
      expect(layer.leavesOut('dart:async'), isFalse);

      for (final uri in ['dart:ffi', 'dart:js_interop', 'dart:ui']) {
        expect(layer.leavesOut(uri), isTrue, reason: uri);
      }
    });

    test('closes a nested folder only by the ending of its name', () {
      final layer = _parseLayer('path: lib/ui, closed_folders: [_flow]');

      expect(layer.closedFoldersOf('lib/ui/a/b_flow/c.dart'), [
        'lib/ui/a',
        'lib/ui/a/b_flow',
      ]);
      expect(layer.closedFoldersOf('lib/ui/a/b_flow_parts/c.dart'), [
        'lib/ui/a',
      ]);
    });
  });
}

const _optionsName = 'analysis_options.yaml';

int _rootCount = 0;

/// Each root has its own path, because the parsed files stay in a static cache.
Folder _createRoot(String? options) {
  final provider = MemoryResourceProvider(context: p.posix);
  final root = provider.getFolder('/project${_rootCount++}')..create();

  if (options != null) {
    root.getFile(_optionsName).writeAsStringSync(options);
  }

  return root;
}

String _optionsOf(String layer) =>
    'flutter_clean_lint:\n  layers:\n    $layer\n';

LayersConfig _parse(String layer) =>
    LayersConfig.of(_createRoot(_optionsOf(layer)));

Layer _parseLayer(String keys) => _parse('ui: {$keys}').layers.single;
