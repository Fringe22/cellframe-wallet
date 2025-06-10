#!/usr/bin/env python3
"""
Post-commit Hook for Cellframe Wallet
Runs actions after successful commit
"""

import os
import sys
import subprocess
from pathlib import Path

class PostCommitRunner:
    def __init__(self):
        self.hooks_dir = Path(__file__).parent
        self.project_root = self.hooks_dir.parent.parent
        
    def get_commit_info(self):
        """Get information about the last commit."""
        try:
            # Get commit hash
            hash_result = subprocess.run(
                ["git", "rev-parse", "HEAD"],
                capture_output=True,
                text=True,
                cwd=self.project_root
            )
            commit_hash = hash_result.stdout.strip()[:8] if hash_result.returncode == 0 else "unknown"
            
            # Get branch name
            branch_result = subprocess.run(
                ["git", "rev-parse", "--abbrev-ref", "HEAD"],
                capture_output=True,
                text=True,
                cwd=self.project_root
            )
            branch_name = branch_result.stdout.strip() if branch_result.returncode == 0 else "unknown"
            
            # Get commit message
            msg_result = subprocess.run(
                ["git", "log", "-1", "--pretty=%B"],
                capture_output=True,
                text=True,
                cwd=self.project_root
            )
            commit_msg = msg_result.stdout.strip() if msg_result.returncode == 0 else "unknown"
            
            return commit_hash, branch_name, commit_msg
            
        except Exception as e:
            print(f"Warning: Could not get commit info: {e}")
            return "unknown", "unknown", "unknown"
    
    def run_post_actions(self):
        """Run post-commit actions."""
        print("🎉 Post-commit actions...")
        
        commit_hash, branch_name, commit_msg = self.get_commit_info()
        
        print(f"✅ Commit {commit_hash} completed on branch: {branch_name}")
        
        # Check for special commit messages
        if "[version]" in commit_msg.lower():
            print("📝 Version-related commit detected")
            
        if "[docs]" in commit_msg.lower():
            print("📚 Documentation commit detected")
            
        if "[test]" in commit_msg.lower():
            print("🧪 Test-related commit detected")
        
        # Optional: Run quick tests if build directory exists
        build_dir = self.project_root / "build"
        if build_dir.exists() and (self.project_root / "CMakeLists.txt").exists():
            print("🏗️  Build directory found - could run quick tests here")
            # Uncomment to actually run tests:
            # self.run_quick_tests()
        
        print("✅ Post-commit actions completed!")
        
    def run_quick_tests(self):
        """Run quick tests after commit (optional)."""
        try:
            print("🧪 Running quick tests...")
            result = subprocess.run(
                ["make", "-j4", "test"],
                cwd=self.project_root / "build",
                timeout=60  # 1 minute timeout
            )
            
            if result.returncode == 0:
                print("✅ Quick tests passed")
            else:
                print("⚠️  Quick tests failed (not blocking)")
                
        except subprocess.TimeoutExpired:
            print("⚠️  Quick tests timed out")
        except Exception as e:
            print(f"⚠️  Could not run quick tests: {e}")

def main():
    """Main entry point."""
    runner = PostCommitRunner()
    
    try:
        runner.run_post_actions()
        return 0
        
    except Exception as e:
        print(f"❌ Post-commit error: {e}")
        return 0  # Don't fail the commit for post-commit errors

if __name__ == "__main__":
    sys.exit(main()) 