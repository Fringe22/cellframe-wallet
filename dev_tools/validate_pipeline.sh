#!/bin/bash

echo "=== GitLab CI Pipeline Validation ==="

# Check YAML syntax
python3 -c "
import yaml
try:
    config = yaml.safe_load(open('.gitlab-ci.yml', 'r'))
    print('✅ YAML syntax: OK')
    
    # Check for common GitLab CI issues
    issues = []
    
    for job_name, job_config in config.items():
        if job_name.startswith('.') or job_name in ['stages', 'variables', 'include']:
            continue
            
        # Check script format
        if 'script' in job_config:
            script = job_config['script']
            if not isinstance(script, (list, str)):
                issues.append(f'Job {job_name}: script must be string or list')
            elif isinstance(script, list):
                # Check for nested arrays depth
                for cmd in script:
                    if not isinstance(cmd, str):
                        issues.append(f'Job {job_name}: script commands must be strings')
        
        # Check before_script format  
        if 'before_script' in job_config:
            before_script = job_config['before_script']
            if not isinstance(before_script, (list, str)):
                issues.append(f'Job {job_name}: before_script must be string or list')
    
    if issues:
        print('❌ Issues found:')
        for issue in issues:
            print(f'   - {issue}')
        exit(1)
    else:
        print('✅ GitLab CI validation: PASSED')
        
except Exception as e:
    print(f'❌ YAML Error: {e}')
    exit(1)
"

echo "✅ Pipeline validation complete" 