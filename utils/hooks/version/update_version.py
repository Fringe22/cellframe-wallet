import re
import sys
import os
import subprocess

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

    # Construct the version strings
    # version_name keeps existing naming scheme
    version_name = f"{version_major}.{version_minor}-{version_patch}"
    # Version code in X.XX.XXX format → Mmmppp encoded as integer without dots
    # Example: 4.3.1 → 4|03|001 = 403001
    try:
        mj = int(version_major)
        mn = int(version_minor)
        pt = int(version_patch)
    except ValueError:
        print("Invalid version numbers in version.mk; expecting integers")
        return 1

    version_code = f"{mj}{mn:02d}{pt:03d}"

    # Read AndroidManifest.xml
    with open('os/android/AndroidManifest.xml', 'r') as f:
        manifest_data = f.read()

    # Check current version in AndroidManifest.xml
    current_version_name = re.search(r'android:versionName="(.*?)"', manifest_data).group(1)
    current_version_code = re.search(r'android:versionCode="(\d+)"', manifest_data).group(1)

    # Update if necessary
    if current_version_name != version_name or current_version_code != version_code:
        print(f"Updating AndroidManifest.xml from {current_version_name} ({current_version_code}) to {version_name} ({version_code})")
        manifest_data = re.sub(r'android:versionName="(.*?)"', f'android:versionName="{version_name}"', manifest_data)
        manifest_data = re.sub(r'android:versionCode="(\d+)"', f'android:versionCode="{version_code}"', manifest_data)
        
        # Write the updated manifest back
        with open('os/android/AndroidManifest.xml', 'w') as f:
            f.write(manifest_data)

        subprocess.run(['git', 'add', 'os/android/AndroidManifest.xml'], check=True)
    else:
        print("No update needed. Versions match.")
    return 0 

if __name__ == '__main__':
    main(*sys.argv[1:]) 