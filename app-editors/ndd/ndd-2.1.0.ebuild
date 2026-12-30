# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake git-r3

DESCRIPTION="Cross-platform text editor written in C++ (Notepad++ alternative)"
HOMEPAGE="https://github.com/Brooklyn2001/notepad--"
EGIT_REPO_URI="https://github.com/Brooklyn2001/notepad--"
EGIT_BRANCH="master"
# Фиксируем релиз: тег v2.1.0 — Qt6-only без Core5Compat + бэкпорт QScintilla 2.14.1
EGIT_COMMIT="v2.1.0"

LICENSE="GPL-3+"
SLOT="0"
KEYWORDS="amd64"

# PrintSupport входит в qtbase (отдельного USE-флага нет);
# sql+sqlite — драйвер QSQLITE для плагина ndd-edi;
# icu — QStringDecoder/QStringEncoder для произвольных кодировок (CP1251/KOI8-R/GBK/…).
RDEPEND="
	dev-qt/qtbase:6[X,concurrent,gui,icu,network,sql,sqlite,widgets,xml]
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
"

src_configure() {
	local mycmakeargs=(
		-DQT_VERSION_MAJOR=6
		-DPLUGIN_EN=OFF
	)
	cmake_src_configure
}

src_install() {
	# Ставит бинарник в /usr/bin, desktop-файл, иконки и metainfo
	# (install(DIRECTORY src/linux/usr ...) в CMakeLists).
	cmake_src_install

	# Плагины cmake-install не ставит, а приложение ищет их в <appDir>/plugin,
	# где appDir = /usr/bin. Копируем .so вручную.
	exeinto /usr/bin/plugin
	doexe "${BUILD_DIR}"/bin/plugin/*.so

	# ndd-edi: справочник NppEdiAnalyzer.db хранится в исходниках
	# (src/plugin/ndd-edi/) и ставится рядом с плагином. Копия в files/ оверлея
	# имеет приоритет — можно подложить свою версию базы.
	insinto /usr/bin/plugin
	if [[ -f "${FILESDIR}"/NppEdiAnalyzer.db ]]; then
		doins "${FILESDIR}"/NppEdiAnalyzer.db
	elif [[ -f "${S}"/src/plugin/ndd-edi/NppEdiAnalyzer.db ]]; then
		doins "${S}"/src/plugin/ndd-edi/NppEdiAnalyzer.db
	else
		ewarn "NppEdiAnalyzer.db не найден — плагин ndd-edi будет работать без справочника EDI"
	fi
}