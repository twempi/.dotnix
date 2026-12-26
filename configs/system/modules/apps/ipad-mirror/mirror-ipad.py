"""Mirror the USB-connected iPad over Apple's QuickTime USB protocol via qvh (~60 fps). Close the window to stop."""
import fcntl
import glob
import json
import os
import signal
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


def usb_node(sysdir):
    return f"/dev/bus/usb/{int(attr(sysdir, 'busnum')):03d}/{int(attr(sysdir, 'devnum')):03d}"


def ioctl(node, req, arg):
    with open(node, "wb") as f:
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


def windows(node):
    yield node
    for child in node.get("nodes", []) + node.get("floating_nodes", []):
        yield from windows(child)


def window_open():
    """Some GStreamer sinks title the window 'OpenGL Renderer' instead of 'qvh'."""
    if os.environ.get("HYPRLAND_INSTANCE_SIGNATURE"):
        out = subprocess.run(["hyprctl", "clients", "-j"], capture_output=True, text=True).stdout
        return any(c.get("pid") == proc.pid or c["title"] == "qvh" for c in json.loads(out or "[]"))
    if os.environ.get("SWAYSOCK"):
        out = subprocess.run(["swaymsg", "-t", "get_tree"], capture_output=True, text=True).stdout
        return any(c.get("pid") == proc.pid or c.get("name") == "qvh" for c in windows(json.loads(out or "{}")))
    return None


args, fds = [QVH, "gstreamer"], ()
if sys.argv[1:]:
    if len(sys.argv) != 4 or sys.argv[1] != "--pipeline":
        sys.exit("Usage: mirror-ipad [--pipeline PIPELINE FRAME_FD]")
    args.extend(sys.argv[1:3])
    fds = (int(sys.argv[3]),)
    os.fstat(fds[0])

dev = ipad()
# shortcut: assumes the QuickTime config is the last one (true for current iPads); parse descriptors if that changes.
if attr(dev, "bConfigurationValue") == attr(dev, "bNumConfigurations"):
    ioctl(usb_node(dev), USBDEVFS_RESET, 0)  # stale session from a previous run: back to normal mode first
    time.sleep(3)
    dev = ipad()
# Vendor request 0x52 wIndex=2 enables the hidden QuickTime config (what `qvh activate` sends; that command hangs).
ioctl(usb_node(dev), USBDEVFS_CONTROL, struct.pack("@BBHHHIP", 0x40, 0x52, 0, 2, 0, 1000, 0))
time.sleep(1)
wait_for_usbmuxd()
node = usb_node(dev)  # Activation re-enumerates the iPad; a replug gets a different address.

proc = subprocess.Popen(args, pass_fds=fds, stderr=subprocess.DEVNULL, start_new_session=True)
for fd in fds:
    os.close(fd)
try:
    signal.signal(signal.SIGHUP, signal.default_int_handler)
    signal.signal(signal.SIGTERM, signal.default_int_handler)
    seen = False
    while proc.poll() is None:  # qvh ignores its window closing and hangs on Ctrl+C, so watch the window instead
        time.sleep(1)
        if not os.path.exists(node):
            break
        is_open = window_open()
        if seen and is_open is False:
            break
        seen |= bool(is_open)
except KeyboardInterrupt:
    pass
finally:
    if proc.poll() is None:
        proc.send_signal(signal.SIGINT)  # qvh releases QuickTime before draining GStreamer.
    try:
        proc.wait(timeout=8)  # Two device acknowledgements can take three seconds each.
    except (subprocess.TimeoutExpired, KeyboardInterrupt):
        proc.kill()
        proc.wait()
    try:
        if usb_node(dev) == node and attr(dev, "bConfigurationValue") == attr(dev, "bNumConfigurations"):
            # Retry only the QuickTime disable request, never reset a normal USB connection.
            ioctl(node, USBDEVFS_CONTROL, struct.pack("@BBHHHIP", 0x40, 0x52, 0, 0, 0, 1000, 0))
    except FileNotFoundError:
        pass  # Unplugged during shutdown.
