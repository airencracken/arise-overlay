#!/usr/bin/env bash
# Exercise live ebuild phases against committed local sources without installing on the host.
overlay=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd) || exit 1
scratch=$(mktemp -d) || exit 1
cleanup_companion_build() { rm -rf -- "$scratch"; }
trap cleanup_companion_build EXIT
die() { printf 'companion build failed: %s\n' "$*" >&2; exit 1; }
inherit() { :; }
use() { [[ $1 == static && $static == yes || $1 == tui && $tui == yes ]]; }
ego() { go "$@" || die "go $*"; }
dobin() { install -D -m755 "$1" "$image/usr/bin/$1" || die "install $1"; }
dodoc() { local file; for file in "$@"; do [[ -s $file ]] || die "missing $file"; done; }
doman() { dodoc "$@"; }
newbashcomp() { dodoc "$1"; [[ $2 == "$name" ]] || die "completion name"; }

export GOWORK=off
for name in awaken maize; do
	if [[ $name == awaken ]]; then source_dir=$AWAKEN_SOURCE_DIR; else source_dir=$MAIZE_SOURCE_DIR; fi
	[[ -d $source_dir ]] || die "set AWAKEN_SOURCE_DIR and MAIZE_SOURCE_DIR to local checkouts"
	src="$scratch/$name"
	mkdir "$src" || die "create $src"
	git -C "$source_dir" archive -o "$src/source.tar" HEAD || die "archive $source_dir"
	tar -C "$src" -xf "$src/source.tar" || die "unpack $name"
	(
		cd "$src" || die "enter $src"
		source "$overlay/sys-apps/$name/$name-9999.ebuild" || die "load $name"
		ego mod vendor
		for static in yes no; do
			for tui in no yes; do
				printf '%s static=%s tui=%s\n' "$name" "$static" "$tui"
				image="$scratch/image-$name-$static-$tui"
				src_compile || die "compile $name"
				src_test || die "test $name"
				src_install || die "install $name"
				binary="$image/usr/bin/$name"
				"$binary" --help > /dev/null || die "launch $name"
				go version -m "$binary" > "$scratch/info" || die "inspect $name"
				if grep -Fq 'charm.land/bubbletea' "$scratch/info"; then
					[[ $tui == yes ]] || die "unrequested TUI"
				else
					[[ $tui == no ]] || die "missing TUI"
				fi
				readelf -l "$binary" > "$scratch/elf" || die "inspect ELF"
				if grep -q INTERP "$scratch/elf"; then
					[[ $static == no ]] || die "static build needs a loader"
				else
					[[ $static == yes ]] || die "expected a loader in PIE mode"
				fi
			done
		done
	) || die "$name"
done
