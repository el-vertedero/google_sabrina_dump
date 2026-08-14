#!/bin/sh

# x*10 % of device life time. Ex. 1 is 0~10%.
EMMC_LIFETIME=10

log_pass() {
  echo "PASS"
  return 0
}

log_fail() {
  echo "FAIL"
  return 1
}

log_pass_fail() {
  if [ "$1" -eq 0 ]; then
    log_pass
  else
    log_fail
  fi
}

check_emmc() {
  local device="/sys/devices/platform/ffe07000.emmc/mmc_host/emmc/emmc:0001"
  local list="manfid oemid fwrev hwrev rev life_time"
  local ret_val=0

  for prop in ${list}; do
      local f="${device}/${prop}"
      if [ -f "${f}" ]; then
          local value=$(cat "${f}")
          echo "${prop}: ${value}"

          if [ "${prop}" == "life_time" ]; then
              for hex in ${value}; do
                  local est=$(printf "%d" "${hex}")
                  if [ $est -gt $EMMC_LIFETIME ]; then
                      echo "EMMC estimated life time ${est} is over ${EMMC_LIFETIME}0%!"
                      ret_val=1
                  fi
              done
          fi
      fi
  done
  return ${ret_val}
}

main() {
  check_emmc
  log_pass_fail "$?"
}

main "$@"
