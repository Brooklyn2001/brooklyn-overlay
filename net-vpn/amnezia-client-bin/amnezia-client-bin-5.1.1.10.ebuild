# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop systemd xdg

DESCRIPTION="VPN services and protocols that resist DPI detection"
HOMEPAGE="https://amnezia.org"
GITHUB_URL="https://github.com"
SRC_URI="${GITHUB_URL}/amnezia-vpn/amnezia-client/releases/download/${PV}/AmneziaVPN_${PV}_linux_x64.run"
S="${WORKDIR}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="amd64"

RDEPEND="
	dev-libs/glib:2
	dev-libs/nss
	media-libs/fontconfig
	media-libs/freetype
	media-libs/libglvnd
	net-firewall/iptables
	sys-apps/dbus
	x11-libs/libX11
	x11-libs/libxcb
	x11-libs/libxkbcommon[X]
	x11-libs/xcb-util-cursor
	x11-libs/xcb-util-image
	x11-libs/xcb-util-keysyms
	x11-libs/xcb-util-renderutil
	x11-libs/xcb-util-wm
"

BDEPEND="app-arch/7zip"

RESTRICT="bindist mirror strip"
QA_PREBUILT="*"

src_unpack() {
	mkdir -p "${WORKDIR}/ifw" "${WORKDIR}/extracted" "${WORKDIR}/meta" || die

	local offset i=0
	while IFS= read -r offset; do
		((i++))
		tail -c +$((offset + 1)) "${DISTDIR}/${A}" > "${WORKDIR}/part_${i}.7z" || die
		7z x -y "${WORKDIR}/part_${i}.7z" -o"${WORKDIR}/ifw/part_${i}" >/dev/null 2>&1
		rm -f "${WORKDIR}/part_${i}.7z" || die
	done < <(LC_ALL=C grep -abo $'\x37\x7a\xbc\xaf\x27\x1c' "${DISTDIR}/${A}" | cut -d: -f1)

	# Переносим каталоги приложения (bin, lib, plugins, qml, translations)
	local part
	for part in "${WORKDIR}"/ifw/part_*; do
		if [[ -d "${part}/bin" || -d "${part}/lib" || -d "${part}/plugins" || -d "${part}/qml" || -d "${part}/translations" ]]; then
			cp -a "${part}"/* "${WORKDIR}/extracted/" || die
		elif [[ -f "${part}/AmneziaVPN.png" ]]; then
			cp -a "${part}"/* "${WORKDIR}/meta/" || die
		fi
	done

	[[ -z "$(ls -A "${WORKDIR}/extracted")" ]] && die "Failed to extract AmneziaVPN payload from ${A}"
	rm -rf "${WORKDIR}/ifw" || die
}

src_install() {
	insinto /opt/AmneziaVPN
	doins -r "${WORKDIR}/extracted"/*

	# Выставляем права на исполнение для всех бинарников и скриптов в /opt/AmneziaVPN/bin
	find "${ED}/opt/AmneziaVPN/bin" -maxdepth 1 -type f ! -name "*.so*" ! -name "*.dat" ! -name "*.conf" -exec chmod +x {} + || die

	# Симлинк для запуска из терминала
	dosym ../opt/AmneziaVPN/bin/AmneziaVPN /usr/bin/AmneziaVPN

	# Службы OpenRC и systemd
	newinitd "${FILESDIR}/amneziavpn.initd" amneziavpn
	if [[ -f "${WORKDIR}/meta/AmneziaVPN.service" ]]; then
		systemd_dounit "${WORKDIR}/meta/AmneziaVPN.service"
	fi

	# Оригинальная иконка и ярлык в меню приложений
	if [[ -f "${WORKDIR}/meta/AmneziaVPN.png" ]]; then
		newicon "${WORKDIR}/meta/AmneziaVPN.png" amneziavpn.png
	fi
	make_desktop_entry "/opt/AmneziaVPN/bin/AmneziaVPN" "AmneziaVPN" "amneziavpn" "Network;VPN;"
}

pkg_postinst() {
	xdg_pkg_postinst
	elog "Запустите фоновый сервис перед использованием клиента:"
	elog "  OpenRC:  rc-service amneziavpn start && rc-update add amneziavpn default"
	elog "  systemd: systemctl enable --now AmneziaVPN"
}
