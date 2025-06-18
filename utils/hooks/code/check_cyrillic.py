import sys
import re
import subprocess
import os

# Regex pattern for Cyrillic characters
CYRILLIC_PATTERN = re.compile(r'[\u0400-\u04FF]')

# File extensions to ignore
IGNORED_EXTENSIONS = {
    # Images
    '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.svg', '.webp', '.ico',
    # Archives
    '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz'
}

def should_ignore_file(filepath):
    """Check if file should be ignored based on its extension"""
    return os.path.splitext(filepath)[1].lower() in IGNORED_EXTENSIONS

def is_binary_file(filepath):
    """Check if file is binary by looking for null bytes"""
    try:
        with open(filepath, 'rb') as f:
            chunk = f.read(1024)
            return b'\0' in chunk
    except Exception:
        return True

def file_has_cyrillic(filepath):
    details = []
    
    # Skip binary files
    if is_binary_file(filepath):
        return details
        
    # Try different encodings
    encodings = ['utf-8', 'latin1', 'cp1251']
    
    for encoding in encodings:
        try:
            with open(filepath, 'r', encoding=encoding) as f:
                for lineno, line in enumerate(f, 1):
                    # Skip lines that contain Cyrillic only within quotes or code strings
                    if CYRILLIC_PATTERN.search(line):
                        # Check if Cyrillic is within quotes or code strings
                        in_quotes = False
                        in_code_string = False
                        for i, char in enumerate(line):
                            if char in '"\'':
                                in_quotes = not in_quotes
                            elif char == '[' and not in_quotes:
                                in_code_string = True
                            elif char == ']' and not in_quotes:
                                in_code_string = False
                        
                        # Only report if Cyrillic is not within quotes or code strings
                        if not in_quotes and not in_code_string:
                            details.append((lineno, line.rstrip()))
            # If we successfully read the file, break the encoding loop
            break
        except UnicodeDecodeError:
            # If this encoding fails, try the next one
            continue
        except Exception:
            # For other errors, return empty details
            return details
            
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
        if os.path.isfile(file) and not should_ignore_file(file):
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