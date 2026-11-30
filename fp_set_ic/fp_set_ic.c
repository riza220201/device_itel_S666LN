// SPDX-License-Identifier: GPL-2.0
/*
 * fp_set_ic: tell the 6.12 tran_fp_v2 driver which fingerprint IC this RS4 carries, before the
 * Goodix HAL reads /sys/kernel/tran_fp/vendor_name.
 *
 * The 5.10-generation HAL sets the IC name with an 8-byte ioctl (0x4008670d); 6.12's tran_fp_v2
 * takes an 18-byte one, 0x4012670d = _IOW('g', 13, char[18]), and with ic_name unset its
 * vendor_name stays empty and the HAL dies (SIGSEGV at 0xc0). "GW9578" -> vendor "common_goodix".
 * The same two syscalls as the freestanding binary the hot60gfx rig ran (tools/rival612/src/
 * rs4_tee_sched/fp_set_ic.c in the device-tree project), plus a bounded wait for the node:
 * tran_fp_v2 is a vendor_dlkm module and may still be probing.
 */
#include <fcntl.h>
#include <stdio.h>
#include <sys/ioctl.h>
#include <unistd.h>

#define TRAN_FP_SET_IC 0x4012670dUL

int main(void)
{
	char buf[18] = { 1, 0, 0, 'G', 'W', '9', '5', '7', '8', 0 };
	int fd = -1;

	for (int i = 0; i < 150 && fd < 0; i++) {	/* up to 30 s */
		fd = open("/dev/tran_fp", O_RDWR | O_CLOEXEC);
		if (fd < 0)
			usleep(200 * 1000);
	}
	if (fd < 0) {
		perror("fp_set_ic: /dev/tran_fp");
		return 1;
	}
	if (ioctl(fd, TRAN_FP_SET_IC, buf) < 0) {
		perror("fp_set_ic: ioctl");
		close(fd);
		return 2;
	}
	close(fd);
	return 0;
}
