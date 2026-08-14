#!/bin/sh

USB_DEFAULT_POWER="2500000"

usage() {
  cat <<EOF
  Usage: $0 <PORT>

  PORT:
    pd: USB PD power adapter or Hub.
    bc1.2: BC1.2 DCP or CDP.
    dcp: BC1.2 power adapter (Dedicated Charging Port)
    cdp: BC1.2 hub (Charging Downstream Port)
    sdp: USB 2.0 or USB 3.0 hub or host (Standard Downstream Port)
    status: Check USB power source type and its capability
EOF
}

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

get_usb_power() {
  for zone in /sys/class/thermal/thermal_zone*; do
    if [ -f "${zone}/type" -a -f "${zone}/temp" ]; then
       local type=$(cat "${zone}/type")
       local temp=$(cat "${zone}/temp")
       if [ "${type}" = "usb_power_vthermal" ]; then
         echo "${temp}" | sed "s/^-//"
         return
       fi
    fi
  done
  echo "unknown"
}

get_pd_current() {
  local current_now="/sys/class/typec/port0/device/power_supply/tcpm-source-psy-4-004e/current_now"
  if [ -f "${current_now}" ]; then
    local curr=$(cat "${current_now}")
    echo "${curr}"
    return
  fi
  echo "unknown"
}

get_power_operation_mode() {
  local port="/sys/class/typec/port0/"
  if [ -f "${port}/power_operation_mode" ]; then
    local mode=$(cat "${port}/power_operation_mode")
    echo "${mode}"
    return
  fi
  echo "unknown"
}

check_usb_pd() {
  local mode=$(get_power_operation_mode)
  if [ ${mode} != "default" ]; then
    return 0
  fi
  return 1
}

check_usb_bc12() {
  local not_usb_pd=$(check_usb_pd; echo $?)
  local power=$(get_usb_power)
  if [ ${not_usb_pd} == 1 ] && [ ${power} != ${USB_DEFAULT_POWER} ]; then
    return 0
  fi
  return 1
}

check_usb_sdp() {
  local not_usb_pd=$(check_usb_pd; echo $?)
  local power=$(get_usb_power)
  if [ ${not_usb_pd} == 1 ] && [ ${power} == ${USB_DEFAULT_POWER} ]; then
    return 0
  fi
  return 1
}

check_usb_status() {
  local power=$(get_usb_power)
  echo "USB power is ${power} uW"

  check_usb_pd
  if [ "$?" -eq 0 ]; then
      local current=$(get_pd_current)
      echo "PD current negotiated is ${current} uA"

      echo "USB power source is PD"
      if [ "${power}" -le "${USB_DEFAULT_POWER}" ]; then
        echo "USB power=${power} is too small!"
        return 1
      fi
      return 0
  fi

  check_usb_bc12
  if [ "$?" -eq 0 ]; then
      echo "USB power source is BC1.2"
      return 0
  fi

  check_usb_sdp
  if [ "$?" -eq 0 ]; then
      echo "USB power source is SDP"
      return 0
  fi

  return 1
}

main() {
  if [ "$#" -eq 0 ]; then
    usage
    exit 1
  fi

  local peer="${1:-}"
  case "${peer}" in
    pd):
      check_usb_pd
      log_pass_fail "$?"
      ;;
    bc1.2|dcp|cdp):
      check_usb_bc12
      log_pass_fail "$?"
      ;;
    sdp)
      check_usb_sdp
      log_pass_fail "$?"
      ;;
    status)
      check_usb_status
      log_pass_fail "$?"
      ;;
    *)
      echo "Invalid argument: \"${peer}\""
      log_fail
      usage
      ;;
  esac
}

main "$@"
