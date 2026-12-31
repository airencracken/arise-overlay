# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

inherit shell-completion go-module git-r3

DESCRIPTION="Kernel configuration, boot, and recovery tools for Gentoo"
HOMEPAGE="https://github.com/airencracken/maize"
EGIT_REPO_URI="https://github.com/airencracken/maize.git"
EGIT_BRANCH="master"

LICENSE="GPL-3 BSD BSD-2 MIT"
SLOT="0"
IUSE="+static test tui"
RESTRICT="!test? ( test )"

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
		-buildvcs=false -trimpath "${tags[@]}" -o maize ./cmd/maize

	linkage=$(LC_ALL=C file maize) || die "Cannot check maize linkage"
	if use static; then
		[[ ${linkage} == *"statically linked"* ]] || die "Expected static maize, got ${linkage}"
	else
		[[ ${linkage} == *"pie executable"* ]] || die "Expected PIE maize, got ${linkage}"
	fi
}

src_test() {
	local -a tags=()
	use tui && tags+=( -tags=tui )
	CGO_ENABLED=0 GOPROXY=off ego test -mod=vendor "${tags[@]}" ./...
}

src_install() {
	dobin maize
	doman docs/maize.1
	newbashcomp completions/maize.bash maize
	dodoc README.md LICENSE
}
