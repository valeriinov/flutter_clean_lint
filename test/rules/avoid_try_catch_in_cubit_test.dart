// ignore_for_file: non_constant_identifier_names

import 'package:analyzer_testing/analysis_rule/analysis_rule.dart';
import 'package:flutter_clean_lint/src/rules/avoid_try_catch_in_cubit.dart';
import 'package:test_reflective_loader/test_reflective_loader.dart';

void main() {
  defineReflectiveSuite(() {
    defineReflectiveTests(AvoidTryCatchInCubitTest);
  });
}

@reflectiveTest
class AvoidTryCatchInCubitTest extends AnalysisRuleTest {
  @override
  void setUp() {
    rule = AvoidTryCatchInCubit();

    newPackage('bloc').addFile('lib/bloc.dart', _blocStub);

    super.setUp();
  }

  Future<void> test_lintCases_should_reportExpectedDiagnostics() async {
    await _assertDiagnosticsFromBrackets(_lintCases);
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

const _blocStub = r'''
abstract class BlocBase<State> {
  BlocBase(this.state);

  State state;

  void emit(State state) {}
}

abstract class Cubit<State> extends BlocBase<State> {
  Cubit(super.state);
}

abstract class Bloc<Event, State> extends BlocBase<State> {
  Bloc(super.state);

  void on<E extends Event>(void Function(E event) handler) {}
}
''';

const _lintCases = r'''
import 'package:bloc/bloc.dart';

class CounterCubit extends Cubit<int> {
  CounterCubit() : super(0);

  Future<void> load() async {
    [[try]] {
      emit(1);
    } catch (_) {
      emit(-1);
    }
  }

  void loadInClosure() {
    final run = () {
      [[try]] {
        emit(2);
      } finally {}
    };
    run();
  }
}

class CounterBloc extends Bloc<int, int> {
  CounterBloc() : super(0) {
    on<int>((event) {
      [[try]] {
        emit(event);
      } catch (_) {}
    });
  }
}

class DerivedCubit extends CounterCubit {
  void again() {
    [[try]] {
      emit(3);
    } catch (_) {}
  }
}
''';

const _ignoreCases = r'''
// ignore_for_file: unused_import

import 'package:bloc/bloc.dart';

class Repository {
  Future<int> load() async {
    try {
      return 1;
    } catch (_) {
      return 0;
    }
  }
}

class Cubit<State> {
  void run() {
    try {} catch (_) {}
  }
}

class CounterCubit extends Cubit<int> {
  void load() {
    final value = 1;
    print(value);
  }
}
''';
