# Coming from the original software

The [original RadioBerry software](https://github.com/pa3gsb/Radioberry-2.x)
uses the same names as this one
(`radioberry.ko`, `radioberry.dtbo`, `/dev/radioberry`,
`radioberry.service`), so the two cannot share a Pi. A Pi that has had
both ends up with no `/dev/radioberry`, or with the original daemon
running against this driver.

`rbprobe` (its `software.original` blocker) and the package install
report each of the original's files they find; neither removes anything.
Remove them before installing this software, or after:

```
sudo systemctl disable --now radioberry
sudo rm -f /etc/systemd/system/radioberry.service /etc/init.d/radioberryd \
    /usr/local/bin/radioberry /usr/local/include/radioberry_ioctl.h
sudo rm -f /lib/modules/*/kernel/drivers/sdr/radioberry.ko
sudo depmod
sudo systemctl daemon-reload
```

Its SoapySDR module, if installed, claims `driver=radioberry` as
`soapysdr-module-radioberry` does; remove it (`rbprobe` reports it):

```
sudo rm -f /usr/local/lib/SoapySDR/modules*/libSoapyRadioberrySDR.so \
    /usr/local/lib/*/SoapySDR/modules*/libSoapyRadioberrySDR.so
```

Its overlay (`/boot/firmware/overlays/radioberry.dtbo`) is replaced when
this software is installed. Its gateware, `/lib/firmware/radioberry.rbf`,
does not work with this driver and can be deleted; `rbprobe` recognises
the original's images by their hash if one is installed under this
project's image names. Keep `dtoverlay=radioberry` in `config.txt` and
add `dtparam=i2c_arm=on`.

Then install this software ([Quickstart](quickstart.md)), reboot, and
check that `rbprobe` exits 0.

## Transmit and the T/R line

The original's gateware raises CN301 pin 3 (`ptt_out`) on every
transmission. This software raises it, and pin 4, only with both
`allow_tx: true` and `allow_pa: true` in `/etc/radioberry/config.yaml`;
the installed config has both off. A T/R relay, sequencer or external
amplifier keyed from CN301 needs both set, or it never switches while
the radio transmits. The pins and their conditions are in
[The PA5W V2 amplifier board](pa.md#radioberry-cn301).
