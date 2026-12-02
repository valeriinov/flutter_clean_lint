import 'package:analyzer/analysis_rule/analysis_rule.dart';
import 'package:analyzer/analysis_rule/rule_context.dart';
import 'package:analyzer/analysis_rule/rule_visitor_registry.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:analyzer/dart/ast/visitor.dart';
import 'package:analyzer/dart/element/element.dart';
import 'package:analyzer/error/error.dart';

import 'flutter_type.dart';

/// Lints a `Padding` around a vertical scroll view, except a padding literal
/// without horizontal sides.
class AvoidPaddingAroundScrollView extends AnalysisRule {
  static const _name = 'avoid_padding_around_scroll_view';
  static const _description =
      'Padding around a vertical scroll view clips the shadows of its content '
      'at the sides.';
  static const _correction =
      'Put the padding on the content or in the padding of the scroll view.';
  static const code = LintCode(
    _name,
    _description,
    correctionMessage: _correction,
  );

  AvoidPaddingAroundScrollView()
    : super(name: _name, description: _description);

  @override
  LintCode get diagnosticCode => code;

  @override
  void registerNodeProcessors(
    RuleVisitorRegistry registry,
    RuleContext context,
  ) {
    registry.addInstanceCreationExpression(this, _Visitor(this));
  }
}

class _Visitor extends SimpleAstVisitor<void> {
  static const _scrollViews = {
    'ScrollView',
    'SingleChildScrollView',
    'ReorderableListView',
  };
  static const _insets = {
    'EdgeInsets',
    'EdgeInsetsDirectional',
    'EdgeInsetsGeometry',
  };
  static const _horizontalSides = {
    'left',
    'right',
    'start',
    'end',
    'horizontal',
  };

  final AvoidPaddingAroundScrollView _rule;

  _Visitor(this._rule);

  @override
  void visitInstanceCreationExpression(InstanceCreationExpression node) {
    if (!isFlutterType(node.constructorName.type.element, 'Padding')) {
      return;
    }

    if (_hasNoHorizontalSides(_argument(node.argumentList, 'padding'))) {
      return;
    }

    if (_leadsToScrollView(_argument(node.argumentList, 'child'))) {
      _rule.reportAtNode(node.constructorName);
    }
  }

  bool _hasNoHorizontalSides(Expression? padding) {
    final literal = padding?.unParenthesized;

    return switch (literal) {
      InstanceCreationExpression(:final constructorName, :final argumentList)
          when _isAnyOf(constructorName.type.element, _insets) =>
        _hasNoHorizontalArguments(
          constructorName.name?.name,
          argumentList.arguments,
        ),
      DotShorthandConstructorInvocation(
        :final constructorName,
        :final argumentList,
      ) =>
        _hasNoHorizontalArguments(constructorName.name, argumentList.arguments),
      _ => _constantName(literal) == 'zero',
    };
  }

  bool _isAnyOf(Element? element, Set<String> names) {
    return names.any((name) => isFlutterType(element, name));
  }

  bool _hasNoHorizontalArguments(
    String? constructor,
    List<Argument> arguments,
  ) {
    return switch (constructor) {
      'only' ||
      'symmetric' ||
      'directional' => arguments.whereType<NamedArgument>().every(
        (argument) =>
            !_horizontalSides.contains(argument.name.lexeme) ||
            _isZero(argument.argumentExpression),
      ),
      'all' =>
        arguments.length == 1 && _isZero(arguments[0].argumentExpression),
      'fromLTRB' || 'fromSTEB' =>
        arguments.length == 4 &&
            _isZero(arguments[0].argumentExpression) &&
            _isZero(arguments[2].argumentExpression),
      _ => false,
    };
  }

  bool _isZero(Expression expression) {
    return switch (expression) {
      IntegerLiteral(:final value) => value == 0,
      DoubleLiteral(:final value) => value == 0,
      _ => false,
    };
  }

  bool _leadsToScrollView(Expression? expression) {
    return switch (expression) {
      ParenthesizedExpression(:final expression) => _leadsToScrollView(
        expression,
      ),
      ConditionalExpression(:final thenExpression, :final elseExpression) =>
        _leadsToScrollView(thenExpression) ||
            _leadsToScrollView(elseExpression),
      SwitchExpression(:final cases) => cases.any(
        (switchCase) => _leadsToScrollView(switchCase.expression),
      ),
      MethodInvocation(:final target) when _isWidgetExtension(expression) =>
        _leadsToScrollView(target),
      InstanceCreationExpression() => _createsScrollView(expression),
      _ => false,
    };
  }

  bool _isWidgetExtension(MethodInvocation invocation) {
    return invocation.methodName.element?.enclosingElement
            is ExtensionElement &&
        _isSubtypeOfAny(invocation.staticType?.element, const {'Widget'});
  }

  bool _createsScrollView(InstanceCreationExpression creation) {
    if (_isSubtypeOfAny(creation.constructorName.type.element, _scrollViews)) {
      return _clipsSides(creation.argumentList);
    }

    final builder = _argument(creation.argumentList, 'builder');

    return _leadsToScrollView(_argument(creation.argumentList, 'child')) ||
        (builder is FunctionExpression && _returnsScrollView(builder));
  }

  bool _isSubtypeOfAny(Element? element, Set<String> names) {
    if (element is! InterfaceElement) {
      return false;
    }

    return _isAnyOf(element, names) ||
        element.allSupertypes.any((type) => _isAnyOf(type.element, names));
  }

  bool _clipsSides(ArgumentList arguments) {
    return _constantName(_argument(arguments, 'scrollDirection')) !=
            'horizontal' &&
        _constantName(_argument(arguments, 'clipBehavior')) != 'none';
  }

  bool _returnsScrollView(FunctionExpression function) {
    final returns = _ReturnVisitor();

    function.body.accept(returns);

    return returns.expressions.any(_leadsToScrollView);
  }

  Expression? _argument(ArgumentList arguments, String name) {
    for (final argument in arguments.arguments) {
      if (argument is NamedArgument && argument.name.lexeme == name) {
        return argument.argumentExpression;
      }
    }

    return null;
  }

  String? _constantName(Expression? expression) {
    return switch (expression) {
      PrefixedIdentifier(:final identifier) => identifier.name,
      PropertyAccess(:final propertyName) => propertyName.name,
      DotShorthandPropertyAccess(:final propertyName) => propertyName.name,
      _ => null,
    };
  }
}

class _ReturnVisitor extends RecursiveAstVisitor<void> {
  final expressions = <Expression>[];

  @override
  void visitExpressionFunctionBody(ExpressionFunctionBody node) {
    expressions.add(node.expression);
  }

  @override
  void visitReturnStatement(ReturnStatement node) {
    final expression = node.expression;

    if (expression != null) {
      expressions.add(expression);
    }
  }

  @override
  void visitFunctionExpression(FunctionExpression node) {}
}
