# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

VIRTUALX_REQUIRED="always"
inherit desktop toolchain-funcs virtualx wrapper xdg

MY_BUILD_DATE="25.05.28-09.10.39"
MY_INSTALLER="AuroraSDK-${PV}-MB2-release-linux-64-offline-${MY_BUILD_DATE}.run"
MY_DOCKER_ARCHIVE="buildengine-docker.7z"
MY_DOCKER_URL="https://sdk-repo.omprussia.ru/sdk/repositories/MB2/repository-${PV}-MB2/common/org.merproject.mersdkdocker/2022.12.12-1${MY_DOCKER_ARCHIVE}"
CONFIG_VARIANT="AuroraOS-SDK-${PV}"

DESCRIPTION="Aurora OS SDK (MB2): IDE, targets and tooling; Docker build engine provisioned separately"
HOMEPAGE="https://developer.auroraos.ru/"
SRC_URI="${MY_INSTALLER} ${MY_DOCKER_ARCHIVE}"

LICENSE="all-rights-reserved"
SLOT="0"
KEYWORDS="-* amd64"
RESTRICT="bindist fetch mirror strip"
QA_PREBUILT="opt/aurora-sdk/*"

RDEPEND="
	app-arch/7zip
	app-containers/docker
	app-containers/docker-cli
	dev-libs/glib:2
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libglvnd
	media-libs/mesa
	net-misc/openssh
	sys-libs/zlib
	x11-libs/libICE
	x11-libs/libSM
	x11-libs/libX11
	x11-libs/libXext
	x11-libs/libXrender
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	x11-libs/xcb-util-cursor
	x11-libs/xcb-util-image
	x11-libs/xcb-util-keysyms
	x11-libs/xcb-util-renderutil
	x11-libs/xcb-util-wm
"
BDEPEND="
	dev-lang/python
	media-libs/mesa
	net-misc/openssh
"

S="${WORKDIR}"
INSTALL_DIR="${T}/sdk_install"
FAKE_HOME="${T}/portage_home"
FAKE_BIN="${T}/fake_bin"

pkg_nofetch() {
	einfo "Download the offline installer from:"
	einfo "  https://developer.auroraos.ru/downloads/sdk_mb2/${PV}/linux"
	einfo "and place '${MY_INSTALLER}' into '${DISTDIR}'."
	einfo
	einfo "Download the Docker build engine image:"
	einfo "  ${MY_DOCKER_URL}"
	einfo "and place '${MY_DOCKER_ARCHIVE}' into '${DISTDIR}'."
	einfo "Verify with: 7z t ${MY_DOCKER_ARCHIVE}"
}

src_unpack() {
	cp "${DISTDIR}/${MY_INSTALLER}" "${WORKDIR}/installer.run" || die
	chmod +x "${WORKDIR}/installer.run" || die
}

src_compile() {
	mkdir -p "${FAKE_BIN}" || die

	# VBoxManage shim: passes version/cpuCount parsing; all VM operations are no-ops.
	cat <<-EOF > "${T}/vboxmanage.c" || die
		#include <stdio.h>
		#include <string.h>
		int main(int argc, char **argv) {
			if (argc > 1 && strcmp(argv[1], "--version") == 0)
				printf("7.1.8r168469\n");
			else if (argc > 2 && strcmp(argv[1], "list") == 0 && strcmp(argv[2], "systemproperties") == 0)
				printf("Default machine folder:          ${FAKE_HOME}/VirtualBox VMs\nMaximum guest CPU count:         32\nAPI language:                    C\n");
			else if (argc > 2 && strcmp(argv[1], "list") == 0 && strcmp(argv[2], "hostinfo") == 0)
				printf("Processor core count: 4\nProcessor count: 4\nMemory size: 8192 MByte\nMemory available: 4096 MByte\n");
			return 0;
		}
	EOF
	$(tc-getCC) ${CFLAGS} ${LDFLAGS} "${T}/vboxmanage.c" -o "${FAKE_BIN}/VBoxManage" || die

	# The installer aborts when `id -u` == 0; answer non-root for -u, proxy the rest.
	local real_id="$(command -v id)"
	cat <<-EOF > "${FAKE_BIN}/id" || die
		#!/bin/sh
		if [ "\$1" = "-u" ]; then echo 1000; else exec "${real_id}" "\$@"; fi
	EOF
	chmod +x "${FAKE_BIN}/id" || die

	python3 "${FILESDIR}/extract-controller.py" "${WORKDIR}/installer.run" \
		"${T}/controller_qs.qs" || die
}

src_install() {
	mkdir -p "${INSTALL_DIR}" "${FAKE_HOME}" "${T}/runtime" || die
	chmod 0700 "${T}/runtime" || die
	addpredict /dev/udmabuf

	# Built-in controller + tail: drop the VBox engine image dependency, skip emulator.
	cat "${T}/controller_qs.qs" > "${WORKDIR}/install.qs" || die
	cat <<-EOF >> "${WORKDIR}/install.qs" || die
		var BROOKLYN_TARGET = "${INSTALL_DIR}";
		Controller.prototype.TargetDirectoryPageCallback = function() {
			var w = gui.currentPageWidget();
			if (w && w.TargetDirectoryLineEdit)
				w.TargetDirectoryLineEdit.setText(BROOKLYN_TARGET);
			gui.clickButton(buttons.NextButton);
		}
		var brooklynOrigCS = Controller.prototype.ComponentSelectionPageCallback;
		Controller.prototype.ComponentSelectionPageCallback = function() {
			var mersdk = installer.componentByName("org.merproject.mersdk");
			if (mersdk) {
				mersdk.setValue("Dependencies", "");
				installer.componentsToInstallNeedsRecalculation();
			}
			var widget = gui.currentPageWidget();
			if (widget && widget.deselectComponent) {
				widget.deselectComponent("org.merproject.mersdkvbox");
				widget.deselectComponent("org.merproject.emulators.emulator_latest");
			}
			brooklynOrigCS.call(this);
		}
	EOF

	export PATH="${FAKE_BIN}:${PATH}"
	export HOME="${FAKE_HOME}"
	export XDG_RUNTIME_DIR="${T}/runtime"
	export QT_QPA_PLATFORM=xcb
	export LIBGL_ALWAYS_SOFTWARE=1

	virtx "${WORKDIR}/installer.run" --script "${WORKDIR}/install.qs" --verbose \
		non-interactive=true accept-licenses=true \
		"TargetDir=${INSTALL_DIR}" \
		"homeDir=${FAKE_HOME}" "HomeDir=${FAKE_HOME}" \
		"workspaceDir=${INSTALL_DIR}/workspace" \
		"remove-packages=org.merproject.emulators.emulator_latest,org.merproject.mersdkvbox"

	[[ -d "${INSTALL_DIR}/bin" ]] || {
		[[ -f "${INSTALL_DIR}/InstallationLog.txt" ]] && cat "${INSTALL_DIR}/InstallationLog.txt"
		die "SDK files were not extracted; check InstallationLog.txt"
	}

	dodir /opt/aurora-sdk
	cp -a "${INSTALL_DIR}/." "${ED}/opt/aurora-sdk/" || die
	mkdir -p "${ED}/opt/aurora-sdk/home" "${ED}/opt/aurora-sdk/workspace" || die

	# Relocate install/home paths and their aligned mount points (alignedMountPointFor).
	local ws="${INSTALL_DIR}/workspace"
	local ws_mp="/$(printf '%s' "${ws:1:1}" | tr '[:lower:]' '[:upper:]')${ws:2}"
	local hm_mp="/$(printf '%s' "${FAKE_HOME:1:1}" | tr '[:lower:]' '[:upper:]')${FAKE_HOME:2}"
	local f
	while IFS= read -r -d '' f; do
		sed -i \
			-e "s|${INSTALL_DIR}|/opt/aurora-sdk|g" \
			-e "s|${FAKE_HOME}|/opt/aurora-sdk/home|g" \
			-e "s|${ws_mp}|/Opt/aurora-sdk/workspace|g" \
			-e "s|${hm_mp}|/Opt/aurora-sdk/home|g" \
			"${f}" || die
	done < <(grep -rIlZ -e "${INSTALL_DIR}" -e "${FAKE_HOME}" \
		-e "${ws_mp}" -e "${hm_mp}" "${ED}/opt/aurora-sdk" 2>/dev/null)

	rm -f "${ED}"/opt/aurora-sdk/MaintenanceTool* || die
	fowners -R root:root /opt/aurora-sdk

	local icon
	icon=$(find "${ED}/opt/aurora-sdk/share/icons" -type f -iname '*.png' 2>/dev/null | head -n1)
	[[ -n ${icon} ]] && newicon "${icon}" aurora-ide.png

	make_wrapper aurora-ide "/opt/aurora-sdk/bin/qtcreator.sh -name ${CONFIG_VARIANT}-qtcreator"
	make_wrapper sfdk /opt/aurora-sdk/bin/sfdk
	make_wrapper mb2 '/opt/aurora-sdk/bin/sfdk engine exec mb2'
	make_desktop_entry aurora-ide "Aurora IDE (${PV})" aurora-ide "Development;IDE;"

	sed -e "s|@PV@|${PV}|g" "${FILESDIR}/provision-docker-engine.sh" > "${T}/provision-docker-engine.sh" || die
	exeinto /opt/aurora-sdk
	doexe "${T}/provision-docker-engine.sh"
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Base SDK installed to /opt/aurora-sdk (build engine image not yet provisioned)."
	elog "1) Ownership:  chown -R <username>:users /opt/aurora-sdk"
	elog "2) Docker: add user to 'docker' group, relogin, start the daemon:"
	elog "     systemctl enable --now docker   (or OpenRC: rc-update add docker default && rc-service docker start)"
	elog "3) Provision the Docker build engine:"
	elog "     /opt/aurora-sdk/provision-docker-engine.sh"
	elog "   Uses ${MY_DOCKER_ARCHIVE} from your distfiles by default."
}
