# Copyright 2024-2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit desktop

DESCRIPTION="Professional XML Editor and XSD/DTD schema designer"
HOMEPAGE="https://www.oxygenxml.com/"

# Оператор '->' сохраняет скачанный файл как oxygen-29.0.tar.gz в distfiles
SRC_URI="https://mirror.oxygenxml.com/InstData/Editor/All/oxygen.tar.gz -> oxygen-${PV}.tar.gz"

LICENSE="oxygenxml"
SLOT="0"
KEYWORDS="amd64"
IUSE=""

# Используем системную Java (требуется 17 или новее)
RDEPEND=">=virtual/jre-17"

S="${WORKDIR}/oxygen"

src_install() {
    # Устанавливаем все файлы в /opt/oxygen
    insinto /opt/oxygen
    doins -r *

    # Делаем основной скрипт запуска исполняемым
    fperms +x /opt/oxygen/oxygen.sh

    # Устанавливаем wrapper-скрипт в /usr/bin
    dobin "${FILESDIR}/oxygen"

    # Явно устанавливаем иконку из архива под стандартным именем
    newicon "${S}/Oxygen128.png" oxygenxml.png

    # Создаем Desktop-файл для KDE Plasma 6
    # Указываем имя иконки с расширением, чтобы KDE точно её нашла
    make_desktop_entry "oxygen" "Oxygen XML Editor" "oxygenxml.png" "Development;IDE;Java;"
}