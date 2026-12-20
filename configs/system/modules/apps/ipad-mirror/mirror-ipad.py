"""Mirror the USB-connected iPad over Apple's QuickTime USB protocol via qvh (~60 fps). Close the window to stop."""
import fcntl
import glob
import json
import os
import struct
import subprocess
import sys
import time

QVH, IDEVICE_ID = "@qvh@", "@idevice_id@"
USBDEVFS_CONTROL, USBDEVFS_RESET = 0xC0185500, 0x5514


def ipad():
    for p in glob.glob("/sys/bus/usb/devices/*/idVendor"):
        if open(p).read().strip() == "05ac":
            return os.path.dirname(p)
    sys.exit("No Apple device on USB. Plug in the iPad.")


def attr(sysdir, name):
    return open(f"{sysdir}/{name}").read().strip()


def ioctl(sysdir, req, arg):
    with open(f"/dev/bus/usb/{int(attr(sysdir, 'busnum')):03d}/{int(attr(sysdir, 'devnum')):03d}", "wb") as f:
        try:
            fcntl.ioctl(f, req, arg)
        except OSError:
            pass  # ENODEV is normal: the iPad drops off the bus and re-enumerates


def wait_for_usbmuxd(timeout=15):
    for _ in range(timeout * 2):
        if subprocess.run([IDEVICE_ID, "-l"], capture_output=True, text=True).stdout.strip():
            return
        time.sleep(0.5)
    sys.exit("usbmuxd never saw the iPad. Unplug and replug it, then retry.")


def titles(node):
    yield node.get("name")
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from titles(child)


def window_open():
    """True while qvh's GStreamer window (titled "qvh") exists; None if the compositor can't be asked."""
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
        return any(c["title"] == "qvh" for c in json.loads(out or "[]"))
    if os.environ.get("SWAYSOCK"):
        out = subprocess.run(["swaymsg", "-t", "get_tree"], capture_output=True, text=True).stdout
        return "qvh" in titles(json.loads(out or "{}"))
    return None


dev = ipad()
# shortcut: assumes the QuickTime config is the last one (true for current iPads); parse descriptors if that changes.
if attr(dev, "bConfigurationValue") == attr(dev, "bNumConfigurations"):
    ioctl(dev, USBDEVFS_RESET, 0)  # stale session from a previous run: back to normal mode first
    time.sleep(3)
    dev = ipad()
# Vendor request 0x52 wIndex=2 enables the hidden QuickTime config (what `qvh activate` sends; that command hangs).
ioctl(dev, USBDEVFS_CONTROL, struct.pack("@BBHHHIP", 0x40, 0x52, 0, 2, 0, 1000, 0))
time.sleep(1)
wait_for_usbmuxd()

proc = subprocess.Popen([QVH, "gstreamer"], stderr=subprocess.DEVNULL)  # stderr: per-device libusb warnings
try:
    seen = False
    while proc.poll() is None:  # qvh ignores its window closing and hangs on Ctrl+C, so watch the window instead
        time.sleep(1)
        is_open = window_open()
        if seen and is_open is False:
            break
        seen |= bool(is_open)
except KeyboardInterrupt:
    pass
finally:
    proc.kill()
