#!/usr/bin/env python3
"""
Git Hooks Integration Script for Cellframe Wallet
Sets up custom pre-commit and post-commit hooks system
"""

import os
import sys
import subprocess
import shutil
from pathlib import Path

class HooksInstaller:
    def __init__(self):
        # Dynamically determine the project root and git directory
        try:
            # Get the top-level directory of the current git repository
            self.project_root = Path(subprocess.check_output(['git', 'rev-parse', '--show-toplevel']).decode().strip())
            # Get the .git directory (could be .git or .git/modules/...) for submodules
            self.git_dir = Path(subprocess.check_output(['git', 'rev-parse', '--git-dir']).decode().strip())
        except Exception as e:
            print(f"❌ Error determining git repository: {e}")
            sys.exit(1)
        self.hooks_dir = Path(__file__).parent
        self.git_hooks_dir = self.git_dir / "hooks"
        
    def check_requirements(self):
        """Check if we can install hooks."""
        print("🔍 Checking requirements...")
        
        # Check if we're in git repository
        if not (self.project_root / ".git").exists():
            print("❌ Not in a Git repository")
            return False
            
        # Check Python version
        if sys.version_info < (3, 6):
            print("❌ Python 3.6+ required")
            return False
            
        print(f"✅ Python {sys.version.split()[0]}")
        print(f"✅ Git repository found")
        print(f"✅ Project root: {self.project_root}")
        
        return True
    
    def create_main_hooks(self):
        """Create main Git hook files that will call our scripts."""
        print("📝 Creating main Git hooks...")

        # Universal Python code for finding project root and adding utils/hooks to sys.path
        find_hooks_code = '''import sys\nimport os\nfrom pathlib import Path\n\ndef find_project_root():\n    env_root = os.environ.get('GIT_WORK_TREE')\n    if env_root and (Path(env_root) / "utils" / "hooks").exists():\n        return Path(env_root)\n    p = Path(__file__).resolve()\n    for parent in p.parents:\n        if (parent / "utils" / "hooks").exists():\n            return parent\n    raise RuntimeError("Could not find project root with utils/hooks")\n\nproject_root = find_project_root()\nhooks_dir = project_root / "utils" / "hooks"\nsys.path.insert(0, str(hooks_dir))\n'''

        # Create pre-commit hook
        pre_commit_content = f'''#!/usr/bin/env python3
"""
Main pre-commit hook for Cellframe Wallet
Calls all hook scripts from utils/hooks/ subdirectories
"""

{find_hooks_code}
from pre_commit import main

if __name__ == "__main__":
    sys.exit(main())
'''

        pre_commit_file = self.git_hooks_dir / "pre-commit"
        pre_commit_file.write_text(pre_commit_content)
        pre_commit_file.chmod(0o755)
        print("✅ Created .git/hooks/pre-commit")

        # Create post-commit hook
        post_commit_content = f'''#!/usr/bin/env python3
"""
Main post-commit hook for Cellframe Wallet
"""

{find_hooks_code}
from post_commit import main

if __name__ == "__main__":
    sys.exit(main())
'''

        post_commit_file = self.git_hooks_dir / "post-commit"
        post_commit_file.write_text(post_commit_content)
        post_commit_file.chmod(0o755)
        print("✅ Created .git/hooks/post-commit")
    
    def create_hook_directories(self):
        """Create subdirectories for different hook groups."""
        print("📁 Creating hook group directories...")
        
        groups = [
            "cpp",      # C++ specific checks
            "cmake",    # CMake file checks  
            "general",  # General file checks
            "python"    # Python script checks
        ]
        
        for group in groups:
            group_dir = self.hooks_dir / group
            group_dir.mkdir(parents=True, exist_ok=True)
            
            # Create __init__.py to make it a Python package
            init_file = group_dir / "__init__.py"
            if not init_file.exists():
                init_file.write_text("# Hook group: " + group + "\n")
                
            print(f"✅ Created group: {group}")
    
    def install(self):
        """Main installation process."""
        print("🚀 Installing Cellframe Wallet Git Hooks System...")
        print("=" * 60)
        
        if not self.check_requirements():
            print("\n❌ Requirements check failed")
            return False
            
        self.create_hook_directories()
        self.create_main_hooks()
        
        print("\n" + "=" * 60)
        print("🎉 Git hooks system installed successfully!")
        print("\nHook groups created:")
        print("  📁 cpp/     - C++ code checks (formatting, style, comments)")
        print("  📁 cmake/   - CMake file validation")
        print("  📁 general/ - General file checks (size, whitespace)")
        print("  📁 python/  - Python script validation")
        print("\nNext steps:")
        print("1. Add hook scripts to the group directories")
        print("2. Test with: git commit (hooks will run automatically)")
        print("3. Check utils/hooks/pre_commit.py for hook runner logic")
        
        return True

def main():
    """Main function."""
    installer = HooksInstaller()
    success = installer.install()
    return 0 if success else 1

if __name__ == "__main__":
    sys.exit(main()) 
