# OMEN 16-ap0xxx internal mic fix

Enables the internal digital microphone on the HP OMEN Gaming Laptop 16-ap0xxx
(mainboard `8E35`) on Linux. Packaged as a DKMS module so it rebuilds itself on
every kernel upgrade.

## The problem

The laptop's AMD ACP6x audio coprocessor (PCI `1022:15e2`, revision `0x62` / RPL)
is claimed by `snd_rpl_pci_acp6x`, which does not expose the DMIC, so no internal
mic appears.

## The fix

Two small patches to the in-kernel `sound/soc/amd/yc` driver (see
`patches/0001-omen-16-ap0xxx-internal-dmic.patch`):

1. `pci-acp6x.c`: accept revision `0x62` and handle its reversed pin config.
2. `acp6x-mach.c`: add a DMI quirk for board `8E35`.

Plus a `modprobe.d` rule that stops `snd_rpl_pci_acp6x` from claiming the device,
so the patched `snd_pci_acp6x` binds instead.

## Requirements

- An AMD-based OMEN 16-ap0xxx (board `8E35`). Check with `sudo dmidecode -s baseboard-product-name`.
- `dkms` and the kernel headers for your running kernel (`linux-headers-$(uname -r)`).

## Install

```sh
sudo ./install.sh
# reboot
./test-mic.sh
```

## Uninstall

```sh
sudo ./uninstall.sh
# reboot
```

## Other boards

Different OMEN/HP models report a different `baseboard-product-name`. If yours is
not `8E35`, add your board string to the DMI table in `src/acp6x-mach.c` and to
the patch, then reinstall. Contributions of working board names welcome.

## Upstreaming

The `8E35` DMI quirk is the kind of change the kernel ALSA/AMD maintainers accept
upstream. The patch in `patches/` is formatted for that. Not yet submitted.

## License

GPL-2.0+, matching the Linux kernel sources these files derive from.
