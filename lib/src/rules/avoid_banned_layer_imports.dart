import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';
import 'package:path/path.dart' as p;

import '../config/layers_config.dart';

/// Lints an import or an export that the layer of the file forbids.
///
/// The project declares its layers in `analysis_options.yaml`.
class AvoidBannedLayerImports extends AnalysisRule {
  static const _name = 'avoid_banned_layer_imports';
  static const _description = "The layer '{0}' can't import {1}.";
  static const _correction =
      'Move the file to a place both sides may import, or pass the value in.';
  static const code = LintCode(
    _name,
    _description,
    correctionMessage: _correction,
  );

  AvoidBannedLayerImports() : super(name: _name, description: _description);

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    final root = context.package?.root;

    if (root == null) {
      return;
    }

    final config = LayersConfig.of(root);
    final file = _relativePosixPath(context.definingUnit.file.path, root.path);
    final layer = config.layerOf(file);
    final canImport = layer?.canImport;

    if (layer == null || canImport == null) {
      return;
    }

    final visitor = _Visitor(this, config, layer, canImport, file, root.path);
    registry.addImportDirective(this, visitor);
    registry.addExportDirective(this, visitor);
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final AvoidBannedLayerImports _rule;
  final LayersConfig _config;
  final Layer _layer;
  final Set<String> _canImport;
  final String _file;
  final String _root;

  _Visitor(
    this._rule,
    this._config,
    this._layer,
    this._canImport,
    this._file,
    this._root,
  );

  @override
  void visitImportDirective(ImportDirective node) =>
      _check(node.uri, node.libraryImport?.importedLibrary?.firstFragment);

  @override
  void visitExportDirective(ExportDirective node) =>
      _check(node.uri, node.libraryExport?.exportedLibrary?.firstFragment);

  void _check(StringLiteral uri, LibraryFragment? fragment) {
    if (fragment == null) {
      return;
    }

    final path = fragment.source.fullName;

    if (!p.isWithin(_root, path)) {
      _checkPackage(uri);

      return;
    }

    _checkFile(uri, _relativePosixPath(path, _root));
  }

  void _checkPackage(StringLiteral uri) {
    final value = uri.stringValue ?? '';
    final owners = _config.ownersOf(value);

    if (owners.isNotEmpty && !owners.contains(_layer.name)) {
      _report(uri, "'$value': it belongs to ${owners.join(', ')}");

      return;
    }

    if (_layer.leavesOut(value)) {
      _report(uri, "'$value'");
    }
  }

  void _checkFile(StringLiteral uri, String target) {
    final targetLayer = _config.layerOf(target);

    if (targetLayer == null) {
      _report(uri, "'$target', a file outside the layers");

      return;
    }

    if (targetLayer.name == _layer.name) {
      _checkClosedFolders(uri, target);

      return;
    }

    if (!_canImport.contains(targetLayer.name)) {
      _report(uri, "the layer '${targetLayer.name}'");
    }
  }

  void _checkClosedFolders(StringLiteral uri, String target) {
    final closed = _layer
        .closedFoldersOf(target)
        .where((folder) => !p.posix.isWithin(folder, _file));

    if (closed.isEmpty) {
      return;
    }

    final name = p.posix.relative(closed.first, from: _layer.path);
    _report(uri, "the folder '$name'");
  }

  void _report(StringLiteral uri, String banned) {
    _rule.reportAtNode(uri, arguments: [_layer.name, banned]);
  }
}

String _relativePosixPath(String path, String root) =>
    p.posix.joinAll(p.split(p.relative(path, from: root)));
