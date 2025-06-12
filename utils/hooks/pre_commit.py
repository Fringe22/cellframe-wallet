#!/usr/bin/env python3
"""
Main Pre-commit Hook Runner for Cellframe Wallet
Discovers and runs all hook scripts from group subdirectories
Works ONLY with files staged for the current commit
"""

import os
import sys
import subprocess
import importlib.util
from pathlib import Path
from typing import List, Tuple

class PreCommitRunner:
    def __init__(self):
        self.hooks_dir = Path(__file__).parent
        self.project_root = self.hooks_dir.parent.parent
        self.failed_hooks = []
        self.passed_hooks = []
        
    def get_staged_files(self) -> List[str]:
        """Get list of files staged for current commit."""
        try:
            # Get staged files (added, copied, modified - ready for commit)
            result = subprocess.run(
                ["git", "diff", "--cached", "--name-only", "--diff-filter=ACM"],
                capture_output=True,
                text=True,
                cwd=self.project_root
            )
            if result.returncode == 0:
                staged_files = [f.strip() for f in result.stdout.splitlines() if f.strip()]
                return staged_files
            return []
        except Exception as e:
            print(f"Warning: Could not get staged files: {e}")
            return []
    
    def get_file_status_info(self) -> dict:
        """Get detailed information about staged files."""
        try:
            # Get staged files with their status
            result = subprocess.run(
                ["git", "diff", "--cached", "--name-status"],
                capture_output=True,
                text=True,
                cwd=self.project_root
            )
            
            file_status = {}
            if result.returncode == 0:
                for line in result.stdout.splitlines():
                    if line.strip():
                        parts = line.strip().split('\t', 1)
                        if len(parts) == 2:
                            status, filename = parts
                            file_status[filename] = status
            
            return file_status
        except Exception as e:
            print(f"Warning: Could not get file status: {e}")
            return {}
    
    def print_files_info(self, staged_files: List[str]):
        """Print information about staged files."""
        if not staged_files:
            return
            
        file_status = self.get_file_status_info()
        
        # Group files by type
        file_types = {}
        for file_path in staged_files:
            ext = Path(file_path).suffix.lower()
            if not ext:
                ext = "no extension"
            
            if ext not in file_types:
                file_types[ext] = []
            file_types[ext].append(file_path)
        
        print("📋 Staged files by type:")
        for ext, files in sorted(file_types.items()):
            status_info = []
            for file_path in files:
                status = file_status.get(file_path, "?")
                status_desc = {
                    'A': 'Added',
                    'M': 'Modified', 
                    'C': 'Copied',
                    'D': 'Deleted',
                    'R': 'Renamed'
                }.get(status, 'Unknown')
                status_info.append(f"{status_desc[:3]}")
            
            unique_statuses = list(set(status_info))
            print(f"   {ext:12} ({len(files):2} files) - {', '.join(unique_statuses)}")
        
        print()

    def discover_hook_scripts(self) -> List[Tuple[str, Path]]:
        """Discover all hook scripts in group subdirectories."""
        hook_scripts = []
        for group_dir in self.hooks_dir.iterdir():
            if group_dir.is_dir() and not group_dir.name.startswith('.'):
                for script_file in group_dir.glob("*.py"):
                    if script_file.name != "__init__.py":
                        hook_scripts.append((group_dir.name, script_file))
        hook_scripts.sort(key=lambda x: x[0])
        return hook_scripts
    
    def run_hook_script(self, group: str, script_path: Path, staged_files: List[str]) -> bool:
        """Run a single hook script."""
        script_name = script_path.stem
        
        try:
            # Try to import and run the script as a module
            spec = importlib.util.spec_from_file_location(f"{group}_{script_name}", script_path)
            if spec and spec.loader:
                module = importlib.util.module_from_spec(spec)
                spec.loader.exec_module(module)
                
                # Look for main function or run function
                if hasattr(module, 'main'):
                    result = module.main(staged_files)
                elif hasattr(module, 'run'):
                    result = module.run(staged_files)
                else:
                    print(f"⚠️  {group}/{script_name}: No main() or run() function found")
                    return True
                
                return result == 0 or result is True
            
        except Exception as e:
            print(f"❌ {group}/{script_name}: Failed to run - {e}")
            return False
        
        # Fallback: run as external script
        try:
            result = subprocess.run(
                [sys.executable, str(script_path)] + staged_files,
                cwd=self.project_root,
                capture_output=True,
                text=True
            )
            
            if result.stdout:
                print(result.stdout.strip())
            if result.stderr:
                print(result.stderr.strip())
                
            return result.returncode == 0
            
        except Exception as e:
            print(f"❌ {group}/{script_name}: Failed to execute - {e}")
            return False
    
    def run_all_hooks(self) -> bool:
        """Run all discovered hook scripts."""
        print("🔍 Running pre-commit hooks on staged files...")
        print("=" * 60)
        
        staged_files = self.get_staged_files()
        if not staged_files:
            print("ℹ️  No files staged for commit")
            print("   Use 'git add <files>' to stage files before committing")
            return True
        
        print(f"📁 Found {len(staged_files)} staged files for commit")
        self.print_files_info(staged_files)
        
        hook_scripts = self.discover_hook_scripts()
        if not hook_scripts:
            print("⚠️  No hook scripts found in group directories")
            print("   Run 'python3 utils/hooks/install.py' to set up hooks")
            return True
            
        print(f"🔧 Running {len(hook_scripts)} hook scripts...")
        print("")
        
        all_passed = True
        
        for group, script_path in hook_scripts:
            script_name = script_path.stem
            print(f"⚡ Running {group}/{script_name}...")
            
            success = self.run_hook_script(group, script_path, staged_files)
            
            if success:
                self.passed_hooks.append(f"{group}/{script_name}")
                print(f"✅ {group}/{script_name} - PASSED")
            else:
                self.failed_hooks.append(f"{group}/{script_name}")
                print(f"❌ {group}/{script_name} - FAILED")
                all_passed = False
            
            print("")
        
        return all_passed
    
    def print_summary(self, success: bool):
        """Print execution summary."""
        print("=" * 60)
        
        if success:
            print("✅ All pre-commit hooks PASSED")
            print(f"📊 {len(self.passed_hooks)} checks completed successfully")
            print("🚀 Commit is ready to proceed!")
        else:
            print("❌ Some pre-commit hooks FAILED")
            print(f"📊 Passed: {len(self.passed_hooks)}, Failed: {len(self.failed_hooks)}")
            
            if self.failed_hooks:
                print("\n💥 Failed hooks:")
                for hook in self.failed_hooks:
                    print(f"  • {hook}")
                    
                print("\n🔧 How to fix:")
                print("  1. Review the error messages above")
                print("  2. Fix the issues in your staged files")
                print("  3. Run 'git add <fixed-files>' to stage the fixes")
                print("  4. Try committing again")
                print("\n⚠️  Or use 'git commit --no-verify' to bypass hooks (not recommended)")
        
        print("")

def main():
    """Main entry point."""
    runner = PreCommitRunner()
    
    try:
        success = runner.run_all_hooks()
        runner.print_summary(success)
        return 0 if success else 1
        
    except KeyboardInterrupt:
        print("\n⚠️  Pre-commit hooks interrupted by user")
        return 1
    except Exception as e:
        print(f"\n❌ Unexpected error: {e}")
        return 1

if __name__ == "__main__":
    sys.exit(main()) 