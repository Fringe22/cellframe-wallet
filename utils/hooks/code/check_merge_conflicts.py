import sys
import re
import subprocess
import os

# Patterns for merge conflict artifacts
CONFLICT_PATTERNS = [
    re.compile(r'^<<<<<<< '),
    re.compile(r'^======='),
    re.compile(r'^>>>>>>> ')
]

def file_has_conflict_artifacts(filepath):
    try:
        with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
            for line in f:
                for pattern in CONFLICT_PATTERNS:
                    if pattern.match(line):
                        return True
    except Exception as e:
        # If file can't be read, skip it (could be binary or deleted)
        return False
    return False

def get_changed_files():
    # Get list of staged files (for pre-commit)
    result = subprocess.run(['git', 'diff', '--cached', '--name-only'], stdout=subprocess.PIPE, text=True)
    files = result.stdout.strip().split('\n')
    return [f for f in files if f]

def main(staged_files=None):
    changed_files = get_changed_files()
    conflict_files = []
    for file in changed_files:
        if os.path.isfile(file) and file_has_conflict_artifacts(file):
            conflict_files.append(file)
    if conflict_files:
        print('Error: Merge conflict artifacts found in the following files:')
        for f in conflict_files:
            print(f'  {f}')
        return 1
    else:
        print('No merge conflict artifacts found.')
        return 0

if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:])) 