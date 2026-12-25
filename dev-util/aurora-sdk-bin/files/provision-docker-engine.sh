#!/bin/bash
# Provision the Aurora SDK Docker build engine.
# Run as a normal user in the docker group with the daemon running.
# Usage: provision-docker-engine.sh [path/to/buildengine-docker.7z]
set -euo pipefail

SDK="/opt/aurora-sdk"
VER="@PV@"
VARIANT="AuroraOS-SDK-${VER}"
ARCHIVE="${1:-$(portageq distdir)/buildengine-docker.7z}"
TAG="${USER:-$(id -un)}"
U="$(id -u)"
IMAGE="aurora-os-build-engine-${VER}-mb2:${TAG}"
NETWORK="aurora-sdk-${VER}-mb2:${TAG}"
VOLUME="aurora-sdk-${VER}-mb2-${TAG}"
MERDK="${SDK}/mersdk"
SDKTOOL="${SDK}/libexec/qtcreator/sdktool"
LIBSFDK_INI="${SDK}/share/qtcreator/${VARIANT}/libsfdk.ini"
SEVENZ="$(command -v 7z || command -v 7zz || true)"

[[ -n "${SEVENZ}" ]] || { echo "app-arch/7zip (7z/7zz) is required"; exit 1; }
[[ -r "${ARCHIVE}" ]] || { echo "Archive not found: ${ARCHIVE}"; exit 1; }
[[ -w "${MERDK}" ]] || { echo "No write access to ${MERDK}; run: chown -R \$USER ${SDK}"; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker daemon unavailable / no permission"; exit 1; }

# Archive carries a mersdk/ prefix (aurora.tar, srv.tar, targets/...) -> extract at SDK root.
"${SEVENZ}" x -y -o"${SDK}" "${ARCHIVE}"
[[ -f "${MERDK}/aurora.tar" && -f "${MERDK}/srv.tar" ]] || {
	echo "Expected ${MERDK}/aurora.tar and srv.tar after extraction"; exit 1; }

cat > "${MERDK}/Dockerfile" <<EOF
FROM scratch
ADD aurora.tar /
ADD --chown=${U} srv.tar /
LABEL SharedInstall="${SDK}" \\
      SharedHome="${SDK}/home" \\
      SharedSrc="${SDK}/workspace" \\
      SharedTarget="${SDK}/mersdk/targets" \\
      SharedConfig="${SDK}/vmshare" \\
      SharedSsh="${SDK}/mersdk/ssh" \\
      SshPort="2222" \\
      DBusPort="7777"
RUN chown -R --from=mersdk "${U}" /etc/mersdk /home/mersdk; \\
    usermod -u "${U}" mersdk
CMD ["/usr/bin/setarch", "x86_64", "/sbin/init"]
EOF

docker network inspect "${NETWORK}" >/dev/null 2>&1 || docker network create --driver bridge "${NETWORK}"
docker build --tag "${IMAGE}" --quiet "${MERDK}"
docker run --rm -v "${VOLUME}:/srv/mer" "${IMAGE}" echo
rm -f "${MERDK}/aurora.tar" "${MERDK}/Dockerfile"

"${SDKTOOL}" rmSfdkBuildEngine --vm-uri "sfdkvm:VirtualBox#Aurora Build Engine ${VER}-mb2" || true
"${SDKTOOL}" addSfdkBuildEngine \
	--installdir "${SDK}" --vm-uri "sfdkvm:Docker#${IMAGE}" --autodetected true \
	--shared-install "${SDK}" --shared-home "${SDK}/home" \
	--shared-targets "${SDK}/mersdk/targets" --shared-ssh "${SDK}/mersdk/ssh" \
	--shared-config "${SDK}/vmshare" --shared-src "${SDK}/workspace" \
	--host 127.0.0.1 --username mersdk \
	--private-key-file "${SDK}/vmshare/ssh/private_keys/sdk" \
	--ssh-port 2222 --dbus-port 7777 --headless

sed -i '/^MaskedVmTypes=Docker$/d' "${LIBSFDK_INI}" || true
echo "Done. Verify: sfdk tools list ; sfdk engine exec mb2 --version"
