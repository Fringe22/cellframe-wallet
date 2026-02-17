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
    '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.ts'
}

# Directories to ignore
IGNORED_DIRECTORIES = {
    'docs',  # Documentation directory - Cyrillic allowed
    'os',    # OS-specific resources directory - ignore from Cyrillic check
}

def should_ignore_file(filepath):
    """Check if file should be ignored based on its extension or directory"""
    # Check extension
    if os.path.splitext(filepath)[1].lower() in IGNORED_EXTENSIONS:
        return True
    
    # Check if file is in ignored directory
    # Git always uses forward slashes, normalize for cross-platform
    path_parts = filepath.replace('\\', '/').split('/')
    for ignored_dir in IGNORED_DIRECTORIES:
        if ignored_dir in path_parts:
            return True
    
    return False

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
                        # Check if Cyrillic is within quotes, code strings, or regular expressions
                        in_quotes = False
                        in_code_string = False
                        in_regex = False
                        quote_char = None
                        
                        for i, char in enumerate(line):
                            # Handle quotes
                            if char in '"\'':
                                if not in_quotes:
                                    in_quotes = True
                                    quote_char = cha
                                elif char == quote_char:
                                    in_quotes = False
                                    quote_char = None
                            
                            # Handle code strings (square brackets)
                            elif char == '[' and not in_quotes:
                                in_code_string = True
                            elif char == ']' and not in_quotes:
                                in_code_string = False
                            
                            # Handle regular expressions
                            # Look for patterns like QRegularExpression, re.compile, etc.
                            elif not in_quotes and not in_code_string:
                                # Check if we're in a regex context
                                line_lower = line.lower()
                                
                                # Common regex patterns
                                regex_patterns = [
                                    'qregularexpression',
                                    're.compile',
                                    're.match',
                                    're.search',
                                    're.findall',
                                    're.sub',
                                    're.split',
                                    'pattern',
                                    'regex',
                                    'regular expression'
                                ]
                                
                                # Check if any regex pattern is present in the line
                                for pattern in regex_patterns:
                                    if pattern in line_lower:
                                        in_regex = True
                                        break
                                
                                # Also check for literal regex patterns like "[А-Яа-я]+"
                                if re.search(r'\[[^\]]*[А-Яа-я][^\]]*\]', line):
                                    in_regex = True
                                
                                # Check for regex delimiters
                                if re.search(r'/[^/]*[А-Яа-я][^/]*/', line):
                                    in_regex = True
                        
                        # Only report if Cyrillic is not within quotes, code strings, or regex
                        if not in_quotes and not in_code_string and not in_regex:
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

