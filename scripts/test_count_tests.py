import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).with_name("count_tests.py")


def count(report: str, code: str) -> subprocess.CompletedProcess[str]:
    with tempfile.TemporaryDirectory() as folder:
        log = Path(folder, "test.log")
        log.write_text(report)
        Path(folder, "SomeTests.swift").write_text(code)
        return subprocess.run([sys.executable, SCRIPT, log, folder], capture_output=True, text=True)


class CountTest(unittest.TestCase):
    def test_passes_when_every_test_ran(self) -> None:
        report = "✔ Test one() passed after 0.001 seconds.\n✔ Test run with 1 test in 0 suites passed after 0.001 seconds.\n"
        self.assertEqual(count(report, "@Test func one() {}\n").returncode, 0)

    def test_fails_when_a_test_is_missing(self) -> None:
        report = "✔ Test run with 1 test in 0 suites passed after 0.001 seconds.\n"
        self.assertEqual(count(report, "@Test func one() {}\n@Test func two() {}\n").returncode, 1)

    def test_fails_when_a_test_is_switched_off(self) -> None:
        for line in ['➜ Test one() skipped: "later"', "➜ Test one() skipped.", '➜ Test "one of them" skipped.',
                     '➜ Test "the "first" one" skipped.', '➜ Suite "old ones" skipped.']:
            report = f"{line}\n✔ Test run with 1 test in 0 suites passed after 0.001 seconds.\n"
            result = count(report, "@Test(.disabled()) func one() {}\n")
            self.assertEqual(result.returncode, 1, line)
            self.assertIn("1 switched off", result.stdout)

    def test_a_name_may_hold_the_word_skipped(self) -> None:
        report = (
            '✔ Test "a skipped row stays" passed after 0.001 seconds.\n'
            "✔ Test run with 1 test in 0 suites passed after 0.001 seconds.\n"
        )
        self.assertEqual(count(report, '@Test("a skipped row stays") func one() {}\n').returncode, 0)


if __name__ == "__main__":
    unittest.main()
