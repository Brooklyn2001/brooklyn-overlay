# Copyright 1999-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit cmake desktop git-r3

DESCRIPTION="Cross-platform text editor written in C++ (Notepad++ alternative)"
HOMEPAGE="https://github.com/Brooklyn2001/notepad--"
EGIT_REPO_URI="https://github.com/Brooklyn2001/notepad--"
# Если основная ветка называется не по умолчанию (например, master или qt6), раскомментируйте:
# EGIT_BRANCH="master"

LICENSE="GPL-3+"
SLOT="0"

RDEPEND="
	dev-qt/qtbase:6[concurrent,gui,network,widgets]
"
DEPEND="${RDEPEND}"
BDEPEND="
	dev-qt/qttools:6[linguist]
"

src_install() {
	cmake_src_install

	local desktop_file
	for desktop_file in "${S}"/*.desktop "${S}"/src/*.desktop; do
		if [[ -f "${desktop_file}" ]]; then
			domenu "${desktop_file}"
			break
		fi
	done

	local icon_file
	for icon_file in "${S}"/png/ndd.png "${S}"/png/notepad--.png "${S}"/src/Resources/img/ndd.png; do
		if [[ -f "${icon_file}" ]]; then
			newicon -s 256 "${icon_file}" "${PN}.png"
			break
		fi
	done
}
