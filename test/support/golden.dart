// Loader for golden parity fixtures generated from the Python app.
//
// The fixtures in test/fixtures/golden/ are produced by
// comiccatcher/tests/golden/dump_golden.py and record the inputs and outputs
// of the Python logic that v2 ports (see docs/PORT_SPEC.md §5). Do not edit
// them by hand: regenerate them with the script.

import 'dart:convert';
import 'dart:io';

/// Root directory of the golden fixtures, relative to the package root
/// (the working directory under `flutter test`).
const String kGoldenRoot = 'test/fixtures/golden';

/// One recorded call of a Python function.
class GoldenCase {
  final Map<String, dynamic> input;
  final dynamic output;

  const GoldenCase(this.input, this.output);
}

/// All recorded cases for one Python function.
class GoldenFunction {
  final String function;

  /// Python source file, relative to `src/comiccatcher/`.
  final String source;
  final List<GoldenCase> cases;

  const GoldenFunction(this.function, this.source, this.cases);
}

/// Decodes a JSON file under [kGoldenRoot].
dynamic loadGoldenJson(String relativePath) {
  final file = File('$kGoldenRoot/$relativePath');
  return jsonDecode(file.readAsStringSync());
}

/// Loads `functions/<name>.json`.
GoldenFunction loadGoldenFunction(String name) {
  final data = loadGoldenJson('functions/$name.json') as Map<String, dynamic>;
  final cases = (data['cases'] as List)
      .map((c) => GoldenCase(
            Map<String, dynamic>.from(c['input'] as Map),
            c['output'],
          ))
      .toList();
  return GoldenFunction(data['function'] as String, data['source'] as String, cases);
}

/// Names of all recorded functions (file names without `.json`).
List<String> listGoldenFunctions() {
  return Directory('$kGoldenRoot/functions')
      .listSync()
      .whereType<File>()
      .where((f) => f.path.endsWith('.json'))
      .map((f) => f.uri.pathSegments.last.replaceAll('.json', ''))
      .toList()
    ..sort();
}

/// Case names of all reconciler fixtures, e.g. `codex_publishers`,
/// `scrolling/codex_p1`.
List<String> listReconcilerCases() {
  final root = Directory('$kGoldenRoot/reconciler');
  final rootPath = root.uri.path;
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.json') && !f.uri.path.contains('/reconciler/raw/'))
      .map((f) => f.uri.path.substring(rootPath.length).replaceAll('.json', ''))
      .toList()
    ..sort();
}
