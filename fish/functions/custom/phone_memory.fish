function phone_memory -d "Apply memory tweaks to the phone (needs Rooted debugging)"

    set -l swappiness 100
    set -l swappiness_default 60
    # lmkd_native device_config flags, as name/value/default triplets
    # (defaults from AOSP lmkd.cpp, used when the flag is unset)
    set -l lmkd_flags \
        psi_partial_stall_ms 300 70 \
        lowmem_min_oom_score 925 701

    if not adb -d get-state >/dev/null 2>&1
        echo "No phone connected over USB" >&2
        return 1
    end

    # restarts adbd as root
    adb -d root >/dev/null
    sleep 2
    adb -d wait-for-device
    if test (adb -d shell id -u) != 0
        echo "adb root failed: enable Settings > System > Developer options > Rooted debugging" >&2
        return 1
    end

    # lost on every reboot
    set -l before (adb -d shell cat /proc/sys/vm/swappiness)
    adb -d shell "echo $swappiness > /proc/sys/vm/swappiness"
    echo "swappiness (until reboot, default $swappiness_default): $before -> "(adb -d shell cat /proc/sys/vm/swappiness)

    # persistent (survive reboots and updates, lost on wipe or Rescue Party), lmkd reloads them by itself
    for i in (seq 1 3 (count $lmkd_flags))
        set -l name $lmkd_flags[$i]
        set -l value $lmkd_flags[(math $i + 1)]
        set -l default $lmkd_flags[(math $i + 2)]
        set -l before (adb -d shell device_config get lmkd_native $name)
        if test "$before" != $value
            adb -d shell device_config put lmkd_native $name $value
        end
        echo "$name (permanent, default $default): $before -> "(adb -d shell device_config get lmkd_native $name)
    end

    adb -d unroot >/dev/null
    echo "Done, Rooted debugging can be disabled"

end
