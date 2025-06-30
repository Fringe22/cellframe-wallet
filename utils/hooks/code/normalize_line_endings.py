#!/usr/bin/env python3
"""
Git hook to normalize line endings to Unix format (LF).
This hook automatically converts CRLF to LF and stages the changes.
"""

import sys
import subprocess
import os
import re

# File extensions to process
TEXT_FILE_EXTENSIONS = {
    '.py', '.cpp', '.h', '.pro', '.pri', '.c', '.hpp', '.txt', '.mk', 
    '.cmake', '.qml', '.js', '.ts', '.md', '.json', '.xml', '.yaml', '.yml',
    '.sh', '.bash', '.zsh', '.fish', '.conf', '.ini', '.cfg', '.log'
}

# File extensions to ignore (binary files)
IGNORED_EXTENSIONS = {
    '.jpg', '.jpeg', '.png', '.gif', '.bmp', '.svg', '.webp', '.ico',
    '.zip', '.rar', '.7z', '.tar', '.gz', '.bz2', '.xz', '.pdf',
    '.exe', '.dll', '.so', '.dylib', '.a', '.o', '.obj'
}

def should_process_file(filepath):
    """Check if file should be processed based on its extension"""
    ext = os.path.splitext(filepath)[1].lower()
    return ext in TEXT_FILE_EXTENSIONS and ext not in IGNORED_EXTENSIONS

def is_binary_file(filepath):
    """Check if file is binary by looking for null bytes"""
    try:
        with open(filepath, 'rb') as f:
            chunk = f.read(1024)
            return b'\0' in chunk
    except Exception:
        return True

def normalize_file_line_endings(filepath):
    """Normalize line endings in a file to Unix format (LF)"""
    try:
        # Read file content
        with open(filepath, 'rb') as f:
            content = f.read()
        
        # Convert CRLF to LF
        normalized_content = content.replace(b'\r\n', b'\n')
        
        # Only write if content changed
        if normalized_content != content:
            with open(filepath, 'wb') as f:
                f.write(normalized_content)
            return True
        return False
    except Exception as e:
        print(f"Warning: Could not process {filepath}: {e}")
        return False

def get_staged_files():
    """Get list of staged files"""
    try:
        result = subprocess.run(['git', 'diff', '--cached', '--name-only'], 
                              stdout=subprocess.PIPE, text=True, check=True)
        files = result.stdout.strip().split('\n')
        return [f for f in files if f]
    except subprocess.CalledProcessError:
        return []

def stage_file(filepath):
    """Stage a file for commit"""
    try:
        subprocess.run(['git', 'add', filepath], check=True)
        return True
    except subprocess.CalledProcessError:
        return False

def main(staged_files=None):
    print("Normalizing line endings to Unix format...")
    
    # Get staged files (use provided list or get from git)
    if staged_files is None:
        staged_files = get_staged_files()
    
    if not staged_files:
        print("No staged files found.")
        return 0
    
    # Process files that need line ending normalization
    processed_files = []
    for filepath in staged_files:
        if (os.path.isfile(filepath) and 
            should_process_file(filepath) and 
            not is_binary_file(filepath)):
            
            if normalize_file_line_endings(filepath):
                processed_files.append(filepath)
                # Re-stage the file with normalized line endings
                if stage_file(filepath):
                    print(f"Normalized and staged: {filepath}")
                else:
                    print(f"Warning: Could not stage {filepath}")
    
    if processed_files:
        print(f"Successfully normalized line endings in {len(processed_files)} files.")
        return 0
    else:
        print("No files needed line ending normalization.")
        return 0

if __name__ == '__main__':
    sys.exit(main(*sys.argv[1:])) 