# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit go-module git-r3

DESCRIPTION="Read-only Gentoo installation and stage archive planner"
HOMEPAGE="https://github.com/airencracken/awaken"
EGIT_REPO_URI="https://github.com/airencracken/awaken.git"
EGIT_BRANCH="master"

LICENSE="GPL-3 BSD BSD-2 MIT"
SLOT="0"
IUSE="+static test tui"
RESTRICT="!test? ( test )"

RDEPEND="app-arch/xz-utils app-arch/zstd"
BDEPEND="
	>=dev-lang/go-1.26
	sys-apps/file
"

src_unpack() {
	git-r3_src_unpack
	go-module_live_vendor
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
