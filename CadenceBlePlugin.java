package com.pedalpowergames.cadenceble;

import android.Manifest;
import android.annotation.SuppressLint;
import android.app.Activity;
import android.bluetooth.BluetoothAdapter;
import android.bluetooth.BluetoothDevice;
import android.bluetooth.BluetoothGatt;
import android.bluetooth.BluetoothGattCallback;
import android.bluetooth.BluetoothGattCharacteristic;
import android.bluetooth.BluetoothGattDescriptor;
import android.bluetooth.BluetoothGattService;
import android.bluetooth.BluetoothManager;
import android.bluetooth.BluetoothProfile;
import android.bluetooth.le.BluetoothLeScanner;
import android.bluetooth.le.ScanCallback;
import android.bluetooth.le.ScanRecord;
import android.bluetooth.le.ScanResult;
import android.bluetooth.le.ScanSettings;
import android.content.Context;
import android.content.Intent;
import android.content.pm.PackageManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.os.ParcelUuid;
import android.os.SystemClock;

import org.godotengine.godot.Godot;
import org.godotengine.godot.plugin.GodotPlugin;
import org.godotengine.godot.plugin.UsedByGodot;
import org.json.JSONArray;
import org.json.JSONObject;

import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.UUID;

/**
 * Pedal Power Games - CadenceBLE
 * Reads a Bluetooth LE Cycling Speed & Cadence sensor (service 0x1816) and exposes
 * the current cadence to Godot. Everything is polled from GDScript (no cross-thread signals).
 */
@SuppressLint("MissingPermission")
public class CadenceBlePlugin extends GodotPlugin {

    private static final UUID CSC_SERVICE = UUID.fromString("00001816-0000-1000-8000-00805f9b34fb");
    private static final UUID CSC_MEASUREMENT = UUID.fromString("00002a5b-0000-1000-8000-00805f9b34fb");
    private static final UUID CCCD = UUID.fromString("00002902-0000-1000-8000-00805f9b34fb");
    private static final int PERMISSION_REQUEST = 7316;
    private static final long SCAN_TIMEOUT_MS = 20000;

    private final Handler main = new Handler(Looper.getMainLooper());
    private final Map<String, JSONObject> found = new LinkedHashMap<>();

    private BluetoothAdapter adapter;
    private BluetoothLeScanner scanner;
    private BluetoothGatt gatt;
    private boolean scanning = false;

    private volatile String status = "idle";
    private volatile String sensorName = "";
    private volatile String source = "";
    private volatile boolean wantConnected = false;
    private volatile String targetAddress = null;

    // Cadence calculation state
    private volatile float cadence = 0f;
    private volatile long lastChangeMs = 0;
    private long prevRevs = -1;
    private int prevTime = -1;

    public CadenceBlePlugin(Godot godot) {
        super(godot);
    }

    @Override
    public String getPluginName() {
        return "CadenceBLE";
    }

    // ------------------------------------------------------------------ helpers

    private Context ctx() {
        Activity a = getActivity();
        return a == null ? null : a.getApplicationContext();
    }

    private boolean ensureAdapter() {
        if (adapter != null) return true;
        Context c = ctx();
        if (c == null) return false;
        BluetoothManager bm = (BluetoothManager) c.getSystemService(Context.BLUETOOTH_SERVICE);
        if (bm == null) return false;
        adapter = bm.getAdapter();
        return adapter != null;
    }

    private String[] neededPermissions() {
        if (Build.VERSION.SDK_INT >= 31) {
            return new String[]{Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT};
        }
        return new String[]{Manifest.permission.ACCESS_FINE_LOCATION};
    }

    // ------------------------------------------------------------------ API for Godot

    @UsedByGodot
    public boolean hasPermissions() {
        Activity a = getActivity();
        if (a == null) return false;
        for (String p : neededPermissions()) {
            if (a.checkSelfPermission(p) != PackageManager.PERMISSION_GRANTED) return false;
        }
        return true;
    }

    @UsedByGodot
    public void requestPermissions() {
        final Activity a = getActivity();
        if (a == null) return;
        a.runOnUiThread(() -> a.requestPermissions(neededPermissions(), PERMISSION_REQUEST));
    }

    @UsedByGodot
    public boolean isBluetoothOn() {
        return ensureAdapter() && adapter.isEnabled();
    }

    @UsedByGodot
    public void enableBluetooth() {
        final Activity a = getActivity();
        if (a == null) return;
        a.runOnUiThread(() -> {
            try {
                a.startActivity(new Intent(BluetoothAdapter.ACTION_REQUEST_ENABLE));
            } catch (Exception e) {
                status = "error:cannot enable bluetooth";
            }
        });
    }

    @UsedByGodot
    public void startScan() {
        main.post(this::startScanInternal);
    }

    @UsedByGodot
    public void stopScan() {
        main.post(this::stopScanInternal);
    }

    @UsedByGodot
    public void connectDevice(String address) {
        final String addr = address;
        main.post(() -> {
            stopScanInternal();
            closeGatt();
            targetAddress = addr;
            wantConnected = true;
            doConnect();
        });
    }

    @UsedByGodot
    public void disconnectDevice() {
        main.post(() -> {
            wantConnected = false;
            closeGatt();
            cadence = 0f;
            status = "idle";
        });
    }

    @UsedByGodot
    public float getCadence() {
        long now = SystemClock.elapsedRealtime();
        long elapsed = now - lastChangeMs;
        float c = cadence;
        if (c > 0f) {
            // If the next revolution is overdue, let the reading fall smoothly.
            float period = 60000f / c;
            if (elapsed > period * 1.5f) c = Math.min(c, 60000f / (float) elapsed);
        }
        if (elapsed > 3000) c = 0f;
        return c;
    }

    @UsedByGodot
    public String getStatus() {
        return status;
    }

    @UsedByGodot
    public String getSensorName() {
        return sensorName;
    }

    @UsedByGodot
    public String getSource() {
        return source;
    }

    @UsedByGodot
    public String getDevicesJson() {
        JSONArray arr = new JSONArray();
        synchronized (found) {
            List<JSONObject> cscFirst = new ArrayList<>();
            for (JSONObject o : found.values()) if (o.optBoolean("csc")) cscFirst.add(o);
            for (JSONObject o : found.values()) if (!o.optBoolean("csc")) cscFirst.add(o);
            for (JSONObject o : cscFirst) arr.put(o);
        }
        return arr.toString();
    }

    // ------------------------------------------------------------------ scanning

    private void startScanInternal() {
        if (!hasPermissions()) {
            status = "no_permission";
            return;
        }
        if (!ensureAdapter()) {
            status = "error:no bluetooth adapter";
            return;
        }
        if (!adapter.isEnabled()) {
            status = "bt_off";
            return;
        }
        scanner = adapter.getBluetoothLeScanner();
        if (scanner == null) {
            status = "error:no le scanner";
            return;
        }
        synchronized (found) {
            found.clear();
        }
        ScanSettings settings = new ScanSettings.Builder()
                .setScanMode(ScanSettings.SCAN_MODE_LOW_LATENCY)
                .build();
        try {
            scanner.startScan(null, settings, scanCallback);
            scanning = true;
            if (gatt == null) status = "scanning";
            main.postDelayed(this::stopScanInternal, SCAN_TIMEOUT_MS);
        } catch (Exception e) {
            status = "error:scan " + e.getMessage();
        }
    }

    private void stopScanInternal() {
        if (scanning && scanner != null) {
            try {
                scanner.stopScan(scanCallback);
            } catch (Exception ignored) {
            }
        }
        scanning = false;
        if ("scanning".equals(status)) status = "idle";
    }

    private final ScanCallback scanCallback = new ScanCallback() {
        @Override
        public void onScanResult(int callbackType, ScanResult result) {
            handleResult(result);
        }

        @Override
        public void onBatchScanResults(List<ScanResult> results) {
            for (ScanResult r : results) handleResult(r);
        }

        @Override
        public void onScanFailed(int errorCode) {
            status = "error:scan failed " + errorCode;
            scanning = false;
        }
    };

    private void handleResult(ScanResult r) {
        BluetoothDevice d = r.getDevice();
        if (d == null) return;
        ScanRecord rec = r.getScanRecord();
        String name = rec != null ? rec.getDeviceName() : null;
        if (name == null) {
            try {
                name = d.getName();
            } catch (SecurityException ignored) {
            }
        }
        boolean csc = false;
        if (rec != null && rec.getServiceUuids() != null) {
            for (ParcelUuid u : rec.getServiceUuids()) {
                if (CSC_SERVICE.equals(u.getUuid())) csc = true;
            }
        }
        if (name == null || name.isEmpty()) {
            if (!csc) return;
            name = "Cadence sensor";
        }
        try {
            JSONObject o = new JSONObject();
            o.put("address", d.getAddress());
            o.put("name", name);
            o.put("rssi", r.getRssi());
            o.put("csc", csc);
            synchronized (found) {
                found.put(d.getAddress(), o);
            }
        } catch (Exception ignored) {
        }
    }

    // ------------------------------------------------------------------ connection

    private void doConnect() {
        if (targetAddress == null || !ensureAdapter()) return;
        Context c = ctx();
        if (c == null) return;
        if (!hasPermissions()) {
            status = "no_permission";
            return;
        }
        try {
            BluetoothDevice dev = adapter.getRemoteDevice(targetAddress);
            status = "connecting";
            prevRevs = -1;
            prevTime = -1;
            gatt = dev.connectGatt(c, false, gattCallback, BluetoothDevice.TRANSPORT_LE);
        } catch (Exception e) {
            status = "error:connect " + e.getMessage();
        }
    }

    private void closeGatt() {
        if (gatt != null) {
            try {
                gatt.disconnect();
                gatt.close();
            } catch (Exception ignored) {
            }
            gatt = null;
        }
    }

    private final BluetoothGattCallback gattCallback = new BluetoothGattCallback() {
        @Override
        public void onConnectionStateChange(BluetoothGatt g, int gattStatus, int newState) {
            if (newState == BluetoothProfile.STATE_CONNECTED) {
                status = "discovering";
                try {
                    String n = g.getDevice().getName();
                    if (n != null) sensorName = n;
                } catch (SecurityException ignored) {
                }
                main.postDelayed(() -> {
                    if (gatt != null) gatt.discoverServices();
                }, 400);
            } else if (newState == BluetoothProfile.STATE_DISCONNECTED) {
                cadence = 0f;
                main.post(() -> {
                    closeGatt();
                    if (wantConnected) {
                        status = "reconnecting";
                        main.postDelayed(() -> {
                            if (wantConnected && gatt == null) doConnect();
                        }, 2000);
                    } else {
                        status = "idle";
                    }
                });
            }
        }

        @Override
        public void onServicesDiscovered(BluetoothGatt g, int gattStatus) {
            BluetoothGattService svc = g.getService(CSC_SERVICE);
            if (svc == null) {
                status = "error:no cadence service on this device";
                return;
            }
            BluetoothGattCharacteristic ch = svc.getCharacteristic(CSC_MEASUREMENT);
            if (ch == null) {
                status = "error:no cadence measurement";
                return;
            }
            g.setCharacteristicNotification(ch, true);
            BluetoothGattDescriptor desc = ch.getDescriptor(CCCD);
            if (desc == null) {
                status = "connected";
                return;
            }
            if (Build.VERSION.SDK_INT >= 33) {
                g.writeDescriptor(desc, BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
            } else {
                desc.setValue(BluetoothGattDescriptor.ENABLE_NOTIFICATION_VALUE);
                g.writeDescriptor(desc);
            }
        }

        @Override
        public void onDescriptorWrite(BluetoothGatt g, BluetoothGattDescriptor descriptor, int gattStatus) {
            status = (gattStatus == BluetoothGatt.GATT_SUCCESS) ? "connected" : "error:notify failed " + gattStatus;
        }

        // Android 13+
        @Override
        public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic ch, byte[] value) {
            if (CSC_MEASUREMENT.equals(ch.getUuid())) parse(value);
        }

        // Android 12 and below
        @Override
        @SuppressWarnings("deprecation")
        public void onCharacteristicChanged(BluetoothGatt g, BluetoothGattCharacteristic ch) {
            if (Build.VERSION.SDK_INT >= 33) return;
            if (CSC_MEASUREMENT.equals(ch.getUuid())) parse(ch.getValue());
        }
    };

    // ------------------------------------------------------------------ CSC parsing

    private void parse(byte[] v) {
        if (v == null || v.length < 1) return;
        if (!"connected".equals(status)) status = "connected";
        int flags = v[0] & 0xFF;
        boolean wheelPresent = (flags & 0x01) != 0;
        boolean crankPresent = (flags & 0x02) != 0;
        int i = 1;
        long now = SystemClock.elapsedRealtime();

        long wheelRevs = -1;
        int wheelTime = 0;
        if (wheelPresent && v.length >= i + 6) {
            wheelRevs = (v[i] & 0xFFL) | ((v[i + 1] & 0xFFL) << 8) | ((v[i + 2] & 0xFFL) << 16) | ((v[i + 3] & 0xFFL) << 24);
            wheelTime = (v[i + 4] & 0xFF) | ((v[i + 5] & 0xFF) << 8);
            i += 6;
        }
        if (crankPresent && v.length >= i + 4) {
            int revs = (v[i] & 0xFF) | ((v[i + 1] & 0xFF) << 8);
            int t = (v[i + 2] & 0xFF) | ((v[i + 3] & 0xFF) << 8);
            source = "crank";
            handleRevs(revs, t, now, 0xFFFFL);
        } else if (wheelRevs >= 0) {
            // Sensor in speed mode: use wheel revolutions per minute as the cadence signal.
            source = "wheel";
            handleRevs(wheelRevs, wheelTime, now, 0xFFFFFFFFL);
        }
    }

    private void handleRevs(long revs, int time, long now, long mask) {
        if (prevRevs < 0) {
            prevRevs = revs;
            prevTime = time;
            lastChangeMs = now;
            return;
        }
        long dRevs = (revs - prevRevs) & mask;
        int dTime = (time - prevTime) & 0xFFFF;
        if (dRevs == 0) return;
        if (dRevs > 20) {
            // Implausible jump (sensor reset); resync.
            prevRevs = revs;
            prevTime = time;
            return;
        }
        if (dTime > 0) {
            float rpm = dRevs * 60f * 1024f / dTime;
            if (rpm < 250f) cadence = rpm;
        }
        prevRevs = revs;
        prevTime = time;
        lastChangeMs = now;
    }

    @Override
    public void onMainDestroy() {
        wantConnected = false;
        stopScanInternal();
        closeGatt();
        super.onMainDestroy();
    }
}
