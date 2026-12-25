#!/bin/bash
# the GTK program with loader, GTK 4.20 and Mesa of Ubuntu 25.10, unpacked in $R/questing
q=$R/questing/usr
export VK_ICD_FILENAMES=$q/share/vulkan/icd.d/lvp_icd.json; [ -e $VK_ICD_FILENAMES ] || VK_ICD_FILENAMES=$(ls $q/share/vulkan/icd.d/lvp_icd*.json | head -1)
exec ${VG:-} $q/lib/x86_64-linux-gnu/ld-linux-x86-64.so.2 --library-path $q/lib/x86_64-linux-gnu $NB/out/gtk/native-baseline-gtk "$@"
