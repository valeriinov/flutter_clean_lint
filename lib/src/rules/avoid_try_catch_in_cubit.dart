import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

/// Lints `try` statements inside classes that extend `Cubit` or `Bloc`.
class AvoidTryCatchInCubit extends AnalysisRule {
  static const _name = 'avoid_try_catch_in_cubit';
  static const _description =
      'A cubit holds no try/catch: let the adapter or repository return its '
      'own outcome type.';
  static const _correction =
      "Catch the error in the adapter or in the repository's runCatching() "
      'and give the cubit the result.';
  static const code = LintCode(
    _name,
    _description,
    correctionMessage: _correction,
  );

  AvoidTryCatchInCubit() : super(name: _name, description: _description);

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addClassDeclaration(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  final AvoidTryCatchInCubit _rule;

  _Visitor(this._rule);

  @override
  void visitClassDeclaration(ClassDeclaration node) {
    if (!_isBlocClass(node)) {
      return;
    }

    node.accept(_TryStatementVisitor(_rule));
  }

  bool _isBlocClass(ClassDeclaration node) {
    final element = node.declaredFragment?.element;

    if (element == null) {
      return false;
    }

    return element.allSupertypes.any((type) => _isBlocType(type.element));
  }

  bool _isBlocType(InterfaceElement element) {
    if (element.name != 'Cubit' && element.name != 'Bloc') {
      return false;
    }

    final uri = element.library.uri.toString();

    return uri.startsWith('package:bloc/') ||
        uri.startsWith('package:flutter_bloc/');
  }
}

class _TryStatementVisitor extends RecursiveAstVisitor<void> {
  final AvoidTryCatchInCubit _rule;

  _TryStatementVisitor(this._rule);

  @override
  void visitTryStatement(TryStatement node) {
    _rule.reportAtToken(node.tryKeyword);

    super.visitTryStatement(node);
  }
}
