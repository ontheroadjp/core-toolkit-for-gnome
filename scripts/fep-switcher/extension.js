import Gio from 'gi://Gio';
import GLib from 'gi://GLib';

import {Extension} from 'resource:///org/gnome/shell/extensions/extension.js';
import * as Keyboard from 'resource:///org/gnome/shell/ui/status/keyboard.js';

const DBUS_IFACE = `
<node>
  <interface name="org.gnome.Shell.Extensions.FepSwitcher">
    <method name="SwitchToUs"/>
    <method name="SwitchToJa"/>
  </interface>
</node>`;

export default class FepSwitcherExtension extends Extension {
    enable() {
        this._inputSourceManager = Keyboard.getInputSourceManager();

        // GNOME restores the most recently used source at login. Put US first
        // before IBus becomes ready, then activate it for this session.
        const settings = new Gio.Settings({schema_id: 'org.gnome.desktop.input-sources'});
        const sources = settings.get_value('mru-sources').deep_unpack();
        const configured = settings.get_value('sources').deep_unpack();
        const us = configured.find(([type, id]) => type === 'xkb' && id === 'us');
        if (us) {
            const ordered = [us, ...sources.filter(([type, id]) => type !== 'xkb' || id !== 'us')];
            settings.set_value('mru-sources', new GLib.Variant('a(ss)', ordered));
        }
        this.SwitchToUs();

        this._dbusImpl = Gio.DBusExportedObject.wrapJSObject(DBUS_IFACE, this);
        this._dbusImpl.export(Gio.DBus.session, '/org/gnome/Shell/Extensions/FepSwitcher');
        this._ownerId = Gio.bus_own_name_on_connection(
            Gio.DBus.session,
            'org.gnome.Shell.Extensions.FepSwitcher',
            Gio.BusNameOwnerFlags.NONE,
            () => {},
            () => {}
        );
    }

    disable() {
        if (this._ownerId) {
            Gio.bus_unown_name(this._ownerId);
            this._ownerId = 0;
        }
        if (this._dbusImpl) {
            this._dbusImpl.unexport();
            this._dbusImpl = null;
        }
        this._inputSourceManager = null;
    }

    // Sync keyd here rather than in each client, so every D-Bus caller gets it.
    // Not awaited: waiting would block the callers of SwitchToUs/SwitchToJa.
    // `sudo -n` relies on the sudoers rule installed by core-gnome-settings.
    _syncKeyd(mode) {
        const arg = mode === 'mozc'
            ? '--keyd-mozc'
            : '--keyd-us';

        try {
            Gio.Subprocess.new(
                [
                    '/usr/bin/sudo',
                    '-n',
                    '/usr/local/bin/fep-toggle',
                    arg,
                ],
                Gio.SubprocessFlags.NONE
            );
        } catch (e) {
            console.error(
                `[FepSwitcher] Failed to sync keyd (${mode}): ${e}`
            );
        }
    }

    SwitchToUs() {
        const source = Object.values(this._inputSourceManager.inputSources)
            .find(s => s.type === 'xkb' && s.id === 'us');
        source?.activate();
        this._syncKeyd('us');
    }

    SwitchToJa() {
        const source = Object.values(this._inputSourceManager.inputSources)
            .find(s => s.type === 'ibus' && s.id === 'mozc-jp');
        source?.activate();
        this._syncKeyd('mozc');
    }
}
