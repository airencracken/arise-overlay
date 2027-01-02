# Copyright 2026-2027 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module

DESCRIPTION="Read-only Gentoo installation and stage archive planner"
HOMEPAGE="https://github.com/airencracken/awaken"
MY_COMMIT="5e8dd8febeccfa84a65c23621134ade8c5231d83"
SRC_URI="
	https://github.com/airencracken/awaken/archive/${MY_COMMIT}.tar.gz -> ${P}.tar.gz
	https://github.com/airencracken/awaken/releases/download/v${PV}/${P}-vendor.tar.xz
"
S="${WORKDIR}/${PN}-${MY_COMMIT}"

LICENSE="GPL-3 BSD BSD-2 MIT"
SLOT="0"
KEYWORDS="~amd64"
IUSE="+static test tui"
RESTRICT="!test? ( test )"

RDEPEND="app-arch/xz-utils app-arch/zstd"
BDEPEND="
	>=dev-lang/go-1.26
	sys-apps/file
"

src_unpack() {
	default
	[[ -d ${WORKDIR}/vendor && ! -e ${S}/vendor ]] || die "Expected a separate vendor tree"
	mv "${WORKDIR}/vendor" "${S}/vendor" || die "Cannot install vendor tree"
}

src_compile() {
	local mode=pie linkage
	local -a tags=()
	use static && mode=exe
	use tui && tags+=( -tags=tui )

	CGO_ENABLED=0 GOPROXY=off ego build -mod=vendor -buildmode="${mode}" \
		-buildvcs=false -trimpath "${tags[@]}" -o awaken ./cmd/awaken

	linkage=$(LC_ALL=C file awaken) || die "Cannot check awaken linkage"
	if use static; then
		[[ ${linkage} == *"statically linked"* ]] || die "Expected static awaken, got ${linkage}"
	else
		[[ ${linkage} == *"pie executable"* ]] || die "Expected PIE awaken, got ${linkage}"
	fi
}

src_test() {
	local -a tags=()
	use tui && tags+=( -tags=tui )
	CGO_ENABLED=0 GOPROXY=off ego test -mod=vendor "${tags[@]}" ./...
}

src_install() {
	dobin awaken
	dodoc README.md LICENSE
}
