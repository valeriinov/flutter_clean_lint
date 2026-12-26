import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:analyzer/source/source.dart';
import 'package:analyzer/workspace/workspace.dart';
import 'package:path/path.dart' as p;

import '../config/layers_config.dart';

/// Lints an import or an export that the layer of the file forbids.
///
/// The project declares its layers in `analysis_options.yaml`.
class AvoidBannedLayerImports extends AnalysisRule {
  static const _name = 'avoid_banned_layer_imports';
  static const _description =
      'Avoid an import or an export that the layer of the file forbids.';
  static const code = LintCode(
    _name,
    "The layer '{0}' can't import {1}.",
    correctionMessage: '{2}',
  );

  AvoidBannedLayerImports() : super(name: _name, description: _description);

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final package = context.package;

    if (package == null) {
      return;
    }

    final root = package.root;
    final config = LayersConfig.of(root);
    final file = _relativePosixPath(context.definingUnit.file.path, root.path);
    final layer = config.layerOf(file);
    final canImport = layer?.canImport;

    if (layer == null || canImport == null) {
      return;
    }

    final visitor = _Visitor(this, config, layer, canImport, file, package);
    registry.addImportDirective(this, visitor);
    registry.addExportDirective(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  static const _fileCorrection =
      'Pass the value or a callback in. If the import is right and both files '
      'lie in the right place, give one of them a layer of its own.';
  static const _packageCorrection =
      'Call the package from a layer that may import it.';

  final AvoidBannedLayerImports _rule;
  final LayersConfig _config;
  final Layer _layer;
  final Set<String> _canImport;
  final String _file;
  final WorkspacePackage _package;

  _Visitor(
    this._rule,
    this._config,
    this._layer,
    this._canImport,
    this._file,
    this._package,
  );

  @override
  void visitImportDirective(ImportDirective node) {
    _check(node.uri, node.libraryImport?.importedLibrary?.firstFragment.source);
    _checkBranches(node.configurations);
  }

  @override
  void visitExportDirective(ExportDirective node) {
    _check(node.uri, node.libraryExport?.exportedLibrary?.firstFragment.source);
    _checkBranches(node.configurations);
  }

  void _checkBranches(List<Configuration> branches) {
    for (final Configuration(:uri, :resolvedUri) in branches) {
      if (resolvedUri case DirectiveUriWithSource(:final source)) {
        _check(uri, source);
      }
    }
  }

  void _check(StringLiteral uri, Source? source) {
    if (source == null) {
      return;
    }

    final file = _relativePosixPath(source.fullName, _package.root.path);

    if (_package.contains(source) || _config.layerOf(file) != null) {
      _checkFile(uri, file);

      return;
    }

    _checkPackage(uri);
  }

  void _checkPackage(StringLiteral uri) {
    final value = uri.stringValue ?? '';
    final owners = _config.ownersOf(value);

    if (owners.isNotEmpty && !owners.contains(_layer.name)) {
      _reportPackage(uri, "'$value': it belongs to ${owners.join(', ')}");

      return;
    }

    if (_layer.leavesOut(value)) {
      _reportPackage(uri, "'$value': it is not in allowed_packages");
    }
  }

  void _reportPackage(StringLiteral uri, String banned) =>
      _report(uri, banned, _packageCorrection);

  void _checkFile(StringLiteral uri, String target) {
    final targetLayer = _config.layerOf(target);

    if (targetLayer == null) {
      _reportFile(uri, "'$target', a file outside the layers");

      return;
    }

    if (targetLayer.name == _layer.name) {
      _checkClosedFolders(uri, target);

      return;
    }

    if (!_canImport.contains(targetLayer.name)) {
      _reportFile(uri, "the layer '${targetLayer.name}'");
    }
  }

  void _checkClosedFolders(StringLiteral uri, String target) {
    final closed = _layer
        .closedFoldersOf(target)
        .where((folder) => !p.posix.isWithin(folder, _file));

    if (closed.isEmpty) {
      return;
    }

    final name = p.posix.relative(closed.first, from: _layer.pathOf(target));
    _reportFile(uri, "the folder '$name': only its own files can import it");
  }

  void _reportFile(StringLiteral uri, String banned) =>
      _report(uri, banned, _fileCorrection);

  void _report(StringLiteral uri, String banned, String correction) {
    _rule.reportAtNode(uri, arguments: [_layer.name, banned, correction]);
  }
}

String _relativePosixPath(String path, String root) =>
    p.posix.joinAll(p.split(p.relative(path, from: root)));
