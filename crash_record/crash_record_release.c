/*
 * Copyright (C) 2026 The LineageOS Project
 *
 * SPDX-License-Identifier: Apache-2.0
 *
 * After a kernel crash LK saves the crash (ramoops and its own state) to the expdb partition and copies it back
 * into ramoops on every following boot, where /sys/fs/pstore and Android's dropbox pick it up. While expdb holds
 * a record LK refuses to save a newer one ("kedump: skip due to expdb has data"). Stock's aee_aedv erases the
 * record once it is read; this ROM has no aee_aedv, so one old crash blocked all later ones.
 *
 * Runs once per completed boot (init.rs4-612.rc). LK's test for a record is 0xaee0dead in the first word: only
 * then is the 8 KiB header zeroed. LK's own logs at the end of the partition stay.
 */

#include <errno.h>
#include <fcntl.h>
#include <stdint.h>
#include <string.h>
#include <unistd.h>

#include <log/log.h>

#undef LOG_TAG
#define LOG_TAG "crash_record"

#define RECORD_MAGIC 0xaee0deadu

int main(int argc, char** argv) {
    static const uint8_t zero[8192];
    const char* dev = argc > 1 ? argv[1] : "/dev/block/by-name/expdb";
    uint32_t magic = 0;

    int fd = open(dev, O_RDWR | O_CLOEXEC);
    if (fd < 0) {
        ALOGE("%s: %s", dev, strerror(errno));
        return 1;
    }
    if (pread(fd, &magic, sizeof(magic), 0) != (ssize_t)sizeof(magic)) {
        ALOGE("%s: cannot read the header: %s", dev, strerror(errno));
        return 1;
    }
    if (magic != RECORD_MAGIC) {
        ALOGI("no saved kernel crash");
        return 0;
    }
    if (pwrite(fd, zero, sizeof(zero), 0) != (ssize_t)sizeof(zero) || fsync(fd) != 0) {
        ALOGE("%s: cannot release the saved kernel crash: %s", dev, strerror(errno));
        return 1;
    }
    ALOGI("saved kernel crash released, LK can save the next one");
    return 0;
}
