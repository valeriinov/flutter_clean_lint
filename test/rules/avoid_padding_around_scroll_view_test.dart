// ignore_for_file: implementation_imports, non_constant_identifier_names

import 'package:analyzer/src/diagnostic/diagnostic.dart' as diag;
import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:flutter_clean_lint/src/rules/avoid_padding_around_scroll_view.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidPaddingAroundScrollViewTest);
  });
}

@reflectiveTest
class AvoidPaddingAroundScrollViewTest extends AnalysisRuleTest {
  @override
  bool get addFlutterPackageDep => true;

  @override
  void setUp() {
    rule = AvoidPaddingAroundScrollView();

    super.setUp();

    newFile('$packagesRootPath/flutter/lib/src/test_stubs.dart', _stubs);
    newFile(
      '$packagesRootPath/flutter/lib/src/painting/edge_insets.dart',
      _edgeInsetsStub,
    );
  }

  Future<void> test_scrollViews_should_reportExpectedDiagnostics() async {
    await _assertDiagnosticsFromBrackets(_scrollViewCases);
  }

  Future<void> test_chains_should_reportExpectedDiagnostics() async {
    await _assertDiagnosticsFromBrackets(_chainCases);
  }

  Future<void> test_incompleteInsets_should_reportNextPadding() async {
    await assertDiagnostics(_incompleteInsets, [
      error(
        diag.notEnoughPositionalArgumentsNamePlural,
        _incompleteInsets.indexOf('8)') + 1,
        1,
      ),
      lint(_incompleteInsets.indexOf('Padding('), 'Padding'.length),
      lint(_incompleteInsets.lastIndexOf('Padding('), 'Padding'.length),
    ]);
  }

  Future<void> test_ignoreCases_should_notReportDiagnostics() async {
    await assertNoDiagnostics(_ignoreCases);
  }

  Future<void> _assertDiagnosticsFromBrackets(String source) async {
    final matches = _flaggedPattern.allMatches(source).toList();
    final expected = [
      for (final (index, match) in matches.indexed)
        lint(
          match.start - index * _bracketsLength,
          match.end - match.start - _bracketsLength,
        ),
    ];
    final cleanSource = source.replaceAllMapped(
      _flaggedPattern,
      (match) => match.group(1) ?? '',
    );

    await assertDiagnostics(cleanSource, expected);
  }
}

final _flaggedPattern = RegExp(r'\[\[(.*?)\]\]');
const _bracketsLength = 4;

const _stubs = r'''
import 'package:flutter/widgets.dart';

abstract class BoxScrollView extends ScrollView {
  const BoxScrollView({
    super.key,
    super.scrollDirection,
    super.clipBehavior,
    EdgeInsetsGeometry? padding,
  });
}

class ListView extends BoxScrollView {
  const ListView({
    super.key,
    super.scrollDirection,
    super.clipBehavior,
    super.padding,
    List<Widget> children = const [],
  });

  const ListView.builder({
    super.key,
    super.scrollDirection,
    required Widget? Function(BuildContext, int) itemBuilder,
  });
}

class GridView extends BoxScrollView {
  const GridView.count({super.key, List<Widget> children = const []});
}

class SingleChildScrollView extends StatelessWidget {
  const SingleChildScrollView({
    super.key,
    Axis scrollDirection = Axis.vertical,
    Clip clipBehavior = Clip.hardEdge,
    EdgeInsetsGeometry? padding,
    Widget? child,
  });
}

class ReorderableListView extends StatefulWidget {
  const ReorderableListView({super.key, List<Widget> children = const []});
}

class LayoutBuilder extends StatelessWidget {
  const LayoutBuilder({
    super.key,
    required Widget Function(BuildContext, Object) builder,
  });
}
''';

const _edgeInsetsStub = r'''
abstract class EdgeInsetsGeometry {
  static const EdgeInsetsGeometry zero = EdgeInsets.zero;

  const EdgeInsetsGeometry();

  const factory EdgeInsetsGeometry.only({
    double left,
    double top,
    double right,
    double bottom,
  }) = EdgeInsets.only;

  const factory EdgeInsetsGeometry.directional({
    double start,
    double top,
    double end,
    double bottom,
  }) = EdgeInsetsDirectional.only;
}

class EdgeInsets extends EdgeInsetsGeometry {
  static const EdgeInsets zero = EdgeInsets.only();

  const EdgeInsets.all(double value);

  const EdgeInsets.fromLTRB(
    double left,
    double top,
    double right,
    double bottom,
  );

  const EdgeInsets.only({
    double left = 0,
    double top = 0,
    double right = 0,
    double bottom = 0,
  });

  const EdgeInsets.symmetric({double vertical = 0, double horizontal = 0});
}

class EdgeInsetsDirectional extends EdgeInsetsGeometry {
  const EdgeInsetsDirectional.fromSTEB(
    double start,
    double top,
    double end,
    double bottom,
  );

  const EdgeInsetsDirectional.only({
    double start = 0,
    double top = 0,
    double end = 0,
    double bottom = 0,
  });
}
''';

const _scrollViewCases = r'''
import 'package:flutter/widgets.dart';
import 'package:flutter/src/test_stubs.dart';

class FeedListView extends ListView {
  const FeedListView({super.key});
}

const insets = EdgeInsets.symmetric(horizontal: 16);

final list = [[Padding]](padding: insets, child: ListView());
final listBuilder = [[Padding]](
  padding: insets,
  child: ListView.builder(itemBuilder: (_, _) => null),
);
final custom = [[Padding]](padding: insets, child: CustomScrollView());
final grid = [[Padding]](padding: insets, child: GridView.count());
final single = [[Padding]](padding: insets, child: SingleChildScrollView());
final reorderable = [[Padding]](padding: insets, child: ReorderableListView());
final derived = [[Padding]](padding: insets, child: FeedListView());
final vertical = [[Padding]](
  padding: insets,
  child: ListView(scrollDirection: Axis.vertical, clipBehavior: Clip.hardEdge),
);
final all = [[Padding]](padding: EdgeInsets.all(16), child: ListView());
final oneSide = [[Padding]](
  padding: EdgeInsets.only(left: 16),
  child: ListView(),
);
final directional = [[Padding]](
  padding: EdgeInsetsDirectional.only(end: 16),
  child: ListView(),
);
final symmetric = [[Padding]](
  padding: EdgeInsets.symmetric(horizontal: 16),
  child: ListView(),
);
final rightSide = [[Padding]](
  padding: EdgeInsets.only(right: 16),
  child: ListView(),
);
final startSide = [[Padding]](
  padding: EdgeInsetsDirectional.only(start: 16),
  child: ListView(),
);
final fromLTRBLeft = [[Padding]](
  padding: EdgeInsets.fromLTRB(16, 0, 0, 0),
  child: ListView(),
);
final fromLTRB = [[Padding]](
  padding: EdgeInsets.fromLTRB(0, 0, 16, 0),
  child: ListView(),
);
''';

const _chainCases = r'''
import 'package:flutter/widgets.dart';
import 'package:flutter/src/test_stubs.dart';

enum Mode { list, text }

extension on Widget {
  Widget marked(String id) => this;

  Center centered() => Center(child: this);
}

class RefreshWrapper extends StatelessWidget {
  final Widget child;

  const RefreshWrapper({super.key, required this.child});
}

const insets = EdgeInsets.symmetric(horizontal: 16);

Widget throughChild() {
  return [[Padding]](
    padding: insets,
    child: RefreshWrapper(child: CustomScrollView()),
  );
}

Widget throughArrowBuilder() {
  return [[Padding]](
    padding: insets,
    child: Builder(builder: (_) => ListView()),
  );
}

Widget throughBlockBuilder(bool isEmpty) {
  return [[Padding]](
    padding: insets,
    child: LayoutBuilder(
      builder: (context, constraints) {
        if (isEmpty) {
          return Text('');
        }

        return SingleChildScrollView();
      },
    ),
  );
}

Widget throughExtension() {
  return [[Padding]](
    padding: insets,
    child: RefreshWrapper(child: ListView().marked('list')).marked('body'),
  );
}

Widget throughExtensionWithWidgetSubtype() {
  return [[Padding]](padding: insets, child: ListView().centered());
}

Widget throughCondition(bool isEmpty) {
  return Column(
    children: [
      [[Padding]](padding: insets, child: isEmpty ? Text('') : ListView()),
      [[Padding]](padding: insets, child: isEmpty ? ListView() : Text('')),
    ],
  );
}

Widget throughSwitch(Mode mode) {
  return [[Padding]](
    padding: insets,
    child: switch (mode) {
      Mode.text => Text(''),
      Mode.list => (ListView()),
    },
  );
}
''';

const _incompleteInsets = r'''
import 'package:flutter/widgets.dart';
import 'package:flutter/src/test_stubs.dart';

const insets = EdgeInsets.symmetric(horizontal: 16);

final incomplete = Padding(
  padding: EdgeInsets.fromLTRB(0, 8),
  child: ListView(),
);
final next = Padding(padding: insets, child: ListView());
''';

const _ignoreCases = r'''
import 'package:flutter/widgets.dart' hide Padding;
import 'package:flutter/widgets.dart' as w;
import 'package:flutter/src/test_stubs.dart';

class Padding extends StatelessWidget {
  const Padding({super.key, EdgeInsetsGeometry? padding, Widget? child});
}

const insets = EdgeInsets.symmetric(horizontal: 16);

class SwappedListView extends ListView {
  const SwappedListView({super.key});

  Widget other() => Text('');
}

final ownMethod = w.Padding(padding: insets, child: SwappedListView().other());
final shorthandOnly = w.Padding(
  padding: const .directional(top: 8),
  child: ListView(),
);
final shorthandZero = w.Padding(padding: .zero, child: ListView());
final geometryOnly = w.Padding(
  padding: EdgeInsetsGeometry.only(top: 8),
  child: ListView(),
);
final geometryZero = w.Padding(
  padding: EdgeInsetsGeometry.zero,
  child: ListView(),
);
final prefixedZero = w.Padding(padding: w.EdgeInsets.zero, child: ListView());
final allZero = w.Padding(padding: EdgeInsets.all(0), child: ListView());
final parenthesized = w.Padding(
  padding: (EdgeInsets.only(top: 8)),
  child: ListView(),
);
final fromSTEB = w.Padding(
  padding: EdgeInsetsDirectional.fromSTEB(0, 8, 0, 8),
  child: ListView(),
);
final zeroSide = w.Padding(
  padding: EdgeInsets.only(left: 0, top: 8),
  child: ListView(),
);
final zeroDouble = w.Padding(
  padding: EdgeInsets.symmetric(horizontal: 0.0),
  child: ListView(),
);
final prefixedAxis = w.Padding(
  padding: insets,
  child: ListView(scrollDirection: w.Axis.horizontal),
);
final otherPadding = Padding(padding: insets, child: ListView());
final noScroll = w.Padding(padding: insets, child: Text(''));
final horizontal = w.Padding(
  padding: insets,
  child: ListView(scrollDirection: Axis.horizontal),
);
final horizontalSingle = w.Padding(
  padding: insets,
  child: SingleChildScrollView(scrollDirection: .horizontal),
);
final unclipped = w.Padding(
  padding: insets,
  child: ListView(clipBehavior: Clip.none),
);
final top = w.Padding(padding: EdgeInsets.only(top: 8), child: ListView());
final verticalSides = w.Padding(
  padding: const EdgeInsets.symmetric(vertical: 8),
  child: ListView(),
);
final zeroSides = w.Padding(
  padding: EdgeInsets.fromLTRB(0, 8, 0, 8),
  child: ListView(),
);
final directional = w.Padding(
  padding: EdgeInsetsDirectional.only(bottom: 8),
  child: ListView(),
);
final zero = w.Padding(padding: EdgeInsets.zero, child: ListView());
final ownPadding = ListView(padding: insets);
final paddedContent = ListView(
  children: [w.Padding(padding: insets, child: Text(''))],
);
final nestedClosure = w.Padding(
  padding: insets,
  child: Builder(
    builder: (_) {
      Widget list() {
        return ListView();
      }

      list();

      return Text('');
    },
  ),
);
''';
