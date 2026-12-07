import 'contrast.dart';

const _nodeTypes = {
  'box',
  'column',
  'row',
  'stack',
  'align',
  'padding',
  'rotate',
  'space',
  'text',
  'halftone',
  'byShape',
};

const _styleKeys = {
  'name',
  'collection',
  'tags',
  'hidden_variants',
  'variants',
  'layout',
};

const _tags = {'classic', 'bold', 'soft', 'minimal'};

const _colorKeys = {
  'background',
  'background_end',
  'ink',
  'accent',
  'accent_dim',
  'surface',
  'surface_ink',
  'border',
  'swatch',
};

/// Null when [json] is a card-styles document the app can read.
/// A fitted verse node must keep `minFontSize` and `minLineHeight`.
String? validateCardStyles(Object? json) {
  if (json is! Map) return 'card styles must be an object';
  for (final key in json.keys) {
    if (key != 'order' && key != 'hidden' && key != 'styles') {
      return 'unknown card styles field $key';
    }
  }
  final order = json['order'];
  if (order != null && !_strings(order)) return 'order must be a list of ids';
  final hidden = json['hidden'];
  if (hidden != null && !_strings(hidden)) {
    return 'hidden must be a list of ids';
  }
  final styles = json['styles'];
  if (styles == null) return null;
  if (styles is! Map) return 'styles must be an object';
  for (final entry in styles.entries) {
    if (entry.key is! String || (entry.key as String).isEmpty) {
      return 'style ids must be strings';
    }
    final error = _style(entry.key as String, entry.value);
    if (error != null) return error;
  }
  return null;
}

String? _style(String id, Object? json) {
  if (json is! Map) return 'style $id must be an object';
  for (final key in json.keys) {
    if (!_styleKeys.contains(key)) return 'style $id has unknown field $key';
  }
  if (json['name'] != null && json['name'] is! String) {
    return 'style $id name must be a string';
  }
  if (json['collection'] != null && json['collection'] is! String) {
    return 'style $id collection must be a string';
  }
  final tags = json['tags'];
  if (tags != null) {
    if (tags is! List || tags.any((tag) => !_tags.contains(tag))) {
      return 'style $id has an unknown tag';
    }
  }
  final hidden = json['hidden_variants'];
  if (hidden != null && !_strings(hidden)) {
    return 'style $id hidden_variants must be a list of ids';
  }
  final variants = json['variants'];
  if (variants != null) {
    if (variants is! List) return 'style $id variants must be a list';
    for (final variant in variants) {
      final error = _variant(id, variant);
      if (error != null) return error;
    }
  }
  if (json['layout'] != null) {
    return _node(json['layout'], '$id layout');
  }
  return null;
}

String? _variant(String styleId, Object? json) {
  if (json is! Map) return 'style $styleId has a variant that is not an object';
  final id = json['id'];
  if (id is! String || id.isEmpty) {
    return 'style $styleId has a variant without an id';
  }
  if (json['name'] != null && json['name'] is! String) {
    return 'variant $id name must be a string';
  }
  for (final key in _colorKeys) {
    if (json[key] == null) continue;
    if (parseRgb(json[key]) == null) return 'variant $id has a bad $key colour';
  }
  return null;
}

String? _node(Object? json, String path) {
  if (json is! Map) return '$path must be an object';
  final type = json['type'];
  if (type is! String || !_nodeTypes.contains(type)) {
    return '$path has an unknown node type';
  }
  switch (type) {
    case 'column':
    case 'row':
    case 'stack':
      return _children(json['children'], path);
    case 'align':
    case 'padding':
    case 'rotate':
    case 'box':
      final child = json['child'];
      if (child == null) return type == 'box' ? null : '$path needs a child';
      return _node(child, '$path child');
    case 'byShape':
      if (json['default'] == null) return '$path needs a default';
      for (final key in ['default', 'story', 'portrait', 'feed']) {
        if (json[key] == null) continue;
        final error = _node(json[key], '$path $key');
        if (error != null) return error;
      }
      return null;
    case 'text':
      return _text(json, path);
    default:
      return null;
  }
}

String? _children(Object? json, String path) {
  if (json is! List) return '$path needs children';
  for (var i = 0; i < json.length; i++) {
    final error = _node(json[i], '$path child $i');
    if (error != null) return error;
  }
  return null;
}

String? _text(Map json, String path) {
  final text = json['text'];
  final verse = text == null || text == '{verse}';
  if (json['fit'] == true && verse) {
    final size = json['minFontSize'];
    final height = json['minLineHeight'];
    if (size is! num || size <= 0) {
      return '$path verse needs minFontSize';
    }
    if (height is! num || height <= 0) {
      return '$path verse needs minLineHeight';
    }
  }
  return null;
}

bool _strings(Object? json) =>
    json is List && json.every((item) => item is String && item.isNotEmpty);
