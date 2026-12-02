#!/usr/bin/env bash
#
# CNB buildpack test script
#
# Usage: test/test-cnb.sh [HEROKU_BUILDER] [ARCH] [FIXTURE]
#   HEROKU_BUILDER: Heroku builder (default: builder:24)
#   ARCH: Architecture to test (default: arm64)
#   FIXTURE: Test fixture directory (default: test/fixtures/procfile_with_web_using_applink)
#
# This basic script builds a test image twice to help verify:
# - Initial build downloads and installs the AppLink binary
# - Run the `heroku-applink-service-mesh` on the output image
# - Rebuild reuses the cached binary (ETag-based caching)
# - With HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true, web is wrapped in the service mesh
#   and the build fails without a web process
#
# TODO: Implement more comprehensive testing:
# - Assert specific output messages (e.g., "Reusing cached" on rebuild, Procfile validation output, etc)
# - Test caching behavior when the ARCH changes
# - Test behavior when changing HEROKU_APPLINK_SERVICE_MESH_RELEASE_VERSION

set -euo pipefail

HEROKU_BUILDER="${1:-builder:24}"
ARCH="${2:-arm64}"
FIXTURE="${3:-test/fixtures/procfile_with_web_using_applink}"

BUILDER="heroku/${HEROKU_BUILDER}"
PLATFORM="linux/${ARCH}"

OUTPUT_IMAGE="applink-cnb-test"

output::info() {
	local ansi_blue=$'\e[1;34m'
	local ansi_reset=$'\e[0m'
	echo -e "${ansi_blue}$*${ansi_reset}"
}

remove_image() {
	# shellcheck disable=SC2312 # Intentional: docker command in test condition to check image existence
	if [[ -n "$(docker images -q "${OUTPUT_IMAGE}")" ]]; then
		output::info "Removing test output image '${OUTPUT_IMAGE}'"
		docker rmi "${OUTPUT_IMAGE}" &>/dev/null || true
	fi
}

run_build() {
	output::info "Running pack to build '${FIXTURE}' with CNB using '${BUILDER}' on '${PLATFORM}'"
	pack build "${OUTPUT_IMAGE}" \
		--builder "${BUILDER}" \
		--platform "${PLATFORM}" \
		--buildpack ./ \
		--trust-extra-buildpacks \
		--path "${FIXTURE}"

	output::info "Running 'heroku-applink-service-mesh -v' on output image '${OUTPUT_IMAGE}'"
	docker run \
		--rm "${OUTPUT_IMAGE}" \
		-- heroku-applink-service-mesh -v

	output::info "Running 'heroku-applink-service-mesh-latest-${ARCH} -v' on output image '${OUTPUT_IMAGE}'"
	docker run \
		--rm "${OUTPUT_IMAGE}" \
		-- "heroku-applink-service-mesh-latest-${ARCH}" -v
}

run_always_proxy_build() {
	output::info "Running pack with HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true to build 'test/fixtures/procfile_with_web_using_applink'"
	pack build "${OUTPUT_IMAGE}" \
		--builder "${BUILDER}" \
		--platform "${PLATFORM}" \
		--buildpack ./ \
		--trust-extra-buildpacks \
		--env HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true \
		--path test/fixtures/procfile_with_web_using_applink

	output::info "Checking the default web process is wrapped in the service mesh"
	local expected='["heroku-applink-service-mesh","--always-proxy","--","bash","-c","heroku-applink-service-mesh echo foo"]'
	local actual
	actual=$(docker inspect "${OUTPUT_IMAGE}" --format '{{ index .Config.Labels "io.buildpacks.build.metadata" }}' \
		| jq -c '.processes[] | select(.type == "web") | .command + .args')
	if [[ "${actual}" != "${expected}" ]]; then
		echo "Unexpected web process: ${actual}" >&2
		exit 1
	fi

	output::info "Checking the last web process is used"
	pack build "${OUTPUT_IMAGE}" \
		--builder "${BUILDER}" \
		--platform "${PLATFORM}" \
		--buildpack ./ \
		--trust-extra-buildpacks \
		--env HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true \
		--env HEROKU_APPLINK_SERVICE_MESH_RELEASE_VERSION=0.0.0 \
		--path test/fixtures/procfile_with_duplicate_web

	expected='["heroku-applink-service-mesh","--always-proxy","--","bash","-c","APP_PORT=8080 heroku-applink-service-mesh -- echo \"foo\""]'
	actual=$(docker inspect "${OUTPUT_IMAGE}" --format '{{ index .Config.Labels "io.buildpacks.build.metadata" }}' \
		| jq -c '.processes[] | select(.type == "web") | .command + .args')
	if [[ "${actual}" != "${expected}" ]]; then
		echo "Unexpected web process: ${actual}" >&2
		exit 1
	fi

	local fixture output
	for fixture in procfile_without_web empty; do
		output::info "Checking the build fails without a web process in '${fixture}'"
		if output=$(pack build "${OUTPUT_IMAGE}-no-web" \
			--builder "${BUILDER}" \
			--platform "${PLATFORM}" \
			--buildpack ./ \
			--trust-extra-buildpacks \
			--env HEROKU_APPLINK_SERVICE_MESH_ALWAYS_PROXY=true \
			--path "test/fixtures/${fixture}" 2>&1); then
			echo "Build should fail without a web process" >&2
			exit 1
		fi
		if [[ "${output}" != *"No web process found in Procfile"* ]]; then
			echo "Build failed for another reason:" >&2
			echo "${output}" >&2
			exit 1
		fi
	done
}

remove_image

run_build

output::info "Rebuild to test caching"
run_build

remove_image

run_always_proxy_build

remove_image
