// ignore_for_file: avoid_print

import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fhir_r6/fhir_r6.dart';
import 'package:fhir_r6_mapping/fhir_r6_mapping.dart';
import 'package:test/test.dart';

Future<void> main() async {
  final dir = Directory('test/parser_examples');
  final parser = await StructureMapParser.create();
  for (final file in dir.listSync()) {
    if (file is File && file.path.endsWith('.json')) {
      testFile(file.path, parser);
    }
  }
}

void testFile(String key, StructureMapParser parser) {
  final structureMapString = File(key).readAsStringSync();
  final realStructureMap =
      StructureMap.fromJsonString(structureMapString).toJson()
        ..remove('text')
        ..remove('meta');

  final fhirMap = File(key.replaceAll('.json', '.map')).readAsStringSync();
  try {
    final structureMap = parser.parse(fhirMap, 'fhirmap');

    final structureMapJson = structureMap.toJson()
      ..remove('text')
      ..remove('meta');
    final javaId = _idNotFromJava[key.split('/').last];
    if (javaId != null) {
      test('$key id is makeId(name)', () {
        expect(structureMapJson['id'], javaId);
      });
      realStructureMap['id'] = javaId;
    }

    final equals = const DeepCollectionEquality()
        .equals(realStructureMap, structureMapJson);
    test(key, () {
      expect(equals, true);
    });
    if (!equals) {
      File(key.replaceAll('.json', '_ours.json'))
          .writeAsStringSync(prettyJson(structureMapJson));
      // throw Exception('StructureMap not equal');
    }
  } catch (e, s) {
    print('$key: $e');
    print(s);
    throw Exception('$key $e');
  }
}

String prettyJson(Map<String, dynamic> map) =>
    const JsonEncoder.withIndent('    ').convert(map);

/// Maps with no id line, whose id fhir_mapping makes with HL7's
/// Utilities.makeId(name) (fhir_mapping 0.13.4). makeId keeps only
/// a-z, A-Z, 0-9, '-' and '.', so it drops the underscore the published id
/// keeps; fhir_mapping's own parser_test pins the same file.
const _idNotFromJava = <String, String>{
  'AllergyIntoleranceEncounter-associatedEncounter-Extension-3to4.json':
      'R3toR5conversionforCareConnectAllergyIntoleranceencounter-'
          'associatedEncounterextension',
};
