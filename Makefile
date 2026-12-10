.PHONY: gen ln ln-pull init release-android create-windows-installer aux-setup-android-signing \
        ci-lint-dart ci-test-flutter \
        ci-build-android-apk ci-build-android-aab \
        ci-setup-ruby ci-setup-gpr \
        ci-fastlane-build-ipa ci-fastlane-build-simulator \
        ci-fastlane-build-ios ci-fastlane-build-ios-simulator \
        ci-setup-ruby-macos

gen:
	@echo "* Starting code generation... *"
	@dart run build_runner build
	@$(MAKE) -C plugins/vpn_plugin gen
	@echo "* Code generation successful *"

ln:
	@echo "* Generating localizations *"
	@dart run intl_utils:generate

# Download approved translations from TwoSky and generate Dart localization.
ln-pull:
	@dart run scripts/pull_localizations.dart
	@$(MAKE) ln

ln-validate:
	@echo "* Validating locales... *"
	dart scripts/l10n/l10n_validator.dart
	@echo "* Locales validated. *"

init:
	@echo "* Running flutter clean *"
	@flutter clean
	@echo "* Getting latest dependencies *"
	@flutter pub get
	@echo "* Running build runner *"
	@dart run build_runner build
	@dart pub run intl_utils:generate
	@$(MAKE) -C plugins/vpn_plugin init

.dart_tool/package_config.json: pubspec.yaml pubspec.lock
	@echo "* Resolving dependencies... *"
	@flutter pub get 2>&1 | \
		grep -v 'untranslated message' | \
		grep -v 'To see a detailed report' | \
		grep -v 'untranslated-messages-file' | \
		grep -v 'This will generate' | cat
	@echo "* Dependencies resolved. *"

lib/common/localization/generated/l10n.dart: .dart_tool/package_config.json lib/common/localization/arb/*.arb
	@echo "* Generating localization... *"
	@dart run intl_utils:generate 2>&1 | \
		grep -v 'untranslated message' | \
		grep -v 'untranslated-messages-file' | \
		grep -v 'This will generate' | cat
	@flutter gen-l10n 2>&1 | \
		grep -v 'untranslated message' | \
		grep -v 'untranslated-messages-file' | \
		grep -v 'This will generate' | cat
	@echo "* Localization generated. *"

.dart_tool/build/entrypoint/build.dart: lib/common/localization/generated/l10n.dart
	@echo "* Starting code generation... *"
	@dart run build_runner build
	@$(MAKE) -C plugins/vpn_plugin gen
	@echo "* Code generation successful *"

aux-setup-android-signing:
	@echo "Enter password for Android keystore (will be used for keystore AND written to android/local.properties):"
	@read -s PASSWORD; echo ""; \
	echo "* Generating android/trusttunnel.keystore (alias: trusttunnel) *"; \
	mkdir -p android; \
	rm -f android/trusttunnel.keystore; \
	keytool -genkeypair -v \
		-keystore android/trusttunnel.keystore \
		-alias trusttunnel \
		-keyalg RSA \
		-keysize 2048 \
		-validity 10500 \
		-sigalg SHA256withRSA \
		-storepass $$PASSWORD \
		-keypass $$PASSWORD; \
	echo "* Updating android/local.properties (preserve other keys; replace signingConfigKey* only) *"; \
	touch android/local.properties; \
	grep -vE '^[[:space:]]*signingConfigKey(Alias|Password|StorePath|StorePassword)[[:space:]]*=' android/local.properties > android/local.properties.tmp || true; \
	mv android/local.properties.tmp android/local.properties; \
	printf "%s\n" \
		"signingConfigKeyAlias=trusttunnel" \
		"signingConfigKeyPassword=$$PASSWORD" \
		"signingConfigKeyStorePath=./trusttunnel.keystore" \
		"signingConfigKeyStorePassword=$$PASSWORD" \
		>> android/local.properties; \
	echo "* Android signing setup done. *"

release-android:
	@echo "* Building Android release (AAB) *"
	@flutter build appbundle --release --flavor googlePlay
	@echo "* Android release build done *"

# Builds the Windows installer end-to-end: Flutter x64 bundle, mixed ARM64
# bundle, VC++ redistributable and the Inno Setup package.
# Usage:
#   make create-windows-installer | Build the Windows installer with default settings.
#   make create-windows-installer PROJECT_VERSION=1.2.3 BUILD_NUMBER=42 | Specify the app version and build number.
#   make create-windows-installer CONFIGURATION=Profile | Debug, Profile or Release (default: Release).
#   make create-windows-installer SKIP_FLUTTER_BUILD=1 | Reuse existing bundles and skip the Flutter build.
#   make create-windows-installer FORCE_DOWNLOAD=1 | Re-download the VC++ redistributable.
#
# Result:
#   build/windows/installer/TrustTunnelSetup.exe
create-windows-installer:
	@echo "* Building Windows installer (version $(or $(PROJECT_VERSION),0.0.0), build $(or $(BUILD_NUMBER),0), $(or $(CONFIGURATION),Release)) *"
	@powershell.exe -NoProfile -ExecutionPolicy Bypass -File windows/inno/Build-Installer.ps1 \
		-AppVersion "$(or $(PROJECT_VERSION),0.0.0)" \
		-BuildNumber "$(or $(BUILD_NUMBER),0)" \
		-Configuration "$(or $(CONFIGURATION),Release)" $(if $(filter 1,$(SKIP_FLUTTER_BUILD)),-SkipFlutterBuild,) $(if $(filter 1,$(FORCE_DOWNLOAD)),-ForceDownload,)
	@echo "* Windows installer build done: build/windows/installer/TrustTunnelSetup.exe *"

ci-lint-dart:
	@echo "* Running flutter analyze *"
	@flutter analyze
	@echo "* Lint OK *"

ci-test-flutter:
	@echo "* Running flutter test *"
	@flutter test
	@echo "* Tests OK *"

ci-setup-gpr:
	@if [ -z "$$GPR_KEY" ]; then \
		echo "ERROR: GPR_KEY env var is not set"; exit 1; \
	fi
	@echo "* GPR_KEY is set *"

ci-setup-ruby:
	@echo "* Setting up Ruby gems (ios/) *"
	@cd ios && bundle config set --local path '.bundle/vendor' && bundle install
	@echo "* Ruby setup done *"

ci-setup-ruby-macos:
	@echo "* Setting up Ruby gems (macos/) *"
	@cd macos && bundle config set --local path '.bundle/vendor' && bundle install
	@echo "* Ruby setup done *"

ci-build-android-apk: .dart_tool/build/entrypoint/build.dart
	@if [ -z "$$PROJECT_VERSION" ]; then \
		echo "ERROR: PROJECT_VERSION env var is not set"; exit 1; \
	fi
	@if [ -z "$$BUILD_NUMBER" ]; then \
		echo "ERROR: BUILD_NUMBER env var is not set"; exit 1; \
	fi
	@echo "* Building Android APK (release) *"
	@flutter build apk --release --flavor standalone \
		--build-name=$$PROJECT_VERSION \
		--build-number=$$BUILD_NUMBER
	@echo "* Android APK build done *"

ci-build-android-aab: .dart_tool/build/entrypoint/build.dart
	@if [ -z "$$PROJECT_VERSION" ]; then \
		echo "ERROR: PROJECT_VERSION env var is not set"; exit 1; \
	fi
	@if [ -z "$$BUILD_NUMBER" ]; then \
		echo "ERROR: BUILD_NUMBER env var is not set"; exit 1; \
	fi
	@echo "* Building Android AAB (release) *"
	@flutter build appbundle --release --flavor googlePlay \
		--build-name=$$PROJECT_VERSION \
		--build-number=$$BUILD_NUMBER
	@echo "* Android AAB build done *"

ci-fastlane-build-ipa: ci-setup-gpr ci-setup-ruby
	@echo "* Building iOS IPA via fastlane *"
	@cd ios && bundle exec fastlane build_ipa type:"$${BUILD_TYPE:-adhoc}"
	@echo "* iOS IPA build done *"

ci-fastlane-build-simulator: ci-setup-gpr ci-setup-ruby
	@echo "* Building iOS Simulator app via fastlane *"
	@cd ios && bundle exec fastlane build_simulator_app_and_zip
	@echo "* iOS Simulator build done *"

ci-fastlane-build-ios: ci-fastlane-build-ipa

ci-fastlane-build-ios-simulator: ci-fastlane-build-simulator

ci-fastlane-build-macos: ci-setup-gpr ci-setup-ruby-macos
	@echo "* Building macOS app via fastlane *"
	@cd macos && bundle exec fastlane build_and_package type:"$${BUILD_TYPE:-developer_id}"
	@echo "* macOS build done *"

include make/ci.mk
