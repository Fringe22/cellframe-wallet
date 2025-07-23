#!/bin/bash

BRANCH="feature/aab-build-pipeline"
REPORT_URL="https://internal-pub.cellframe.net/android/cellframe-wallet/${BRANCH}//android_env_report.txt"

echo "=== AAB Investigation Status Check ==="
echo "Branch: $BRANCH"
echo "Report URL: $REPORT_URL"
echo ""

echo "Checking pub for investigation report..."
if curl -s --head "$REPORT_URL" | head -1 | grep -q "200 OK"; then
    echo "✅ Report file EXISTS on pub!"
    echo ""
    echo "Downloading report..."
    wget -q "$REPORT_URL" -O android_env_report.txt
    echo "✅ Report downloaded to: android_env_report.txt"
    echo ""
    echo "=== REPORT PREVIEW ==="
    head -20 android_env_report.txt
    echo ""
    echo "=== FULL REPORT AVAILABLE IN: android_env_report.txt ==="
else
    echo "❌ Report file NOT FOUND on pub"
    echo ""
    echo "Next steps:"
    echo "1. Go to GitLab CI: https://gitlab.demlabs.net/cellframe/cellframe-wallet/-/pipelines"
    echo "2. Find pipeline for branch: $BRANCH"
    echo "3. Click on manual job: investigate:android:environment"
    echo "4. Start the job manually"
    echo "5. Wait for completion and re-run this script"
fi 