#!/bin/bash

# AAB CI Job Debug Script
# Collects all info about job execution, even on failure

DEBUG_REPORT="aab_job_debug_report.txt"

echo "=== AAB CI JOB DEBUG REPORT ===" > $DEBUG_REPORT
echo "Date: $(date)" >> $DEBUG_REPORT
echo "Branch: $CI_COMMIT_REF_NAME" >> $DEBUG_REPORT
echo "Job: any:android:aab:build" >> $DEBUG_REPORT
echo "Exit Code: $?" >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== ENVIRONMENT VARIABLES ===" >> $DEBUG_REPORT
env | grep -E "(ANDROID|QT|JAVA|CI_)" | sort >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== CURRENT DIRECTORY ===" >> $DEBUG_REPORT
pwd >> $DEBUG_REPORT
ls -la >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== BUILD DIRECTORY STATUS ===" >> $DEBUG_REPORT
if [ -d "build_android-aab_release" ]; then
    echo "✅ build_android-aab_release exists" >> $DEBUG_REPORT
    ls -la build_android-aab_release/ >> $DEBUG_REPORT
    
    if [ -d "build_android-aab_release/build" ]; then
        echo "✅ build directory exists" >> $DEBUG_REPORT
        find build_android-aab_release/build -name "*.aab" -o -name "*bundle*" >> $DEBUG_REPORT 2>&1
    else
        echo "❌ build directory missing" >> $DEBUG_REPORT
    fi
    
    if [ -d "build_android-aab_release/dist" ]; then
        echo "✅ dist directory exists" >> $DEBUG_REPORT
        ls -la build_android-aab_release/dist/ >> $DEBUG_REPORT
    else
        echo "❌ dist directory missing" >> $DEBUG_REPORT
    fi
else
    echo "❌ build_android-aab_release directory missing" >> $DEBUG_REPORT
fi
echo "" >> $DEBUG_REPORT

echo "=== ANDROID BUILD ARTIFACTS ===" >> $DEBUG_REPORT
find . -name "*.aab" -o -name "*.apk" -o -name "*bundle*" | head -20 >> $DEBUG_REPORT 2>&1
echo "" >> $DEBUG_REPORT

echo "=== BUILD SCRIPT VALIDATION ===" >> $DEBUG_REPORT
echo "Target android-aab in validate.sh:" >> $DEBUG_REPORT
grep -n "android-aab" prod_build/validate.sh >> $DEBUG_REPORT 2>&1 || echo "❌ android-aab not found in validate.sh" >> $DEBUG_REPORT

echo "android-aab.sh target script:" >> $DEBUG_REPORT
if [ -f "prod_build/targets/android-aab.sh" ]; then
    echo "✅ android-aab.sh exists" >> $DEBUG_REPORT
    head -10 prod_build/targets/android-aab.sh >> $DEBUG_REPORT
else
    echo "❌ android-aab.sh missing" >> $DEBUG_REPORT
fi

echo "android-aab packaging script:" >> $DEBUG_REPORT
if [ -f "prod_build/packaging/android-aab.sh" ]; then
    echo "✅ android-aab packaging exists" >> $DEBUG_REPORT
    head -10 prod_build/packaging/android-aab.sh >> $DEBUG_REPORT
else
    echo "❌ android-aab packaging missing" >> $DEBUG_REPORT
fi
echo "" >> $DEBUG_REPORT

echo "=== RECENT BUILD LOGS (last 50 lines) ===" >> $DEBUG_REPORT
if [ -f "/tmp/build_log.txt" ]; then
    tail -50 /tmp/build_log.txt >> $DEBUG_REPORT 2>&1
else
    echo "No build log found at /tmp/build_log.txt" >> $DEBUG_REPORT
fi
echo "" >> $DEBUG_REPORT

echo "=== DISK SPACE ===" >> $DEBUG_REPORT
df -h >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== MEMORY INFO ===" >> $DEBUG_REPORT
free -h >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== PROCESS LIST ===" >> $DEBUG_REPORT
ps aux | grep -E "(cmake|ninja|gradle|java)" | head -10 >> $DEBUG_REPORT
echo "" >> $DEBUG_REPORT

echo "=== DEBUG COMPLETE ===" >> $DEBUG_REPORT
echo "Report generated at: $(date)" >> $DEBUG_REPORT

# Always try to deploy the debug report, even if job failed
echo "📤 Deploying debug report..."
/opt/buildtools/deploy_files.sh pub_cellframe android/cellframe-wallet/$CI_COMMIT_REF_NAME/ $DEBUG_REPORT || echo "❌ Failed to deploy debug report"

echo "🔍 Debug report created: $DEBUG_REPORT" 