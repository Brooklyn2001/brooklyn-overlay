# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Terminal-native AI coding assistant from Xiaomi MiMo (fork of OpenCode)"
HOMEPAGE="https://mimo.xiaomi.com/mimocode https://github.com/XiaomiMiMo/MiMo-Code"
SRC_URI="
	amd64? ( https://github.com/XiaomiMiMo/MiMo-Code/releases/download/v${PV}/mimocode-linux-x64.tar.gz -> ${P}-linux-x64.tar.gz )
"

LICENSE="MIT"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror strip"

RDEPEND="
	sys-libs/glibc
	dev-vcs/git
"

QA_PREBUILT="usr/bin/mimo"
S="${WORKDIR}"

src_install() {
	local exe
	exe="$(find "${S}" -type f -name mimo | head -n1)"
	[[ -n ${exe} ]] || exe="$(find "${S}" -type f -name 'mimo*' ! -name '*.tar.gz' ! -name '*.json' | head -n1)"
	[[ -n ${exe} ]] || die "mimo binary not found in archive"
	newbin "${exe}" mimo
}

pkg_postinst() {
	elog "First run: mimo  (guided provider setup)"
	elog "Config: ~/.config/mimocode/mimocode.jsonc"
	elog "Auth:   ~/.local/share/mimocode/auth.json"
}
