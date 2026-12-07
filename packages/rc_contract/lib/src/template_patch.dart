import 'dart:convert';

import 'parameters.dart';

sealed class PatchResult {
  const PatchResult();
}

class PatchRejected extends PatchResult {
  const PatchRejected(this.errors);

  final List<String> errors;
}

class PatchReady extends PatchResult {
  const PatchReady({required this.template, required this.diff});

  final Map<String, Object?> template;
  final Map<String, Object?> diff;

  bool get unchanged => diff.isEmpty;
}

/// Copies [template] and replaces only the parameters named in [parameters].
/// Frozen and unknown keys are rejected. Every other parameter, condition,
/// and conditional value is left as it was.
PatchResult patchTemplate(
  Map<String, Object?> template,
  Map<String, Object?> parameters,
) {
  if (parameters.isEmpty) {
    return const PatchRejected(['parameters must name at least one key']);
  }
  final errors = <String>[];
  for (final key in parameters.keys) {
    final error = validateParameter(key, parameters[key]);
    if (error != null) errors.add(error);
  }
  final conditionError = _conditionError(template['parameters'], parameters);
  if (conditionError != null) errors.add(conditionError);
  if (errors.isNotEmpty) return PatchRejected(errors);

  final next = jsonDecode(jsonEncode(template)) as Map<String, Object?>;
  final current = next['parameters'];
  if (current is! Map) {
    return const PatchRejected(['template has no parameters object']);
  }
  final diff = <String, Object?>{};
  for (final entry in parameters.entries) {
    final before = current[entry.key];
    final updated = _writeParameter(current, entry.key, entry.value);
    if (updated != null) diff[entry.key] = updated;
    if (jsonEncode(current[entry.key]) != jsonEncode(before) &&
        updated == null) {
      // A write that changed the parameter must also describe the diff.
      diff[entry.key] = {'changed': true};
    }
  }
  return PatchReady(template: next, diff: diff);
}

Map<String, Object?>? _writeParameter(
  Map parameters,
  String key,
  Object? value,
) {
  final existing = parameters[key];
  final record = existing is Map
      ? Map<String, Object?>.from(existing)
      : <String, Object?>{
          'valueType': parameterValueTypes[key],
          'description': parameterDescriptions[key] ?? '',
        };
  if (key == 'card_styles' && _isWrapper(value)) {
    return _writeCardStyles(parameters, record, value);
  }
  final encoded = encodeParameter(key, value);
  final previous = _defaultValue(record);
  if (previous == encoded && existing is Map) return null;
  record['defaultValue'] = {'value': encoded};
  record['valueType'] ??= parameterValueTypes[key];
  final description = parameterDescriptions[key];
  if (existing is! Map && description != null) {
    record['description'] = description;
  }
  parameters[key] = record;
  return {'before': previous, 'after': encoded};
}

bool _isWrapper(Object? value) {
  final decoded = value is String ? jsonDecode(value) : value;
  return decoded is Map &&
      (decoded.containsKey('default') || decoded.containsKey('conditions'));
}

Map<String, Object?>? _writeCardStyles(
  Map parameters,
  Map<String, Object?> record,
  Object? value,
) {
  final decoded = (value is String ? jsonDecode(value) : value) as Map;
  final diff = <String, Object?>{};
  if (decoded.containsKey('default')) {
    final encoded = jsonEncode(decoded['default']);
    final previous = _defaultValue(record);
    if (previous != encoded) {
      record['defaultValue'] = {'value': encoded};
      diff['default'] = {'before': previous, 'after': encoded};
    }
  }
  final conditions = decoded['conditions'];
  if (conditions is Map && conditions.isNotEmpty) {
    final conditional = record['conditionalValues'];
    if (conditional is! Map) return diff.isEmpty ? null : diff;
    for (final entry in conditions.entries) {
      final name = entry.key as String;
      final slot = conditional[name];
      if (slot is! Map) continue;
      final encoded = jsonEncode(entry.value);
      final previous = slot['value'] as String? ?? '';
      if (previous == encoded) continue;
      slot['value'] = encoded;
      diff[name] = {'before': previous, 'after': encoded};
    }
  }
  if (diff.isEmpty) return null;
  record['valueType'] ??= 'JSON';
  parameters['card_styles'] = record;
  return diff;
}

String? _conditionError(Object? parameters, Map<String, Object?> updates) {
  final styles = updates['card_styles'];
  if (styles == null || !_isWrapper(styles)) return null;
  final decoded = (styles is String ? jsonDecode(styles) : styles) as Map;
  final conditions = decoded['conditions'];
  if (conditions is! Map || conditions.isEmpty) return null;
  final record = parameters is Map ? parameters['card_styles'] : null;
  final existing = record is Map ? record['conditionalValues'] : null;
  if (existing is! Map) {
    return 'card_styles has no conditional values to update';
  }
  for (final name in conditions.keys) {
    if (existing[name] is! Map) return 'unknown card_styles condition $name';
  }
  return null;
}

String _defaultValue(Map record) {
  final value = record['defaultValue'];
  if (value is Map && value['value'] is String) return value['value'] as String;
  return '';
}
