## Over-saturated / washed-out colors on battery (AMD ABM)

`Machine`: ASUS TUF A14 (FA401WV)

`OS`: Fedora 44, Hyprland, kernel 7.3.11

`Status`: fixed live; kernel argument added 2026-12-28, still to be verified after a reboot

### Symptom

Colors shift and look over-saturated on battery, similar to Intel's display power saving.

### Cause

AMD ABM (Vari-Bright) lowers the backlight and boosts pixel values to compensate.
`tuned` / `tuned-ppd` set its level (0-4) from the active profile:

| tuned profile            | `panel_power_savings` |
|--------------------------|-----------------------|
| `balanced`               | 0                     |
| `throughput-performance` | 0                     |
| `balanced-battery`       | 1                     |
| `powersave`              | 3                     |

Not caused by the BIOS 324 update: `/var/log/tuned/` shows levels 1 and 3 already applied on BIOS 319.

### Check

```bash
cat /sys/class/drm/card*-eDP-*/amdgpu/panel_power_savings
tuned-adm active
grep -h 'panel_power_savings' /var/log/tuned/tuned.log*
```

### Temporary fix

```bash
echo 0 | sudo tee /sys/class/drm/card1-eDP-1/amdgpu/panel_power_savings
```

Hyprland did not show the change until it was forced to redraw.
A profile change or reboot undoes it.

### Permanent fix

```bash
sudo grubby --update-kernel=ALL --args="amdgpu.abmlevel=0"
```

After a reboot:

```bash
grep -o 'amdgpu.abmlevel=0' /proc/cmdline                  # prints the argument
ls /sys/class/drm/card*-eDP-*/amdgpu/panel_power_savings   # should not exist
```

Trade-off: no ABM battery saving on any profile (amount not measured).

### Undo

```bash
sudo grubby --update-kernel=ALL --remove-args="amdgpu.abmlevel"
```

### References

- https://github.com/redhat-performance/tuned/pull/601
- https://github.com/redhat-performance/tuned/issues/699
