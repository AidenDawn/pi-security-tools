#!/bin/bash -e

if [ ! -d "${ROOTFS_DIR}" ] || [ -f "${STAGE_WORK_DIR}/prerun.lock" ]; then
	copy_previous
fi
