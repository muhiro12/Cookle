"""Exercise the research recorder with synthetic native results."""
from pathlib import Path
import copy
import importlib.util
import json
import os
import subprocess
import tempfile
import unittest
from unittest.mock import patch

HELPER = Path(__file__).resolve().parents[1] / 'lib/schema_research.py'
MODULE_SPEC = importlib.util.spec_from_file_location('schema_research', HELPER)
research = importlib.util.module_from_spec(MODULE_SPEC)
MODULE_SPEC.loader.exec_module(research)


class ResearchRecordingTests(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory()
        self.repo = Path(self.temporary.name).resolve()
        self.git('init', '-q')
        self.git('config', 'user.name', 'Synthetic fixture')
        self.git('config', 'user.email', 'fixture@example.invalid')
        self.source_path = 'CookleLibrary/Tests/SchemaResearch/FutureSchemaResearchTests.swift'
        self.cases = {'CookleSchemaResearchTests/FutureSchemaResearchTests/read_shared_records()':
                      'Known Recipe remains readable in a synthetic future store.',
                      'CookleSchemaResearchTests/FutureSchemaResearchTests/observe_future_data_loss()':
                      'Passing observes future-only data loss; it does not prove safety.'}
        spec = {'scheme': 'CookleLibrary', 'target': 'CookleSchemaResearchTests', 'test_plan': 'CookleSchemaResearch',
                'cases': self.cases, 'normal_test_plan': 'CookleLibrary', 'normal_target': 'CookleLibraryTests',
                'normal_plan_path': 'CookleLibrary/Tests/CookleLibrary.xctestplan',
                'plan_path': 'CookleLibrary/Tests/CookleSchemaResearch.xctestplan',
                'inputs': ['CookleLibrary/Sources/Persistence/', self.source_path,
                           'ci_scripts/schema_research.json']}
        self.spec = spec
        self.write('ci_scripts/schema_research.json', json.dumps(spec))
        self.write(self.source_path, '// Synthetic source; not an executed Swift test.\n')
        self.write('CookleLibrary/Sources/Persistence/Model.swift', '// Synthetic stored contract.\n')
        self.write('README.md', 'Synthetic fixture.\n')
        for is_research, path in ((False, spec['normal_plan_path']), (True, spec['plan_path'])):
            name = spec['target'] if is_research else 'CookleLibraryTests'
            plan = {'version': 2, 'defaultOptions': {}, 'configurations': [{'options': {}}],
                    'testTargets': [{'target': {'containerPath': 'container:', 'identifier': name, 'name': name}}]}
            self.write(path, json.dumps(plan))
        self.commit('Synthetic initial scope')
        self.head = self.git('rev-parse', 'HEAD')
        self.capture = self.repo / 'capture'
        self.capture.mkdir()
        source = {'head': self.head, 'tree': self.git('rev-parse', 'HEAD^{tree}'), 'clean': True}
        self.environment = {'xcodebuild': 'Synthetic Xcode', 'swift': 'Synthetic Swift'}
        self.url = 'test://synthetic/' + next(iter(self.cases))
        self.raw = 'Research started\nCoreData: warning: synthetic history truncation\nResearch passed\n'
        warning = {'line': 2, 'text': self.raw.splitlines()[1]}
        self.execution = {'schema_version': 1, 'source': {'before': source, 'after': copy.deepcopy(source),
                            'stable_clean_snapshot': True}, 'environment': self.environment,
                          'verification': {'ran': True, 'exit_code': 0, 'status': 'passed',
                            'argv': ['xcrun', 'xcodebuild', '-scheme', 'CookleLibrary', '-testPlan',
                                     'CookleSchemaResearch', '-resultBundlePath', 'research.xcresult', 'test']},
                          'diagnostics': {'complete_captured_output': True, 'error_count': 0, 'errors': [],
                                          'warning_count': 1, 'warnings': [warning]},
                          'evidence_errors': [], 'tests': {'executed': 2},
                          'artifacts': [{'path': 'output.log', 'sha256': research.digest(self.raw.encode())}]}
        self.build = {'status': 'succeeded', 'errorCount': 0, 'warningCount': 0, 'analyzerWarningCount': 0,
                      'errors': [], 'warnings': [], 'analyzerWarnings': []}
        self.summary = {'result': 'Passed', 'passedTests': 2, 'totalTestCount': 2, 'failedTests': 0,
                        'skippedTests': 0, 'expectedFailures': 0, 'testFailures': [], 'runtimeWarnings': [],
                        'devicesAndConfigurations': [{'device': {'platform': 'iOS Simulator',
                            'architecture': 'arm64', 'osVersion': 'Synthetic OS', 'osBuildNumber': 'Synthetic Build'}}]}
        self.tree = {'testNodes': [{'nodeType': 'Test Case', 'nodeIdentifier': case.split('/', 1)[1],
                                  'nodeIdentifierURL': 'test://synthetic/' + case, 'result': 'Passed'}
                                 for case in self.cases]}
        self.tree['testNodes'].append({'nodeType': 'Unit test bundle', 'name': 'CookleSchemaResearchTests',
                                      'result': 'Passed'})
        self.review = {'source_head': self.head, 'diagnostics': [{'kind': 'warning', 'line': 2,
                        'text_sha256': research.digest(warning['text'].encode()), 'test_id': self.url,
                        'artifact': 'output.log', 'source_path': self.source_path,
                        'source_sha256': research.digest((self.repo / self.source_path).read_bytes()),
                        'reason': 'Synthetic demonstration of explicit research review, not QA warning suppression.',
                        'progress_span': {'start_line': 1, 'pass_line': 3}}]}

    def tearDown(self):
        self.temporary.cleanup()

    def git(self, *args):
        return subprocess.check_output(['git', '-C', str(self.repo), *args], text=True,
                                       env={**os.environ, 'GIT_OPTIONAL_LOCKS': '0'}).strip()

    def write(self, name, text):
        path = self.repo / name
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(text)

    def commit(self, message):
        self.git('add', '.')
        self.git('commit', '-qm', message)

    def record(self, directory='observation'):
        (self.capture / 'result.json').write_text(json.dumps(self.execution))
        (self.capture / 'output.log').write_text(self.raw)
        review = self.repo / 'review.json'
        review.write_text(json.dumps(self.review))
        native_results = {('build-results',): self.build, ('test-results', 'summary'): self.summary,
                          ('test-results', 'tests'): self.tree}
        check_output = subprocess.check_output

        def fixture_command(argv, **kwargs):
            if argv[:3] == ['xcrun', 'xcresulttool', 'get']:
                return json.dumps(native_results[tuple(argv[3:argv.index('--path')])]).encode()
            if argv[:2] == ['xcrun', 'xcodebuild']:
                return self.environment['xcodebuild']
            if argv[:2] == ['xcrun', '--sdk']:
                return 'Synthetic SDK'
            return check_output(argv, **kwargs)

        with patch.object(subprocess, 'check_output', side_effect=fixture_command):
            return research.record(self.repo, self.capture, review, self.repo / directory)

    def test_record_preserves_diagnostics_and_assertion_meaning(self):
        self.record()
        result = json.loads((self.repo / 'observation/result.json').read_text())
        self.assertEqual(result['status'], 'observed')
        self.assertIs(result['safety_proof'], False)
        self.assertEqual(result['assertion_meaning'], self.cases)
        self.assertEqual(result['diagnostics'], self.execution['diagnostics'])
        self.assertEqual(result['source_head'], self.head)
        self.assertEqual((self.repo / 'observation/output.log').read_text(), self.raw)

    def test_earlier_captures_use_their_committed_settings(self):
        path = self.repo / 'ci_scripts/schema_research.json'
        path.unlink()
        spec = dict(self.spec)
        normal = {'test_plan': spec.pop('normal_test_plan'), 'targets': [spec.pop('normal_target')]}
        self.write('ci_scripts/push_verification.json', json.dumps({'checks': {'tests': normal},
                                                                    'schema_research': spec}))
        self.commit('Use historical research settings')
        self.assertEqual(research.research_spec_at(self.repo, self.git('rev-parse', 'HEAD')), self.spec)

    def test_plan_cannot_exclude_extra_tests_or_overlap(self):
        path = self.spec['normal_plan_path']
        plan = json.loads((self.repo / path).read_text())
        plan['testTargets'][0]['skippedTests'] = ['ReleasedSchemaTests']
        self.write(path, json.dumps(plan))
        self.commit('Invalid additional exclusion')
        with self.assertRaisesRegex(research.Incomplete, 'omit, overlap'):
            research.validate_partition(self.repo, self.git('rev-parse', 'HEAD'), self.spec)

    def test_missing_or_changed_assertion_cannot_pass(self):
        for change in ('missing', 'failed', 'skipped', 'subset'):
            with self.subTest(change=change):
                original = copy.deepcopy((self.tree, self.summary, self.execution))
                if change == 'missing':
                    self.tree['testNodes'].pop(0)
                elif change == 'failed':
                    self.tree['testNodes'][0]['result'] = 'Failed'
                elif change == 'skipped':
                    self.summary['skippedTests'] = 1
                else:
                    self.execution['verification']['argv'].append('-only-testing:CookleLibraryTests')
                with self.assertRaises(research.Incomplete):
                    self.record(change)
                self.tree, self.summary, self.execution = original

    def test_missing_diagnostic_review_and_wrong_source_reject(self):
        for change in ('missing', 'wrong_source', 'wrong_line', 'missing_context'):
            with self.subTest(change=change):
                original = copy.deepcopy(self.review)
                if change == 'missing':
                    self.review['diagnostics'] = []
                elif change == 'wrong_source':
                    self.review['diagnostics'][0]['source_sha256'] = '0' * 64
                elif change == 'wrong_line':
                    self.review['diagnostics'][0]['line'] = 1
                else:
                    self.review['diagnostics'][0]['progress_span'] = {}
                with self.assertRaises(research.Incomplete):
                    self.record(change)
                self.review = original

    def test_modified_capture_is_rejected(self):
        self.raw = 'Changed output'
        with self.assertRaisesRegex(research.Incomplete, 'raw output changed'):
            self.record()


if __name__ == '__main__':
    unittest.main()
