#!/bin/sh
# prints the active keyboard layout as EN / RU / UA
case "$(hyprctl -j devices | jq -r '.keyboards[] | select(.main==true) | .active_keymap')" in
  English*)   echo "EN" ;;
  Russian*)   echo "RU" ;;
  Ukrainian*) echo "UA" ;;
  *)          echo "??" ;;
esac
