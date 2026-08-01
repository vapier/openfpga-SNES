#!/bin/bash
set -e
cd /usr/local/src/analogue/snes

is_0_4_4() {
	[[ -e src/fpga/output_files/ap_core.rbf ]]
}

git_reset() {
	if is_0_4_4 ; then
		git checkout -q -f src/fpga/apf/build_id.mif src/fpga/ap_core.qsf
	else
		git checkout -q -f projects/snes_pocket.qsf
	fi
}

main() {
	set -x -o pipefail

	git_reset
	find -uid 0 -exec sudo chown vapier:vapier {} +
	rm -rf \
		projects/output_files/ \
		src/fpga/output_files/ \
		/mnt/chromeos/MyFiles/Downloads/{agg23,vapier}.SNES

	docker run --rm -v .:/build raetro/quartus:21.1 quartus_sh -t generate.tcl ntsc \
		|& ts -s \
		|& grep --color=always -E \
			-e '.*Error.*' \
			-e '.* ([1-9]|[0-9]{2,}+) error.*' \
			-e ^

	if is_0_4_4 ; then
		../pocketpublish/reverse.py src/fpga/output_files/ap_core.rbf snes_main.rev
		cp snes_main.rev /mnt/chromeos/MyFiles/Downloads/
	else
		../pocketpublish/reverse.py \
			projects/output_files/snes_pocket.rbf \
			pkg/pocket/Cores/agg23.SNES/snes_main.rev
		rsync -av pkg/pocket/Cores/agg23.SNES/ /mnt/chromeos/MyFiles/Downloads/vapier.SNES/
	fi

	git_reset
	find -uid 0 -exec sudo chown vapier:vapier {} +
}
main "$@"
