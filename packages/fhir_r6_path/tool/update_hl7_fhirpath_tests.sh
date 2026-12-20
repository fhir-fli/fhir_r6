#!/usr/bin/env bash
# Replaces test/hl7_fhirpath_tests/fhir-test-cases with HL7's R6 FHIRPath
# test suite (FHIR/fhir-test-cases r6/fhirpath) and the input files it
# names, at the given commit or branch (default master), unchanged, and
# records it in SOURCE. fhir_r4 reads JSON only, so each XML input is also
# converted to JSON by HL7's own validator (converted/); that needs Java 17+.
# Then run `dart run tool/hl7_fhirpath_tests_report.dart out.tsv` and update
# known_failures.tsv from what changed.
set -euo pipefail
ref="${1:-master}"
validator="${2:-7.0.10}"
dest="test/hl7_fhirpath_tests/fhir-test-cases"
# Absolute: the conversion below runs from inside $dest.
work="$(cd "$(mktemp -d "${TMPDIR:-.}/fhirpath-tests.XXXXXX")" && pwd)"
trap 'rm -rf "$work"' EXIT
git clone -q --filter=blob:none --no-checkout \
  https://github.com/FHIR/fhir-test-cases "$work/repo"
git -C "$work/repo" sparse-checkout set --no-cone /r6/fhirpath/ /LICENSE.txt
git -C "$work/repo" checkout -q "$ref"
suite="$work/repo/r6/fhirpath/tests-fhir-r6.xml"
inputs="$(grep -o 'inputfile="[^"]*"' "$suite" | sed 's/inputfile="//;s/"$//' | sort -u)"
# shellcheck disable=SC2086
git -C "$work/repo" sparse-checkout add $(printf '/r6/%s ' $inputs)
sha="$(git -C "$work/repo" rev-parse HEAD)"
date="$(git -C "$work/repo" log -1 --format=%ad --date=short)"
curl -sSfL -o "$work/validator_cli.jar" \
  "https://github.com/hapifhir/org.hl7.fhir.core/releases/download/${validator}/validator_cli.jar"
rm -rf "$dest"
mkdir -p "$dest/converted"
cp "$work/repo"/r6/fhirpath/*.xml "$work/repo/LICENSE.txt" "$dest/"
for f in $inputs; do
  cp "$work/repo/r6/$f" "$dest/"
  case "$f" in
    *.xml)
      # A CDA document (ccda.xml) is not FHIR: HL7's runner reads it with
      # the CDA logical model, which fhir_r6 does not have. It is copied, not
      # converted, and the tests that use it fail as known failures.
      if ! grep -q 'xmlns="http://hl7.org/fhir"' "$dest/$f"; then
        echo "not FHIR, not converted: $f"
        continue
      fi
      (cd "$dest" && java -jar "$work/validator_cli.jar" -version 6.0.0-ballot3 \
        -convert -output "converted/${f%.xml}.json" "$f" >"$work/convert.log" 2>&1) \
        || { cat "$work/convert.log"; exit 1; }
      ;;
  esac
done
printf 'https://github.com/FHIR/fhir-test-cases\ncommit %s (%s)\nfiles: r6/fhirpath/*.xml, the r6 input files they name, LICENSE.txt, copied unchanged\nconverted/: each XML input as JSON, by HL7 validator_cli %s (-version 6.0.0-ballot3 -convert)\n' \
  "$sha" "$date" "$validator" > "$dest/SOURCE"
echo "fhir-test-cases r6/fhirpath at $sha ($date)"
