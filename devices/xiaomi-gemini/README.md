# Xiaomi Mi 5 (gemini)

Bring-up scaffold, planned for the port's Stage 1 (PORTING-SPEC.md in the
port workspace). Kernel: our msm8996 kernel (`linux-image-6.19-msm8996-wildos`,
kernel/msm8996). Flashing: fastboot. Nothing in this directory has run on a
phone yet; every value below names its source, and the ones no source covers
are marked TODO for capture from the real unit in Stage 0.

Before the first flash, read docs/device-bringup.md: the Pixel 6 bring-up's
lessons, with what to check on a Qualcomm bootloader.

## The phone

Xiaomi Mi 5 (2016): Snapdragon 820 (MSM8996, 2+2 Kryo cores), 5.15" JDI
1080x1920 panel, Synaptics touchscreen, Adreno 530, QCA6174A Wi-Fi on PCIe,
UFS storage. 3 GB RAM / 32 or 64 GB storage, or 4 GB / 128 GB (Pro). The
3 GB base model is below every device Wild OS runs on today (6 GB and up);
whether the shell is comfortable there is an open question for the
maintainer (PORTING-SPEC.md D.3).

## Partitions (no slots)

The Mi 5 predates A/B updates: one of everything, no `_a`/`_b`, no dtbo
partition, no vbmeta. Wild OS's update design assumes slots, so this device
builds install-once images until the strategy in device.conf
(DEVICE_SLOT_BACKEND) is decided.

| Wild OS | Partition | Size | Source |
|---|---|---|---|
| boot image | `boot` | 64 MiB (67108864) | LineageOS msm8996-common |
| recovery (kept: it is the charger, see below) | `recovery` | 64 MiB (67108864) | LineageOS msm8996-common |
| system image | `system` | 3072 MiB (3221225472) | LineageOS msm8996-common |
| not used | `cache` | 384 MiB (402653184) | LineageOS msm8996-common |
| data (LUKS2, the root) | `userdata` | the rest; 58846064640 is LineageOS's build limit for the 64 GB model | LineageOS msm8996-common |

Sources: LineageOS `android_device_xiaomi_msm8996-common`, branch
lineage-18.1, `BoardConfigCommon.mk`: `BOARD_BOOTIMAGE_PARTITION_SIZE :=
67108864`, `BOARD_RECOVERYIMAGE_PARTITION_SIZE := 67108864`,
`BOARD_SYSTEMIMAGE_PARTITION_SIZE := 3221225472`,
`BOARD_CACHEIMAGE_PARTITION_SIZE := 402653184`,
`BOARD_USERDATAIMAGE_PARTITION_SIZE := 58846064640`,
`BOARD_KERNEL_BASE := 0x80000000`, `BOARD_KERNEL_PAGESIZE := 4096`. These
are build sizes, not a dump of a real phone's GPT.

TODO (Stage 0, from the actual unit): `fastboot getvar all` (product,
every `partition-size:*`, unlocked state), and the by-name listing from a
recovery, before anything is written. The same file's
`BOARD_VENDORIMAGE_PARTITION_SIZE` (872415232) does **not** apply to
gemini: the stock Mi 5 has no vendor partition (the common tree serves
newer msm8996 phones that do).

The system image must fit 3221225472 bytes with its hash tree;
tools/wild-release checks it against DEVICE_SYSTEM_SIZE on every build.

## How others use these partitions

- **postmarketOS** (pmaports `device-xiaomi-gemini`, now in
  device/archived): fastboot flashing, boot image header v0 with the DTB
  appended (`deviceinfo`: base 0x80000000, kernel offset 0x8000, ramdisk
  0x01000000, second 0x00f00000, tags 0x100, page size 4096 — device.conf's
  DEVICE_BOOTIMG_ARGS copies these). The kernel goes to `boot`, the root
  image to `userdata` with its own partition table inside.
- **LineageOS**: kernel to `boot`, system to `system`, root on `userdata`
  (ext4/f2fs), recovery kept and used. Its gemini defconfig is the
  reference for what the downstream kernel enables (see "Charging").

## Bootloader notes

- Boot image header v0, gzip kernel with the device tree appended, as
  postmarketOS builds it. ABL picks the tree by `qcom,msm-id` /
  `qcom,board-id`; gemini's mainline DTS carries
  `qcom,msm-id = <246 0x30001>` and `qcom,board-id = <31 0>`.
- There is no dtbo partition and no stock overlay to erase (fajita's
  problem, not this phone's).
- The bootloader appends its own parameters (androidboot.*) after the
  boot image's command line; write-cmdline.sh stays short for the usual
  reason.
- Unlocking is Xiaomi's classic Mi Unlock flow with the 168-hour wait;
  the installer never relocks, here as everywhere (docs/installer.md).
  Stage 0 of the porting spec covers binding, backup and the way back.

## Charging: the recovery is the charger until proven otherwise

On mainline-derived kernels this phone historically could not charge:
postmarketOS charges it by booting a recovery. The msm8996-mainline tree
this port pins carries an SMBCHG driver for the PMI8994 charger block
(CONFIG_CHARGER_QCOM_SMBCHG=y in postmarketOS's config, pinned again in
kernel/msm8996/wildos-msm8996.config), so charging under Wild OS is a
testable question, not a known impossibility — but it is unproven on
gemini, and the fuel gauge (battery percentage) is a separate, also
unproven piece. Until Stage 2 tests say otherwise: keep a working
recovery on the phone, treat it as the charger, and do all bench work
tethered. The full research notes are in the port workspace's
BUILD-LOG.md.

## To test on the Mi 5

In Stage order; none of it can be checked in the VM.

1. Stage 0 captures: `fastboot getvar all`, partition backups (persist,
   modemst1/2, fsg), stock fastboot ROM kept aside.
2. First RAM boot (`fastboot boot`, nothing flashed): kernel log on
   screen from the first second, USB serial shell, per
   docs/device-bringup.md. Success is an initramfs shell over USB.
3. The command line ABL passes: `cat /proc/cmdline`.
4. Display/touch/GPU: unlock screen up, brightness (PMI8994 WLED),
   Synaptics input, Adreno 530 with the zap shader from the firmware
   package.
5. Charging: with the SMBCHG driver in the pinned tree, does the battery
   charge under Wild OS, at what rate, and does anything report its
   state? Compare against charge-in-recovery.
6. Wi-Fi association via ath10k/QCA6174A; USB networking and SSH as the
   daily channel.
7. NBD for streamed updates: `modprobe nbd && ls /dev/nbd0` (the kernel
   needs CONFIG_BLK_DEV_NBD=m, kernel/wildos-base.config).
