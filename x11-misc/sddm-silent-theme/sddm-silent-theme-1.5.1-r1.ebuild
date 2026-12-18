# Copyright 2025 Benny Powers
# Distributed under the terms of the GNU General Public License v2

EAPI=8

DESCRIPTION="Customizable SDDM theme with multiple presets"
HOMEPAGE="https://github.com/uiriansan/SilentSDDM"
SRC_URI="https://github.com/uiriansan/SilentSDDM/archive/refs/tags/v${PV}.tar.gz -> ${P}.tar.gz"

S="${WORKDIR}/SilentSDDM-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	>=gui-apps/sddm-0.21.0
	dev-qt/qtsvg:6
	dev-qt/qtvirtualkeyboard:6
	dev-qt/qtmultimedia:6
	media-fonts/noto
"

src_prepare() {
	default

	# Делаем russian.conf активным пресетом по умолчанию
	sed -i 's|^ConfigFile=.*|ConfigFile=configs/russian.conf|' metadata.desktop || die
}


src_install() {
	insinto /usr/share/sddm/themes/silent
	doins -r backgrounds components configs docs fonts icons
	doins Main.qml metadata.desktop qmldir

	# Копируем ваш конфиг из files/ в папку configs темы
	insinto /usr/share/sddm/themes/silent/configs
	doins "${FILESDIR}/russian.conf"

	# Install helper scripts
	exeinto /usr/share/sddm/themes/silent
	doexe change_avatar.sh test.sh
}

pkg_postinst() {
	elog "To activate this theme, add the following to /etc/sddm.conf:"
	elog ""
	elog "[General]"
	elog "InputMethod=qtvirtualkeyboard"
	elog "GreeterEnvironment=QML2_IMPORT_PATH=/usr/share/sddm/themes/silent/components/,QT_IM_MODULE=qtvirtualkeyboard"
	elog ""
	elog "[Theme]"
	elog "Current=silent"
	elog ""
	elog "Test the theme before rebooting with: /usr/share/sddm/themes/silent/test.sh"
	elog "See https://github.com/uiriansan/SilentSDDM/wiki/Customizing for configuration options."
}
