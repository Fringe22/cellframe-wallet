import sys
import re
import subprocess
import os

# Regex pattern for Cyrillic characters
CYRILLIC_PATTERN = re.compile(r'[\u0400-\u04FF]')

def file_has_cyrillic(filepath):
    details = []
    try:
        with open(filepath, 'r', encoding='utf-8', errors='ignore') as f:
            for lineno, line in enumerate(f, 1):
                if CYRILLIC_PATTERN.search(line):
                    details.append((lineno, line.rstrip()))
    except Exception as e:
        # If file can't be read, skip it (could be binary or deleted)
        return []
    return details

def get_changed_files():
    # Get list of staged files (for pre-commit)
    result = subprocess.run(['git', 'diff', '--cached', '--name-only'], stdout=subprocess.PIPE, text=True)
    files = result.stdout.strip().split('\n')
    return [f for f in files if f]

def main(staged_files=None):
    changed_files = get_changed_files()
    cyrillic_files = {}
    for file in changed_files:
        if os.path.isfile(file):
            details = file_has_cyrillic(file)
            if details:
                cyrillic_files[file] = details
    if cyrillic_files:
        print('Error: Cyrillic characters found in the following files:')
        for file, lines in cyrillic_files.items():
            print(f'  {file}:')
            for lineno, text in lines:
                print(f'    Line {lineno}: {text}')
        return 1
    else:
        print('No Cyrillic characters found in staged files.')
        return 0

if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:])) 