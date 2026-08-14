#!/vendor/bin/sh
if ! applypatch --check EMMC:/dev/block/by-name/recovery$(getprop ro.boot.slot_suffix):25165824:a427120f935ff8ca62d906abde1fd5a7a3122088; then
  applypatch  \
          --patch /vendor/recovery-from-boot.p \
          --source EMMC:/dev/block/by-name/boot$(getprop ro.boot.slot_suffix):16777216:861fde07cca39047b5981acc6d229effa90de7fb \
          --target EMMC:/dev/block/by-name/recovery$(getprop ro.boot.slot_suffix):25165824:a427120f935ff8ca62d906abde1fd5a7a3122088 && \
      log -t recovery "Installing new recovery image: succeeded" || \
      log -t recovery "Installing new recovery image: failed"
else
  log -t recovery "Recovery image already installed"
fi
