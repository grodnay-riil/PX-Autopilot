############################################################################
# POSIX-only extras under ROMFS/px4fmu_common/extras
#
# List files you want packaged into the ROMFS extras. They will be staged
# into /etc/extras for linux_generic and SITL targets.
############################################################################

px4_add_romfs_files(
     sbg_settings.json
#     my_config.yaml
)
