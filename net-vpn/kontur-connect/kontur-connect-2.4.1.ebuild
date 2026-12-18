# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit unpacker xdg

DESCRIPTION="VPN-клиент для корпоративной сети Контур с двухфакторной аутентификацией"
HOMEPAGE="https://connect.skbkontur.ru/"
SRC_URI="https://api.kontur.ru/drive/v1/public/${PN}_${PV}_amd64.deb -> ${P}.deb"

S="${WORKDIR}"

LICENSE="all-rights-reserved"
SLOT="0"
KEYWORDS="amd64"
RESTRICT="bindist mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	app-misc/ca-certificates
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/libglvnd
	net-print/cups
	sys-apps/dbus
	app-crypt/tpm2-tools
	sys-fs/fuse:0
	sys-libs/libcap
	sys-libs/zlib
	net-libs/libpcap
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3[X]
	x11-libs/libX11
	x11-libs/libXcomposite
	x11-libs/libXdamage
	x11-libs/libXext
	x11-libs/libXfixes
	x11-libs/libXrandr
	x11-libs/libdrm
	x11-libs/libxcb
	x11-libs/libxkbcommon
	x11-libs/libxshmfence
	x11-libs/pango
	x11-misc/xdg-utils
"

QA_PREBUILT="*"

src_unpack() {
	# распаковываем прямо в ${ED} в src_install, чтобы не копировать 211 МБ дважды
	:
}

src_install() {
	dodir /
	cd "${ED}" || die
	unpacker ${A}

	# документация Debian -> канонический каталог Gentoo
	if [[ -d usr/share/doc/${PN} ]]; then
		mv usr/share/doc/${PN} usr/share/doc/${PF} || die
	fi

	# мусор Debian-пакетов
	rm -rf etc/cron.daily usr/share/lintian

	# setuid-песочница (если есть; для AppImage её нет)
	find "${ED}" -type f -name chrome-sandbox -exec chmod 4755 {} + || die

	# Debian SONAME libpcap.so.0.8 -> gentoo libpcap.so.1
	dosym libpcap.so.1 /usr/$(get_libdir)/libpcap.so.0.8

	# лог-каталог: deb его не создаёт, создаём сами с правами для GUI
	keepdir /var/log/kontur-connect
	fowners root:wheel /var/log/kontur-connect
	fperms 0775 /var/log/kontur-connect

    # deprecated "Application" в Categories
	sed -i 's/Application;//g' "${ED}"/usr/share/applications/*.desktop || die
}

pkg_postinst() {
	xdg_pkg_postinst

	# Лог-каталог мог быть создан демоном от root до/во время установки.
	# Portage не переowner'ит существующие каталоги — приводим права сами.
	local logdir="${EROOT%/}/var/log/kontur-connect"
	if [[ -d ${logdir} ]]; then
		chgrp wheel "${logdir}" || die
		chmod 0775 "${logdir}" || die
	else
		install -d -m 0775 -o root -g wheel "${logdir}" || die
	fi

	elog "Kontur Connect использует FUSE2 и TPM2."
	elog "Убедись, что пользователь имеет доступ к /dev/fuse и /dev/tpm*."
}
