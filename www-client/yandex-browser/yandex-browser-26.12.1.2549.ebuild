EAPI=8

CHROMIUM_LANGS="cs de en-US es fr it ja kk pt-BR pt-PT ru tr uk uz zh-CN zh-TW"
inherit chromium-2 desktop systemd unpacker xdg

MY_PV="${PV}-1"
DESCRIPTION="Yandex Browser"
HOMEPAGE="https://yandex.ru"
SRC_URI="https://repo.yandex.ru/yandex-browser/deb/pool/main/y/yandex-browser-stable/yandex-browser-stable_${MY_PV}_amd64.deb"

LICENSE="Yandex-EULA"
SLOT="0"
KEYWORDS="-* ~amd64"
IUSE="+autoupdate wayland"
RESTRICT="bindist mirror strip"

RDEPEND="
	app-accessibility/at-spi2-core:2
	dev-libs/expat
	dev-libs/glib:2
	dev-libs/nspr
	dev-libs/nss
	media-libs/alsa-lib
	media-libs/fontconfig
	media-libs/freetype
	media-libs/mesa
	net-print/cups
	sys-apps/dbus
	sys-libs/glibc
	x11-libs/cairo
	x11-libs/gdk-pixbuf:2
	x11-libs/gtk+:3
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
	autoupdate? ( net-misc/curl )
	sys-fs/squashfs-tools[lzma]
"

S="${WORKDIR}"
QA_PREBUILT="*"

src_prepare() {
	default
	rm -rf etc usr/share/doc usr/share/menu opt/yandex/browser/cron || die
	pushd opt/yandex/browser/locales > /dev/null || die
	chromium_remove_language_paks
	popd > /dev/null || die
	local s
	for s in 16 24 32 48 64 128 256; do
		newicon -s ${s} "opt/yandex/browser/product_logo_${s}.png" yandex-browser.png
	done
}

src_install() {
	insinto /
	doins -r opt usr

	local bin
	for bin in \
		yandex-browser \
		yandex_browser \
		chrome_crashpad_handler \
		chrome-management-service \
		compiz.sh \
		find_ffmpeg \
		update_codecs \
		user_setup
	do
		fperms 0755 "/opt/yandex/browser/${bin}"
	done

	fperms 4755 /opt/yandex/browser/yandex_browser-sandbox

	dodir /usr/bin
	cat << "WRAP" > "${ED}/usr/bin/yandex-browser" || die
#!/bin/sh
EXTRA_ARGS=""
if [ -n "${WAYLAND_DISPLAY}" ] || [ "${XDG_SESSION_TYPE}" = "wayland" ]; then
	EXTRA_ARGS="--ozone-platform-hint=auto --enable-wayland-ime"
fi
exec /opt/yandex/browser/yandex-browser ${EXTRA_ARGS} "$@"
WRAP
	fperms 0755 /usr/bin/yandex-browser
	dosym yandex-browser /usr/bin/yandex-browser-stable

	if use autoupdate; then
		newbin "${FILESDIR}/update-yandex-browser.sh" update-yandex-browser
		cat << "SVC" > "${T}/update-yandex-browser.service" || die
[Unit]
Description=Check and update Yandex Browser ebuild in brooklyn overlay
After=network-online.target
Wants=network-online.target

[Service]
Type=oneshot
ExecStart=/usr/bin/update-yandex-browser
SVC

		cat << "TMR" > "${T}/update-yandex-browser.timer" || die
[Unit]
Description=Daily check for Yandex Browser updates

[Timer]
OnCalendar=daily
Persistent=true
RandomizedDelaySec=15m

[Install]
WantedBy=timers.target
TMR

		systemd_dounit "${T}/update-yandex-browser.service" "${T}/update-yandex-browser.timer"
	fi
}

pkg_postinst() {
	xdg_pkg_postinst
	/opt/yandex/browser/update_codecs /opt/yandex/browser || ewarn "Не удалось автоматически загрузить libffmpeg.so"
}

pkg_prerm() {
	rm -f "${EROOT}/opt/yandex/browser/libffmpeg.so"
}
