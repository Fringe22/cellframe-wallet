import re
import sys
import os
import subprocess

def has_uncommitted_changes(path):
    """Return True if file has staged or unstaged changes."""
    try:
        result = subprocess.run(
            ['git', 'status', '--porcelain', '--', path],
            stdout=subprocess.PIPE,
            text=True,
            check=True
        )
        return bool(result.stdout.strip())
    except Exception as e:
        print(f"Warning: unable to determine git status for {path}: {e}")
        return True

def update_manifest_version(manifest_path, version_name, version_code):
    """Update version in a single AndroidManifest.xml file"""
    try:
        with open(manifest_path, 'r') as f:
            manifest_data = f.read()

        # Check current version in AndroidManifest.xml
        version_name_match = re.search(r'android:versionName="(.*?)"', manifest_data)
        version_code_match = re.search(r'android:versionCode="(\d+)"', manifest_data)
        
        if not version_name_match or not version_code_match:
            print(f"Warning: Could not find version info in {manifest_path}")
            return False
            
        current_version_name = version_name_match.group(1)
        current_version_code = version_code_match.group(1)

        # Update if necessary
        if current_version_name != version_name or current_version_code != version_code:
            print(f"Updating {manifest_path} from {current_version_name} ({current_version_code}) to {version_name} ({version_code})")
            manifest_data = re.sub(r'android:versionName="(.*?)"', f'android:versionName="{version_name}"', manifest_data)
            manifest_data = re.sub(r'android:versionCode="(\d+)"', f'android:versionCode="{version_code}"', manifest_data)
            
            # Write the updated manifest back
            with open(manifest_path, 'w') as f:
                f.write(manifest_data)

            subprocess.run(['git', 'add', manifest_path], check=True)
            return True
        else:
            print(f"No update needed for {manifest_path}. Versions match.")
            return False
    except Exception as e:
        print(f"Error updating {manifest_path}: {e}")
        return False

def main(staged_files=None):
    # Read version from version.mk
    version_file = 'version.mk'
    if not os.path.exists(version_file):
        print(f"version.mk not found, skipping version update.")
        return 0

    with open(version_file, 'r') as f:
        version_data = f.read()

    version_major = re.search(r'VERSION_MAJOR=(\d+)', version_data).group(1)
    version_minor = re.search(r'VERSION_MINOR=(\d+)', version_data).group(1)
    version_patch = re.search(r'VERSION_PATCH=(\d+)', version_data).group(1)

    # Bump PATCH before propagating to manifests
    try:
        mj = int(version_major)
        mn = int(version_minor)
        pt = int(version_patch)
    except ValueError:
        print("Invalid version numbers in version.mk; expecting integers")
        return 1

    version_dirty = has_uncommitted_changes(version_file)
    if version_dirty:
        print(f"{version_file} has uncommitted changes; skipping automatic patch increment.")
    else:
        pt += 1

        # Write back bumped patch preserving file format
        new_version_data = re.sub(r'^VERSION_PATCH=\d+$', f'VERSION_PATCH={pt}', version_data, flags=re.MULTILINE)
        if new_version_data != version_data:
            with open(version_file, 'w') as f:
                f.write(new_version_data)
            try:
                subprocess.run(['git', 'add', version_file], check=True)
            except Exception as e:
                print(f"Warning: git add {version_file} failed: {e}")

    # Construct the version strings from final values
    version_name = f"{mj}.{mn}-{pt}"
    # Version code in X.XX.XXX format → Mmmppp encoded as integer without dots
    # Example: 4.3.1 → 4|03|001 = 403001
    version_code = f"{mj}{mn:02d}{pt:03d}"

    # Update single manifest file
    manifest_path = 'os/android/AndroidManifest.xml'
    if not os.path.isfile(manifest_path):
        print(f"Manifest file not found at {manifest_path}")
        return 0

    print(f"Processing manifest {manifest_path}")
    if update_manifest_version(manifest_path, version_name, version_code):
        print("Manifest version updated.")
    else:
        print("Manifest already up to date.")
    return 0 

if __name__ == '__main__':
    main(*sys.argv[1:]) 