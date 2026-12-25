# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

PYTHON_COMPAT=( python3_{12..15} )
DISTUTILS_USE_PEP517=no
inherit distutils-r1 pypi systemd

DESCRIPTION="Prebuilt web frontend for the ESPHome Device Builder Dashboard"
HOMEPAGE="
	https://pypi.org
	https://github.com
"
SRC_URI="$(pypi_wheel_url)"
S="${WORKDIR}"

LICENSE="Apache-2.0"
SLOT="0"
KEYWORDS="~amd64 ~arm64"
IUSE="+systemd"

RDEPEND="acct-user/esphome"

src_unpack() {
	cp "${DISTDIR}/${A}" "${WORKDIR}/" || die
}

python_install() {
	distutils_wheel_install "${BUILD_DIR}/install" "${WORKDIR}/${A}"
	python_domodule "${BUILD_DIR}/install/usr/lib/${EPYTHON}/site-packages"/*
}

src_install() {
	distutils-r1_src_install

	if use systemd && [[ -f "${FILESDIR}/${PN}.service" ]]; then
		systemd_dounit "${FILESDIR}/${PN}.service"
	fi
}
