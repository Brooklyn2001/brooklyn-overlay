# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit unpacker xdg

DESCRIPTION="Контур.Толк — видеоконференции и корпоративные звонки"
HOMEPAGE="https://ktalk.ru"
SRC_URI="https://st.ktalk.host/ktalk-app/linux/ktalk${PV}amd64.deb -> ${P}.deb"

S="${WORKDIR}"

LICENSE="ISC"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	app-crypt/libsecret
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/libglvnd
	net-dns/avahi
	net-print/cups
	sys-apps/dbus
	sys-apps/util-linux
	sys-libs/libcap
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X]
	x11-libs/libnotify
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libXScrnSaver
	x11-libs/libXtst
	x11-libs/libdrm
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/libxshmfence
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="*"

src_unpack() {
	:
}

src_install() {
	dodir /
	cd "${ED}" || die
	unpacker ${A}

	[[ -d usr/share/doc/${PN} ]] && mv usr/share/doc/${PN} usr/share/doc/${PF}
	rm -rf etc/cron.daily usr/share/lintian etc/apparmor.d

	# deb кладёт сжатый changelog — portage сожмёт сам
	[[ -f usr/share/doc/${PF}/changelog.gz ]] && gunzip usr/share/doc/${PF}/changelog.gz

	# deb ставит world-writable биты — снимаем o+w со всех файлов/каталогов
	find "${ED}" -perm /002 -exec chmod o-w {} + || die

	# postinst deb делает symlink сам; при репаке — сами
	rm -f "${ED}"/usr/bin/ktalk
	dosym "/opt/Толк/ktalk" /usr/bin/ktalk

	# Electron sandbox
	fperms 4755 "/opt/Толк/chrome-sandbox"

	sed -i 's/Application;//g' "${ED}"/usr/share/applications/*.desktop 2>/dev/null || true
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Запуск: ktalk"
	elog "Для шаринга экрана в Wayland: sys-apps/xdg-desktop-portal + kde-plasma/xdg-desktop-portal-kde"
}
