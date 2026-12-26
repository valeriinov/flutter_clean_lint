// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:analyzer_testing/package_config_file_builder.dart';
import 'package:flutter_clean_lint/src/rules/avoid_banned_layer_imports.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidBannedLayerImportsTest);
  });
}

@reflectiveTest
class AvoidBannedLayerImportsTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidBannedLayerImports();

    newPackage('dio').addFile('lib/dio.dart', '');
    newPackage('meta_kit').addFile('lib/meta_kit.dart', '');
    newPackage('flutter')
      ..addFile('lib/foundation.dart', '')
      ..addFile('lib/widgets.dart', '');

    super.setUp();
  }

  Future<void> test_canImport_should_reportBannedLayer() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['domain/user.dart', 'data/source.dart', 'ui/button.dart']);

    await _assertFindings(
      'ui/screen.dart',
      [
        "import 'package:test/domain/user.dart';",
        "import 'package:test/data/source.dart';",
        "import 'package:test/ui/button.dart';",
      ],
      {"'package:test/data/source.dart'": "the layer 'data'"},
      layer: 'ui',
      correction: 'give one of them a layer of its own',
    );
  }

  Future<void> test_canImport_should_checkEachBranch() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['ui/stub.dart', 'domain/user.dart', 'data/source.dart']);

    for (final directive in ['import', 'export']) {
      await _assertFindings(
        'ui/screen_$directive.dart',
        [
          "$directive 'stub.dart'",
          "    if (dart.library.io) '../data/source.dart'",
          "    if (dart.library.html) '../domain/user.dart';",
        ],
        {"'../data/source.dart'": "the layer 'data'"},
        layer: 'ui',
      );
    }
  }

  Future<void> test_canImport_should_skipLayerWithoutTheKey() async {
    _writeLayers('''
    ui:
      path: lib/ui
      allowed_packages: []
    data:
      path: lib/data
''');
    _addLibFiles(['data/source.dart']);

    await _assertFindings('ui/screen.dart', [
      "import 'package:test/data/source.dart';",
      "import 'package:dio/dio.dart';",
    ], {});
  }

  Future<void> test_path_should_preferTheLongestPath() async {
    _writeLayers('''
    ui:
      path: lib/ui
      can_import: [domain]
    router:
      path: lib/ui/router.dart
      can_import: [ui]
    domain:
      path: lib/domain
      can_import: []
''');
    _addLibFiles(['domain/user.dart', 'ui/button.dart']);

    await _assertFindings(
      'ui/router.dart',
      [
        "import 'package:test/ui/button.dart';",
        "import 'package:test/domain/user.dart';",
      ],
      {"'package:test/domain/user.dart'": "the layer 'domain'"},
      layer: 'router',
    );
  }

  Future<void> test_path_should_takeAListOfFolders() async {
    _writeLayers('''
    ui:
      path: lib/ui
      can_import: []
    cards:
      path: [lib/ui/trip, lib/ui/parcel]
      can_import: [ui, domain]
    domain:
      path: lib/domain
      can_import: []
''');
    _addLibFiles(['domain/trip.dart', 'ui/button.dart', 'ui/parcel/card.dart']);

    await _assertFindings('ui/trip/card.dart', [
      "import 'package:test/domain/trip.dart';",
      "import 'package:test/ui/button.dart';",
      "import 'package:test/ui/parcel/card.dart';",
    ], {});
    await _assertFindings(
      'ui/bar.dart',
      [
        "import 'package:test/domain/trip.dart';",
        "import 'package:test/ui/parcel/card.dart';",
      ],
      {
        "'package:test/domain/trip.dart'": "the layer 'domain'",
        "'package:test/ui/parcel/card.dart'": "the layer 'cards'",
      },
      layer: 'ui',
    );
  }

  Future<void> test_path_should_reportImportOfFileLayer() async {
    _writeLayers('''
    ui:
      path: lib/ui
      can_import: []
    router:
      path: lib/ui/router.dart
''');
    _addLibFiles(['ui/router.dart', 'ui/router_names.dart']);

    await _assertFindings(
      'ui/screen.dart',
      [
        "import 'package:test/ui/router.dart';",
        "import 'package:test/ui/router_names.dart';",
      ],
      {"'package:test/ui/router.dart'": "the layer 'router'"},
      layer: 'ui',
    );
  }

  Future<void> test_path_should_skipFileOutsideLayers() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['data/source.dart']);

    await _assertFindings('tools/script.dart', [
      "import 'package:test/data/source.dart';",
    ], {});
  }

  Future<void> test_path_should_reportImportOutsideLayers() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['tools/script.dart', 'domain/user.dart']);

    await _assertFindings(
      'ui/screen.dart',
      [
        "import 'package:test/tools/script.dart';",
        "import 'package:test/domain/user.dart';",
      ],
      {
        "'package:test/tools/script.dart'":
            "'lib/tools/script.dart', a file outside the layers",
      },
      layer: 'ui',
    );
  }

  Future<void> test_allowedPackages_should_reportPackageOutsideList() async {
    _writeLayers(_packageLayers);

    await _assertFindings(
      'domain/user.dart',
      [
        "import 'package:meta_kit/meta_kit.dart';",
        "import 'package:dio/dio.dart';",
      ],
      {
        "'package:dio/dio.dart'":
            "'package:dio/dio.dart': it is not in allowed_packages",
      },
      layer: 'domain',
      correction: 'Call the package',
    );
  }

  Future<void> test_path_should_reportNestedPackageThatIsALayer() async {
    _addNestedPackage('kit');
    _writeLayers('''
    ui:
      path: lib/ui
      can_import: []
    kit:
      path: packages/kit/lib
''');

    await _assertFindings(
      'ui/screen.dart',
      ["import 'package:kit/kit.dart';"],
      {"'package:kit/kit.dart'": "the layer 'kit'"},
      layer: 'ui',
      correction: 'give one of them a layer of its own',
    );
  }

  Future<void> test_allowedPackages_should_matchPackageInsideTheRoot() async {
    _addNestedPackage('kit');
    _writeLayers('''
    ui:
      path: lib/ui
      can_import: []
      allowed_packages: [kit]
''');

    await _assertFindings('ui/screen.dart', [
      "import 'package:kit/kit.dart';",
    ], {});
  }

  Future<void> test_allowedPackages_should_matchLibraryEntry() async {
    _writeLayers(_packageLayers);

    await _assertFindings(
      'domain/user.dart',
      [
        "import 'package:flutter/foundation.dart';",
        "import 'package:flutter/widgets.dart';",
      ],
      {
        "'package:flutter/widgets.dart'":
            "'package:flutter/widgets.dart': it is not in allowed_packages",
      },
      layer: 'domain',
    );
  }

  Future<void>
  test_allowedPackages_should_treatPlatformLibraryAsPackage() async {
    _writeLayers(_packageLayers);

    await _assertFindings(
      'domain/user.dart',
      ["import 'dart:async';", "import 'dart:io';"],
      {"'dart:io'": "'dart:io': it is not in allowed_packages"},
      layer: 'domain',
    );
  }

  Future<void> test_ownPackages_should_reportLayerThatIsNotOwner() async {
    _writeLayers(_ownerLayers);

    await _assertFindings(
      'ui/screen.dart',
      [
        "import 'package:dio/dio.dart';",
        "import 'package:meta_kit/meta_kit.dart';",
      ],
      {
        "'package:dio/dio.dart'":
            "'package:dio/dio.dart': it belongs to data, tools",
      },
      layer: 'ui',
    );
  }

  Future<void> test_ownPackages_should_allowOwner() async {
    _writeLayers(_ownerLayers);

    await _assertFindings(
      'data/source.dart',
      [
        "import 'package:dio/dio.dart';",
        "import 'package:meta_kit/meta_kit.dart';",
      ],
      {
        "'package:meta_kit/meta_kit.dart'":
            "'package:meta_kit/meta_kit.dart': it is not in allowed_packages",
      },
      layer: 'data',
    );
  }

  Future<void> test_ownPackages_should_allowOwnerWithoutCanImport() async {
    _writeLayers(_ownerLayers);

    await _assertFindings('tools/script.dart', [
      "import 'package:dio/dio.dart';",
    ], {});
  }

  Future<void> test_closedFolders_should_reportDirectChildFolder() async {
    _writeLayers(_closedLayers);
    _addLibFiles(['ui/profile/header.dart', 'ui/button.dart']);

    await _assertFindings(
      'ui/settings/view.dart',
      [
        "import 'package:test/ui/profile/header.dart';",
        "import 'package:test/ui/button.dart';",
      ],
      {
        "'package:test/ui/profile/header.dart'":
            "the folder 'profile': only its own files can import it",
      },
      layer: 'ui',
    );
  }

  Future<void> test_closedFolders_should_nameTheOuterFolder() async {
    _writeLayers(_closedLayers);
    _addLibFiles(['ui/profile/edit_flow/form.dart']);

    await _assertFindings(
      'ui/settings/view.dart',
      ["import 'package:test/ui/profile/edit_flow/form.dart';"],
      {
        "'package:test/ui/profile/edit_flow/form.dart'":
            "the folder 'profile': only its own files can import it",
      },
      layer: 'ui',
    );
  }

  Future<void> test_closedFolders_should_allowAnotherLayer() async {
    _writeLayers('''
$_closedLayers
    router:
      path: lib/router.dart
      can_import: [ui]
''');
    _addLibFiles(['ui/profile/edit_flow/form.dart']);

    await _assertFindings('router.dart', [
      "import 'package:test/ui/profile/edit_flow/form.dart';",
    ], {});
  }

  Future<void> test_closedFolders_should_reportNestedFolderWithEnding() async {
    _writeLayers(_closedLayers);
    _addLibFiles([
      'ui/profile/edit_flow/form.dart',
      'ui/profile/widgets/avatar.dart',
    ]);

    await _assertFindings(
      'ui/profile/view.dart',
      [
        "import 'package:test/ui/profile/edit_flow/form.dart';",
        "import 'package:test/ui/profile/widgets/avatar.dart';",
      ],
      {
        "'package:test/ui/profile/edit_flow/form.dart'":
            "the folder 'profile/edit_flow': only its own files can import it",
      },
      layer: 'ui',
    );
  }

  Future<void> test_closedFolders_should_allowFilesOfTheSameFolder() async {
    _writeLayers(_closedLayers);
    _addLibFiles([
      'ui/profile/header.dart',
      'ui/profile/edit_flow/form.dart',
      'ui/settings/tile.dart',
    ]);

    await _assertFindings(
      'ui/profile/edit_flow/view.dart',
      [
        "import 'package:test/ui/profile/header.dart';",
        "import 'form.dart';",
        "import 'package:test/ui/settings/tile.dart';",
      ],
      {
        "'package:test/ui/settings/tile.dart'":
            "the folder 'settings': only its own files can import it",
      },
      layer: 'ui',
    );
  }

  Future<void> test_export_should_reportBannedLayer() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['domain/user.dart', 'data/source.dart']);

    await _assertFindings(
      'ui/screen.dart',
      [
        "export 'package:test/data/source.dart';",
        "export 'package:test/domain/user.dart';",
      ],
      {"'package:test/data/source.dart'": "the layer 'data'"},
      layer: 'ui',
    );
  }

  Future<void> test_relativeUri_should_reportBannedLayer() async {
    _writeLayers(_basicLayers);
    _addLibFiles(['domain/user.dart', 'data/source.dart']);

    await _assertFindings(
      'ui/screen.dart',
      ["import '../data/source.dart';", "import '../domain/user.dart';"],
      {"'../data/source.dart'": "the layer 'data'"},
      layer: 'ui',
    );
  }

  Future<void> test_brokenLayers_should_keepTheOtherLayers() async {
    _writeLayers('''
    empty:
    withoutPath:
      can_import: []
    ui:
      path: lib/ui
      can_import: []
    data:
      path: lib/data
''');
    _addLibFiles(['data/source.dart']);

    await _assertFindings(
      'ui/screen.dart',
      ["import 'package:test/data/source.dart';"],
      {"'package:test/data/source.dart'": "the layer 'data'"},
      layer: 'ui',
    );
  }

  Future<void> test_closedFolders_should_countFromEachPath() async {
    _writeLayers('''
    screens:
      path: [lib/screens, lib/ui/sheets, lib/start.dart]
      can_import: []
      closed_folders: [_flow]
''');
    _addLibFiles([
      'start.dart',
      'screens/auth/code_view.dart',
      'ui/sheets/share/share_view.dart',
    ]);

    await _assertFindings(
      'screens/home/home_view.dart',
      [
        "import 'package:test/start.dart';",
        "import 'package:test/screens/auth/code_view.dart';",
        "import 'package:test/ui/sheets/share/share_view.dart';",
      ],
      {
        "'package:test/screens/auth/code_view.dart'":
            "the folder 'auth': only its own files can import it",
        "'package:test/ui/sheets/share/share_view.dart'":
            "the folder 'share': only its own files can import it",
      },
      layer: 'screens',
    );
  }

  Future<void> test_closedFolders_should_openFolderThatIsPath() async {
    _writeLayers('''
    screens:
      path: [lib/screens, lib/screens/auth]
      can_import: []
      closed_folders: [_flow]
''');
    _addLibFiles([
      'screens/auth/auth_view.dart',
      'screens/auth/code/view.dart',
    ]);

    await _assertFindings(
      'screens/home/home_view.dart',
      [
        "import 'package:test/screens/auth/auth_view.dart';",
        "import 'package:test/screens/auth/code/view.dart';",
      ],
      {
        "'package:test/screens/auth/code/view.dart'":
            "the folder 'code': only its own files can import it",
      },
      layer: 'screens',
    );
  }

  Future<void> test_closedFolders_should_openFileThatIsPath() async {
    _writeLayers('''
    screens:
      path: [lib/screens, lib/screens/auth/auth_view.dart]
      can_import: []
      closed_folders: [_flow]
''');
    _addLibFiles([
      'screens/auth/auth_view.dart',
      'screens/auth/code_view.dart',
    ]);

    await _assertFindings(
      'screens/home/home_view.dart',
      [
        "import 'package:test/screens/auth/auth_view.dart';",
        "import 'package:test/screens/auth/code_view.dart';",
      ],
      {
        "'package:test/screens/auth/code_view.dart'":
            "the folder 'auth': only its own files can import it",
      },
      layer: 'screens',
    );
  }

  Future<void> test_noSection_should_notReportDiagnostics() async {
    _addLibFiles(['data/source.dart']);

    await _assertFindings('ui/screen.dart', [
      "import 'package:test/data/source.dart';",
    ], {});
  }

  Future<void> test_emptySection_should_notReportDiagnostics() async {
    _writeLayers('');
    _addLibFiles(['data/source.dart']);

    await _assertFindings('ui/screen.dart', [
      "import 'package:test/data/source.dart';",
    ], {});
  }

  void _writeLayers(String layers) {
    final path = '$testPackageRootPath/analysis_options.yaml';
    final options = getFile(path).readAsStringSync();

    newFile(path, '$options\nflutter_clean_lint:\n  layers:\n$layers');
  }

  void _addLibFiles(List<String> paths) {
    for (final path in paths) {
      newFile('$testPackageLibPath/$path', '');
    }
  }

  void _addNestedPackage(String name) {
    final root = getFolder('$testPackageRootPath/packages/$name');

    newPubspecYamlFile(testPackageRootPath, 'name: test');
    newFile('${root.path}/lib/$name.dart', '');
    writeTestPackageConfig2(
      config: PackageConfigFileBuilder()..add(name: name, rootFolder: root),
    );
  }

  Future<void> _assertFindings(
    String path,
    List<String> directives,
    Map<String, String> findings, {
    String layer = '',
    String? correction,
  }) async {
    final file = '$testPackageLibPath/$path';
    final content =
        '// ignore_for_file: unused_import\n'
        '${directives.join('\n')}\n';

    newFile(file, content);

    await assertDiagnosticsInFile(file, [
      for (final finding in findings.entries)
        lint(
          content.indexOf(finding.key),
          finding.key.length,
          messageContainsAll: [
            "The layer '$layer' can't import ${finding.value}.",
          ],
          correctionContains: correction,
        ),
    ]);
  }
}

const _basicLayers = '''
    domain:
      path: lib/domain
      can_import: []
    data:
      path: lib/data
      can_import: [domain]
    ui:
      path: lib/ui
      can_import: [domain]
''';

const _packageLayers = '''
    domain:
      path: lib/domain
      can_import: []
      allowed_packages: [meta_kit, flutter/foundation.dart]
''';

const _ownerLayers = '''
    ui:
      path: lib/ui
      can_import: []
    data:
      path: lib/data
      can_import: []
      allowed_packages: []
      own_packages: [dio]
    tools:
      path: lib/tools
      own_packages: [dio]
''';

const _closedLayers = '''
    ui:
      path: lib/ui
      can_import: []
      closed_folders: [_flow]
''';
