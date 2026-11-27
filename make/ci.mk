# Make targets used exclusively by the GitHub Actions workflows.
#
# The shared AdGuardSoftwareLimited/flutter-actions build workflows export
# BUILD_NAME, BUILD_NUMBER, BUILD_MODE, SIGNING_TYPE and MACOS_SIGNING_TYPE;
# these targets read those variables instead of taking arguments, so a workflow
# only passes one-line commands.
#
# The native artifact downloads below also need GPR_KEY (GitHub Packages). The
# caller cannot pass it into a reusable workflow, and the shared workflows
# declare no secrets. Until flutter-actions exports GPR_KEY itself, these
# targets run without it and the downloads fail (see the PR description).

.PHONY: gha-prepare-android gha-build-android-apk gha-build-android-aab \
	gha-prepare-ios gha-config-ios gha-build-ios \
	gha-prepare-macos gha-config-macos gha-build-macos \
	gha-prepare-windows gha-build-windows

GHA_BUILD_NAME_ARG := $(if $(BUILD_NAME),--build-name=$(BUILD_NAME),)
GHA_BUILD_NUMBER_ARG := $(if $(BUILD_NUMBER),--build-number=$(BUILD_NUMBER),)

# Run Bundler with the platform Gemfile from the repository root.
gha_bundle = BUNDLE_GEMFILE=$(CURDIR)/$(1)/Gemfile bundle exec

### Android

gha-prepare-android: init
	flutter precache --android

gha-build-android-apk:
	flutter build apk --release $(GHA_BUILD_NAME_ARG) $(GHA_BUILD_NUMBER_ARG) --no-pub

gha-build-android-aab:
	flutter build appbundle --release $(GHA_BUILD_NAME_ARG) $(GHA_BUILD_NUMBER_ARG) --no-pub

### Apple platforms
# Configuration and the Fastlane build are separate targets because the shared
# build workflows run them as separate steps, with the signing assets synced in
# between. prepare-ruby exports RBENV_VERSION for the job, so Bundler resolves
# the installed Ruby from the repository root as well as from the platform dir.

gha-prepare-ios: init
	flutter precache --ios
	cd ios && bundle exec pod install

gha-config-ios:
	$(call gha_bundle,ios) flutter build ios --release --config-only $(GHA_BUILD_NAME_ARG) $(GHA_BUILD_NUMBER_ARG) --no-pub

gha-build-ios:
	@cd ios && if [ "$$BUILD_MODE" = simulator ]; then \
		bundle exec fastlane build_simulator_app_and_zip; \
	else \
		bundle exec fastlane build_ipa type:"$$SIGNING_TYPE"; \
	fi

gha-prepare-macos: init
	cd macos && bundle exec pod install

gha-config-macos:
	$(call gha_bundle,macos) flutter build macos --release --config-only $(GHA_BUILD_NAME_ARG) $(GHA_BUILD_NUMBER_ARG) --no-pub

gha-build-macos:
	cd macos && bundle exec fastlane build_macos_app type:"$$MACOS_SIGNING_TYPE"

### Windows

gha-prepare-windows: init
	flutter precache --windows

gha-build-windows:
	flutter build windows --release $(GHA_BUILD_NAME_ARG) $(GHA_BUILD_NUMBER_ARG) --no-pub
