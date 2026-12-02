import 'package:analyzer/dart/element/element.dart';

/// Returns true if [element] is the type [name] of Flutter or `dart:ui`.
bool isFlutterType(Element? element, String name) {
  if (element is! InterfaceElement || element.name != name) {
    return false;
  }

  final uri = element.library.uri.toString();

  return uri.startsWith('dart:ui') || uri.startsWith('package:flutter/');
}
