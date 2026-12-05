#!/usr/bin/env python3
"""
awake-daemon.py : holds an idle inhibitor on hypridle (org.freedesktop.ScreenSaver).

Launched by awake.sh inside `systemd-inhibit --what=idle:sleep --mode=block`,
so BOTH hypridle (screen dim, keyboard backlight off, lock, DPMS, battery
suspend) AND systemd-logind (idle/sleep) are inhibited for as long as this
process stays alive.

If hypridle restarts while Stay Awake is active, NameOwnerChanged triggers an
automatic re-inhibit. SIGTERM / SIGINT cleanly un-inhibits and exits.
"""
import os
import signal
import sys
from pathlib import Path

import dbus
import dbus.mainloop.glib
from gi.repository import GLib

PID_FILE = Path(os.environ.get("XDG_RUNTIME_DIR", "/tmp")) / "stay-awake.pid"
SS_BUS = "org.freedesktop.ScreenSaver"
SS_PATH = "/org/freedesktop/ScreenSaver"
SS_IFACE = "org.freedesktop.ScreenSaver"
APP_NAME = "stay-awake"
REASON = "Stay Awake mode: keeping PC and keyboard lights awake"


def main():
    dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
    bus = dbus.SessionBus()
    loop = GLib.MainLoop()
    state = {"cookie": None}

    def acquire():
        try:
            obj = bus.get_object(SS_BUS, SS_PATH)
            iface = dbus.Interface(obj, SS_IFACE)
            state["cookie"] = int(iface.Inhibit(APP_NAME, REASON))
        except dbus.DBusException:
            state["cookie"] = None

    def release():
        if state["cookie"] is not None:
            try:
                obj = bus.get_object(SS_BUS, SS_PATH)
                iface = dbus.Interface(obj, SS_IFACE)
                iface.UnInhibit(dbus.UInt32(state["cookie"]))
            except dbus.DBusException:
                pass
            state["cookie"] = None

    def on_owner_changed(name, old_owner, new_owner):
        if name == SS_BUS and new_owner:
            acquire()

    bus.add_signal_receiver(
        on_owner_changed,
        signal_name="NameOwnerChanged",
        dbus_interface="org.freedesktop.DBus",
        arg0=SS_BUS,
    )

    def stop(*_):
        release()
        loop.quit()
        return GLib.SOURCE_REMOVE

    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGTERM, stop)
    GLib.unix_signal_add(GLib.PRIORITY_DEFAULT, signal.SIGINT, stop)

    PID_FILE.write_text(f"{os.getpid()}\n")
    try:
        acquire()
        loop.run()
    finally:
        release()
        try:
            if PID_FILE.exists() and PID_FILE.read_text().strip() == str(os.getpid()):
                PID_FILE.unlink()
        except OSError:
            pass


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        sys.exit(0)
