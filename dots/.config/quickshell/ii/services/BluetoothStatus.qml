pragma Singleton
pragma ComponentBehavior: Bound

import Quickshell
import Quickshell.Bluetooth
import Quickshell.Io
import QtQuick
import qs.modules.common

Singleton {
    id: root

    readonly property bool available: Bluetooth.adapters.values.length > 0
    readonly property bool enabled: Bluetooth.defaultAdapter?.enabled ?? false
    readonly property BluetoothDevice firstActiveDevice: Bluetooth.defaultAdapter?.devices.values.find(device => device.connected) ?? null
    readonly property int activeDeviceCount: Bluetooth.defaultAdapter?.devices.values.filter(device => device.connected).length ?? 0
    readonly property bool connected: Bluetooth.devices.values.some(d => d.connected)

    // Pairing and connecting from the dialog: one attempt at a time, kept here because the rows are
    // rebuilt whenever a device changes group. phase: "" | "pair" | "connect"
    property var attemptDevice: null
    property string phase: ""
    property string failedAddress: ""
    property string failedText: ""

    function pairAndConnect(device): void {
        root.begin(device, "pair");
        device.pair();
    }
    function connectDevice(device): void {
        root.begin(device, "connect");
        device.connect();
    }
    function begin(device, phase: string): void {
        root.failedAddress = "";
        root.attemptDevice = device;
        root.phase = phase;
        if (!device.trusted) device.trusted = true; // reconnects by itself later
        attemptTimeout.restart();
    }
    function cancelAttempt(): void {
        if (root.phase === "pair") root.attemptDevice?.cancelPair();
        root.phase = "";
        root.attemptDevice = null;
        settle.stop();
        attemptTimeout.stop();
    }
    function fail(): void {
        const device = root.attemptDevice;
        const text = root.phase === "pair" ? Translation.tr("Could not pair") : Translation.tr("Could not connect");
        root.cancelAttempt();
        root.failedText = text;
        root.failedAddress = device?.address ?? "";
    }
    function check(): void {
        const device = root.attemptDevice;
        if (!device || root.phase === "") return;
        if (device.connected) root.cancelAttempt();
        else if (root.phase === "pair") {
            if (device.paired) root.connectDevice(device);
            else if (!device.pairing) root.fail();
        } else if (device.state === BluetoothDeviceState.Disconnected) root.fail();
    }
    Connections {
        target: root.attemptDevice
        ignoreUnknownSignals: true
        // BlueZ reports the related properties one after another: look once they have settled
        function onPairingChanged() { settle.restart(); }
        function onPairedChanged() { settle.restart(); }
        function onStateChanged() { settle.restart(); }
        function onConnectedChanged() { settle.restart(); }
    }
    Timer {
        id: settle
        interval: 400
        onTriggered: root.check()
    }
    Timer {
        id: attemptTimeout
        interval: 45000
        onTriggered: root.fail()
    }

    function sortFunction(a, b) {
        // Ones with meaningful names before MAC addresses
        const macRegex = /^([0-9A-Fa-f]{2}-){5}[0-9A-Fa-f]{2}$/;
        const aIsMac = macRegex.test(a.name);
        const bIsMac = macRegex.test(b.name);
        if (aIsMac !== bIsMac)
            return aIsMac ? 1 : -1;

        // Alphabetical by name
        return a.name.localeCompare(b.name);
    }
    property list<var> connectedDevices: Bluetooth.devices.values.filter(d => d.connected).sort(sortFunction)
    property list<var> pairedButNotConnectedDevices: Bluetooth.devices.values.filter(d => d.paired && !d.connected).sort(sortFunction)
    property list<var> unpairedDevices: Bluetooth.devices.values.filter(d => !d.paired && !d.connected).sort(sortFunction)
    property list<var> friendlyDeviceList: [
        ...connectedDevices,
        ...pairedButNotConnectedDevices,
        ...unpairedDevices
    ]
}
