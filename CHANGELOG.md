## 1.9.1

- `avoid_banned_layer_imports`: the advice of a finding asks to pass the value or a callback in. When
  the import and the place of both files are right, it asks to give one of them a layer of its own.

## 1.9.0

- `avoid_banned_layer_imports`: `path` of a layer takes a list of folders and files, so one layer
  can hold several folders of another layer.

## 1.8.0

- Added the opt-in `avoid_banned_layer_imports` lint: flags an `import` or `export` that the layer
  of the file does not allow. The project declares its layers under `flutter_clean_lint: layers:`
  in `analysis_options.yaml`. It is reported as info and stays off until enabled under
  `plugins: flutter_clean_lint: diagnostics:`.
- Added the `path` and `yaml` dependencies.

## 1.7.0

- Moved to `analyzer` 14.7.0 and `analysis_server_plugin` 0.3.26: Dart 3.14
  loads the plugin only with `analysis_server_plugin` 0.3.21 or later. The
  minimum Dart SDK is 3.13.0.

## 1.6.0

- Added the opt-in `avoid_padding_around_scroll_view` lint: flags a `Padding` around a
  vertical scroll view, except a padding literal without horizontal sides. It follows `child`,
  `builder`, widget extension methods, conditional and `switch` expressions. It is reported as info and stays off until enabled under
  `plugins: flutter_clean_lint: diagnostics:`.

## 1.5.0

- Added the opt-in `avoid_try_catch_in_cubit` lint: flags every `try` statement inside a class
  that extends `Cubit` or `Bloc` from `package:bloc` or `package:flutter_bloc`, including nested
  closures. It is reported as info and stays off until enabled under
  `plugins: flutter_clean_lint: diagnostics:`.

## 1.4.0

- `avoid_hardcoded_style_values` flags a named number only where it flags a literal: a `const`
  or `final` `double` declared in a widget class or at top level is flagged at its initializer
  when it is used directly in a style argument. A named number that is not used in a style
  argument is not flagged.
- `avoid_hardcoded_style_values` also flags non-zero literals passed as `width` or `height` of
  `SizedBox` and `Container`, as `size` of `Icon`, and to `EdgeInsets.all`, `symmetric`, `only`
  and `fromLTRB`.
- Added the `fix_private_method_order` command: it moves private methods into the order of
  `order_private_methods_by_usage`.

## 1.3.1

- Fixed `fix_blank_lines`: it no longer removes a correct blank line after a statement with a
  trailing comment (`a(); // note`). It leaves that case to be fixed by hand, as RULES.md states.

## 1.3.0

- Added the opt-in `avoid_hardcoded_style_values` lint: flags hard-coded colours and style
  numbers in widget code. It checks `Widget` and `State` class bodies and top-level variables in
  files outside `test/`, and depends on no theme library.
- The lint is registered at info level and stays off until enabled under
  `plugins: flutter_clean_lint: diagnostics:`.
- No changes to existing rules.

## 1.2.0

- Added the opt-in `order_private_methods_by_usage` lint: private methods follow the order of
  their latest usage in the file, call sites above implementations.
- Added the opt-in `avoid_doc_comments_on_private_members` lint: flags `///` and `/** */`
  comments on library-private declarations.
- Both are registered as lints reported at info level and stay off until enabled under
  `plugins: flutter_clean_lint: diagnostics:`.
- No changes to existing rules.

## 1.1.0

- Added the `fix_blank_lines` command:
  `dart run flutter_clean_lint:fix_blank_lines <path>...` fixes
  `insert_line_between_sections` violations in place. It keeps suppressed violations and the
  comment cases that need manual fixes unchanged.
- The `insert_line_between_sections` message now names the statement kinds it compares.
- The `pubspec.yaml` SDK constraint is now `>=3.11.0`, matching what `analyzer` 13.3.0
  already required (Dart 3.11 / Flutter 3.41).
- No rule behavior changes.

## 1.0.3

- Updated the analyzer toolchain: `analyzer` 13.3.0, `analysis_server_plugin` 0.3.18,
  and `analyzer_testing` 0.3.2 (`analyzer_plugin` 0.14.12 resolved transitively).
- No rule behavior changes.

## 1.0.2

- Updated `insert_line_between_sections` to enforce blank-line rules before comments
  while keeping comments attached to the statement they describe.
- Comments now require exactly one blank line before them when the statement kind changes,
  and zero blank lines when the statement is the same kind as the previous one.
- Updated tests and documentation to reflect the new comment attachment behavior.

## 1.0.1

- Improved `insert_line_between_sections` handling for statements with leading comments.
- Updated marker-based rule tests so expectation comments are not analyzed as source code.
- Clarified rule documentation for commented-out code detection and section spacing behavior.

## 1.0.0 - BREAKING

- Migrated from `custom_lint` to `analysis_server_plugin`.
- Rules now integrate directly into `dart analyze`, `flutter analyze`, and IDE
  analysis.
- Minimum SDK: Dart 3.9 / Flutter 3.38.
- New configuration format: top-level `plugins:` in `analysis_options.yaml`.
- Suppression format: `// ignore: flutter_clean_lint/<rule_name>`.
- Removed ARB rules (`localization_keys_consistency`,
  `duplicate_localization_keys`). They are planned to return as a CLI tool in
  a later version.
