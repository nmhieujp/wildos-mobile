# msm8996 kernel family

For the Xiaomi Mi 5 (gemini); see `devices/xiaomi-gemini/`.

Mobian publishes no msm8996 kernel, so neither of the usual routes in
kernel/README.md works. This family follows the gs101 pattern instead:
`kernel.conf` pins the msm8996-mainline tree and postmarketOS's config
for the SoC by SHA-512 (the hashes are postmarketOS's own, from
`linux-postmarketos-qcom-msm8996`'s APKBUILD), and `build.sh` layers
`kernel/wildos-base.config` and `wildos-msm8996.config` on top and
packages the result as `linux-image-…-msm8996-wildos`, plus
`firmware-wildos-msm8996` from the pinned firmware-xiaomi-gemini
tarball and firmware.list.

The tree matters beyond the config: it carries the msm8996 patch stack
that mainline does not have, including the SMBCHG charger driver
(`drivers/power/supply/qcom-smbchg.c`) that the family fragment pins
(`CONFIG_CHARGER_QCOM_SMBCHG=y`). A build against plain mainline —
which is what the port's first validation used — drops that symbol and
cannot charge the phone; see the port workspace's BUILD-LOG.md.

`patches-wildos/` is empty for now: every gemini need found so far is
config or device tree, not a source change.
