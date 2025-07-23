# AAB Development Context - CellFrame Wallet

## Project Overview
- **Goal**: Develop AAB (Android App Bundle) build pipeline for Google Play Store
- **Current State**: Project has APK build via CMake + Qt6 in GitLab CI
- **Constraint**: Do NOT touch existing APK build - AAB is separate job

## Current Infrastructure Analysis

### Build System
- **CMake + Qt6** with Android support
- **GitLab CI** with Docker container: `demlabs/android/any:qt6`
- **Multi-ABI support**: arm64-v8a, armeabi-v7a, x86_64
- **Signing system**: Uses keystore for APK signing
- **Publication system**: `/opt/buildtools/deploy_files.sh pub_cellframe`

### Key Files Identified
- `.gitlab-ci.yml` - CI configuration
- `buildconfigs/android.cmake` - Android build config
- `prod_build/targets/android.sh` - Android build script
- `prod_build/packaging/android.sh` - APK packaging script
- `os/android/AndroidManifest.xml` - Android manifest
- `version.mk` - Version: 4.1.7

### Qt6 AAB Capabilities (from documentation)
- `cmake --build . --target aab` - Generate AAB
- `androiddeployqt --aab` - Deploy tool AAB support  
- `QT_ANDROID_SIGN_AAB` - CMake signing variable
- AAB location: `<build_path>/android-build/build/outputs/bundle/release/android-build-release.aab`

## Development Strategy

### Phase 1: Infrastructure Investigation ⏳
- [ ] **CURRENT**: Investigate Docker container capabilities
- [ ] Create dev branch for safe development
- [ ] Analyze deployment/publication system
- [ ] Document current signing mechanism

### Phase 2: AAB Build Implementation
- [ ] Create separate AAB build scripts
- [ ] Implement AAB-specific CI job
- [ ] Setup AAB signing (reuse existing keystore)
- [ ] Add validation and testing

### Phase 3: Integration & Validation
- [ ] Test complete pipeline
- [ ] Validate AAB format and signing
- [ ] Document usage and maintenance

## Development Rules
1. **NO changes to existing APK build**
2. **Work in development branch**
3. **Use publication system for debugging/monitoring**
4. **Professional decisions based on investigation, not assumptions**
5. **Keep this context file updated after each step**

## Debug Strategy
- Create investigation CI jobs that publish reports to pub
- Monitor file appearance on pub for pipeline status
- Use 20-minute pipeline timing for planning
- Handle failed pipeline scenarios

## Questions to Resolve
1. Does Docker container have bundletool?
2. How does current signing system work?
3. What AAB-specific tools are available?
4. How to integrate with existing publication system?

---
**Last Updated**: Starting Phase 1 - Infrastructure Investigation
**Current Step**: Creating Docker investigation job 