// A FHIR decimal keeps its exact text through this binding.
// https://hl7.org/fhir/R4B/datatypes.html#decimal (read 2026-11-29),
// verbatim: "Implementations SHALL handle decimal values in ways that
// preserve and respect the precision of the value as represented for
// presentation purposes".
import 'package:fhir_r6/fhir_r6.dart';
import 'package:fhir_r6_db/fhir_r6_db.dart';
import 'package:test/test.dart';

void main() {
  test('jsonText keeps a Timing duration of 1.50', () {
    const text = '{"repeat":{"duration":1.50,"durationUnit":"h"}}';
    expect(r6Model.jsonText(Timing.fromJsonString(text)), text);
  });

  test('a resource keeps 0.010 through the store text', () {
    const text = '{"resourceType":"Observation","status":"final",'
        '"code":{"text":"w"},"valueQuantity":{"value":0.010}}';
    expect(r6Model.toJsonText(r6Model.fromJsonText(text)), text);
  });
}
