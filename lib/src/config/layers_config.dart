import 'package:analyzer/file_system/file_system.dart';
import 'package:path/path.dart' as p;
import 'package:yaml/yaml.dart';

/// The layers that a project declares in `flutter_clean_lint: layers:`.
class LayersConfig {
  static final _cache = <String, (String, LayersConfig)>{};

  /// The layers that the file declares.
  final List<Layer> layers;

  LayersConfig._(this.layers);

  factory LayersConfig._parse(String content) {
    final options = loadYaml(content);
    final own = options is YamlMap ? options['flutter_clean_lint'] : null;
    final layers = own is YamlMap ? own['layers'] : null;

    if (layers is! YamlMap) {
      return LayersConfig._(const []);
    }

    return LayersConfig._([
      for (final entry in layers.entries)
        if (entry.value case final YamlMap yaml)
          Layer._fromYaml('${entry.key}', yaml),
    ]);
  }

  /// Reads the `analysis_options.yaml` of the package [root].
  ///
  /// The result has no layers when the file or the section is missing.
  /// A file with a YAML error gives the layers of its last correct content.
  static LayersConfig of(Folder root) {
    final file = root.getFile('analysis_options.yaml');

    if (!file.exists) {
      return LayersConfig._(const []);
    }

    // An in-memory file system repeats stamps, so the cache compares content.
    final content = file.readAsStringSync();
    final cached = _cache[file.path];

    if (cached != null && cached.$1 == content) {
      return cached.$2;
    }

    final config = _tryParse(content) ?? cached?.$2 ?? LayersConfig._(const []);
    _cache[file.path] = (content, config);

    return config;
  }

  static LayersConfig? _tryParse(String content) {
    try {
      return LayersConfig._parse(content);
    } on YamlException {
      return null;
    }
  }

  /// The layer with the longest path that holds [file].
  Layer? layerOf(String file) {
    Layer? owner;
    String ownerPath = '';

    for (final layer in layers) {
      final path = layer.pathOf(file) ?? '';

      if (path.length > ownerPath.length) {
        owner = layer;
        ownerPath = path;
      }
    }

    return owner;
  }

  /// The names of the layers that list the package of [uri] as their own.
  List<String> ownersOf(String uri) => [
    for (final layer in layers)
      if (layer.ownPackages.any((name) => _isPackage(uri, name))) layer.name,
  ];
}

/// One entry of the `layers` section.
class Layer {
  /// The name of the entry in the file.
  final String name;

  /// The folders and the files of the layer, relative to the package root.
  ///
  /// A layer without a path holds no file.
  final Set<String> paths;

  /// The packages that only their owner layers can import.
  final Set<String> ownPackages;

  /// The names of the layers that this layer can import.
  ///
  /// A layer with `null` has no checks.
  final Set<String>? canImport;

  /// The closed list of packages of this layer, `null` for no limit.
  final Set<String>? allowedPackages;

  /// The name suffixes of the closed folders, `null` for none.
  final Set<String>? closedFolders;

  Layer._fromYaml(this.name, YamlMap yaml)
    : paths = {
        for (final path in _tryStrings(yaml, 'path') ?? const <String>{})
          p.posix.normalize(path),
      },
      ownPackages = _tryStrings(yaml, 'own_packages') ?? const {},
      canImport = _tryStrings(yaml, 'can_import'),
      allowedPackages = _tryStrings(yaml, 'allowed_packages'),
      closedFolders = _tryStrings(yaml, 'closed_folders');

  /// The longest path of this layer that holds [file], `null` for none.
  String? pathOf(String file) {
    final holders = paths.where(
      (path) => file == path || file.startsWith('$path/'),
    );

    if (holders.isEmpty) {
      return null;
    }

    return holders.reduce(
      (best, path) => path.length > best.length ? path : best,
    );
  }

  /// Whether the closed list of packages forbids the library of [uri].
  bool leavesOut(String uri) {
    final allowed = allowedPackages;

    if (allowed == null) {
      return false;
    }

    if (uri.startsWith('dart:') && !_platformLibraries.contains(uri)) {
      return false;
    }

    return !{...allowed, ...ownPackages}.any((name) => _isPackage(uri, name));
  }

  /// The closed folders of this layer that hold [file], the outer one first.
  ///
  /// The list has each child folder of the path that holds [file].
  /// It also has each folder with a suffix from [closedFolders].
  List<String> closedFoldersOf(String file) {
    final suffixes = closedFolders;
    final path = pathOf(file);

    if (suffixes == null || path == null || path == file) {
      return const [];
    }

    final folders = file.substring(path.length + 1).split('/')..removeLast();

    return [
      for (final (index, folder) in folders.indexed)
        if (index == 0 || suffixes.any(folder.endsWith))
          '$path/${folders.take(index + 1).join('/')}',
    ];
  }

  static Set<String>? _tryStrings(YamlMap yaml, String key) {
    if (!yaml.containsKey(key)) {
      return null;
    }

    return switch (yaml[key]) {
      null => const {},
      final YamlList list => list.map((item) => '$item').toSet(),
      final value => {'$value'},
    };
  }
}

// The `dart:` libraries that a package list covers.
const _platformLibraries = {
  'dart:ffi',
  'dart:io',
  'dart:js_interop',
  'dart:ui',
};

bool _isPackage(String uri, String name) =>
    uri == name || uri == 'package:$name' || uri.startsWith('package:$name/');
