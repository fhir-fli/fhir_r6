// toDate() of a DateTime is its date. FHIRPath Normative Release v2.0.0
// (hl7.org/fhirpath/N1, read 2026-12-13), toDate(), verbatim: "this
// function will return a single date if: ... the item is a DateTime".
// The binding's tryDate gets the DateTime's own string; FhirDate no longer
// reads a date off the front of a longer string, so tryDate reads the
// dateTime and takes its date (review of the whole-value date change).
import 'package:fhir_r6/fhir_r6.dart';
import 'package:fhir_r6_path/fhir_r6_path.dart';
import 'package:test/test.dart';

Future<void> main() async {
  final engine = await FHIRPathEngine.create(WorkerContext());

  Future<List<String?>> eval(FhirBase? context, String expr) async =>
      (await engine.evaluate(context, engine.parse(expr)))
          .cast<FhirBase>()
          .map((e) => (e as PrimitiveType).primitiveValue)
          .toList();

  test('a DateTime literal', () async {
    expect(await eval(null, '@2025-03-07T10:30:00Z.toDate()'), ['2025-03-07']);
    expect(await eval(null, '@2025-03T.toDate()'), ['2025-03']);
  });

  test('a dateTime element', () async {
    final patient = Patient(
      deceasedX: FhirDateTime.fromString('2025-03-07T10:30:00Z'),
    );
    expect(await eval(patient, 'Patient.deceased.toDate()'), ['2025-03-07']);
  });

  test('a string is read as a date only in the date format', () async {
    expect(await eval(null, "'2025-03-07'.toDate()"), ['2025-03-07']);
    expect(await eval(null, "'2025-13-45'.toDate()"), isEmpty);
  });

  test('a dateTime with an offset straight after the date', () async {
    // This version's dateTime regex lets an offset follow a date or month
    // (profiles-types.json). The engine cut only at `T`, so these gave no
    // date.
    for (final (value, date) in [
      ('2025-03-07+05:30', '2025-03-07'),
      ('2025-03-07-05:00', '2025-03-07'),
      ('2025-03Z', '2025-03'),
      ('2025-03-05:00', '2025-03'),
    ]) {
      final patient = Patient(deceasedX: FhirDateTime.fromString(value));
      expect(
        await eval(patient, 'Patient.deceased.toDate()'),
        [date],
        reason: value,
      );
    }
  });
}
