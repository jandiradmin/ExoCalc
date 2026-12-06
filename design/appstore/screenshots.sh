#!/bin/zsh
# App Store screenshots from a simulator.
# usage: APP=<path to simulator ExoCalc.app> [FS=18] screenshots.sh <udid> <outprefix> <lang> <dateFormat>
# Scenes: scenes-<lang>/*.txt next to this script. iPhone 17 Pro Max: FS=18, iPad Pro 13": FS=26.
set -e
U=$1; OUT=$2; LANG_=$3; DF=$4
SP=${0:A:h}
BID=com.jandiradmin.exocalc
xcrun simctl boot $U 2>/dev/null || true
xcrun simctl bootstatus $U -b >/dev/null
xcrun simctl ui $U appearance dark
xcrun simctl status_bar $U override --time "9:41" --dataNetwork wifi --wifiBars 3 --cellularMode active --cellularBars 4 --batteryState charged --batteryLevel 100
xcrun simctl uninstall $U $BID 2>/dev/null || true
xcrun simctl install $U $APP
xcrun simctl spawn $U defaults write $BID language -string $LANG_
xcrun simctl spawn $U defaults write $BID dateFormat -string $DF
xcrun simctl spawn $U defaults write $BID fontSize -float ${FS:-18}
xcrun simctl spawn $U defaults write $BID icloudSync -bool false
xcrun simctl spawn $U defaults write $BID trimZeros -bool true
xcrun simctl spawn $U defaults write $BID decimals -int 2
xcrun simctl launch $U $BID >/dev/null; sleep 6; xcrun simctl terminate $U $BID || true
D=$(xcrun simctl get_app_container $U $BID data)/Library/Application\ Support/ExoCalc
mkdir -p "$D"
for f in $SP/scenes-$LANG_/*.txt; do
  n=${f:t:r}
  xcrun simctl terminate $U $BID 2>/dev/null || true
  cp $f "$D/sheet.txt"
  xcrun simctl launch $U $BID >/dev/null
  sleep 4
  xcrun simctl io $U screenshot --type=png "${OUT}-$n.png" >/dev/null
  echo "$OUT-$n.png"
done
