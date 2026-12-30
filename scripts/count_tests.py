"""Fails when fewer tests ran than there are in the code: python3 scripts/count_tests.py LOG FOLDER

A test process can end early with exit code 0, and then its last tests are missing without a word.
A test that is switched off counts as run in the last line of a report, so those are looked for as well.
"""

import re
import sys
from pathlib import Path

log, folder = map(Path, sys.argv[1:])
report = log.read_text(errors="replace")
ran = sum(map(int, re.findall(r"Test run with (\d+) tests? in .* passed after", report)))
skipped = re.findall(r'^\W+ Test (?:"[^"]*"|[^"\s]\S*) skipped\b.*', report, re.M)
written = sum(len(re.findall(r"^[^/\n]*@Test\b", file.read_text(), re.M)) for file in folder.rglob("*.swift"))
print(*skipped, f"{ran} of {written} tests reported, {len(skipped)} switched off", sep="\n")
sys.exit(ran != written or bool(skipped))
