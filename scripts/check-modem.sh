#!/bin/sh
# Collect SDX75 modem diagnostics. Run this on the board (OpenWrt).
#
# Usage: ./check-modem.sh

echo "===== PCI devices ====="
if command -v lspci >/dev/null 2>&1; then
	lspci -nn 2>/dev/null | grep -i -E "17cb|qualcomm" || echo "No Qualcomm PCI device found"
else
	echo "lspci not installed (opkg install pciutils)"
fi

echo
echo "===== MHI devices ====="
ls /sys/bus/mhi/devices/ 2>/dev/null || echo "No MHI devices"
ls /dev/mhi* 2>/dev/null || true

echo
echo "===== Kernel log (mhi/pcie/sdx75) ====="
dmesg 2>/dev/null | grep -i -E "mhi|sdx75|17cb" | tail -n 30 || echo "No matching kernel messages"

echo
echo "===== ModemManager modems ====="
if command -v mmcli >/dev/null 2>&1; then
	mmcli -L 2>&1 || true
	for m in $(mmcli -L 2>/dev/null | grep -o "/Modem/[0-9]*" | grep -o "[0-9]*$"); do
		echo
		echo "----- Modem ${m} -----"
		mmcli -m "${m}" 2>&1 | head -n 45
	done
else
	echo "mmcli not installed (opkg install modemmanager)"
fi

echo
echo "===== U-Boot slot overlay ====="
if command -v fw_printenv >/dev/null 2>&1; then
	fw_printenv bootconf_extra 2>/dev/null || echo "bootconf_extra not readable"
else
	echo "fw_printenv not installed (opkg install uboot-envtools)"
fi

echo
echo "===== Network interfaces ====="
ip -brief addr 2>/dev/null || ifconfig -a 2>/dev/null || true

echo
echo "===== Recent modem-related syslog ====="
logread 2>/dev/null | grep -i -E "modemmanager|mhi|wwan|qmi" | tail -n 40 || true
