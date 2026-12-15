#!/usr/bin/env python3
import glob
import json
import os
import subprocess
import time

def read_int(path, default=None):
    try:
        with open(path, "r") as f:
            return int(f.read().strip())
    except Exception:
        return default

def read_str(path, default=""):
    try:
        with open(path, "r") as f:
            return f.read().strip()
    except Exception:
        return default

def discover_rapl():
    paths = sorted(
        glob.glob("/sys/class/powercap/intel-rapl*/energy_uj")
        + glob.glob("/sys/class/powercap/intel-rapl*/*/energy_uj")
    )
    seen = set()
    domains = []
    for p in paths:
        rp = os.path.realpath(p)
        if rp in seen:
            continue
        seen.add(rp)
        name = read_str(os.path.join(os.path.dirname(rp), "name"))
        if name:
            domains.append((name, rp))
    return domains

def read_rapl_energies(domains):
    if not domains:
        return None
    paths = [p for _, p in domains]
    # Try direct read first
    vals = {}
    direct_ok = True
    for name, p in domains:
        v = read_int(p)
        if v is None:
            direct_ok = False
            break
        vals[name] = v
    if direct_ok:
        return vals
    # Fall back to non-interactive sudo if configured
    try:
        out = subprocess.check_output(
            ["sudo", "-n", "head", "-n", "1", "-q"] + paths,
            stderr=subprocess.DEVNULL,
            text=True,
            timeout=1.5,
        )
        lines = [l.strip() for l in out.splitlines() if l.strip()]
        if len(lines) == len(domains):
            return {domains[i][0]: int(lines[i]) for i in range(len(domains))}
    except Exception:
        pass
    return None

def read_proc_cpu():
    # Total CPU jiffies
    total_jiffies = 0
    try:
        with open("/proc/stat", "r") as f:
            parts = f.readline().split()[1:]
            total_jiffies = sum(int(x) for x in parts[:8])
    except Exception:
        pass

    procs = {}
    for entry in os.scandir("/proc"):
        if not entry.name.isdigit():
            continue
        pid = int(entry.name)
        try:
            with open(f"/proc/{pid}/stat", "r") as f:
                s = f.read()
            rparen = s.rfind(")")
            lparen = s.find("(")
            if lparen < 0 or rparen < 0:
                continue
            comm = s[lparen + 1 : rparen]
            rest = s[rparen + 2 :].split()
            utime = int(rest[11])
            stime = int(rest[12])
            procs[pid] = (comm, utime + stime)
        except Exception:
            continue
    return total_jiffies, procs

def main():
    domains = discover_rapl()
    t0 = time.monotonic()
    e0 = read_rapl_energies(domains)
    j0, p0 = read_proc_cpu()

    time.sleep(0.25)

    t1 = time.monotonic()
    e1 = read_rapl_energies(domains)
    j1, p1 = read_proc_cpu()
    dt = max(t1 - t0, 0.05)

    # Battery info
    bat_dir = "/sys/class/power_supply/BAT0"
    status = read_str(f"{bat_dir}/status", "Unknown")
    capacity = read_int(f"{bat_dir}/capacity", 0)
    power_uw = read_int(f"{bat_dir}/power_now", 0) or 0
    voltage_uv = read_int(f"{bat_dir}/voltage_now", 0) or 0
    energy_now_uwh = read_int(f"{bat_dir}/energy_now", 0) or 0
    energy_full_uwh = read_int(f"{bat_dir}/energy_full", 1) or 1
    ac_online = read_int("/sys/class/power_supply/AC/online", 0) == 1

    bat_w = power_uw / 1e6
    voltage_v = voltage_uv / 1e6

    # Time remaining
    eta_str = ""
    if power_uw > 100000:
        if status == "Discharging":
            hours = energy_now_uwh / power_uw
        elif status == "Charging":
            hours = max(0, energy_full_uwh - energy_now_uwh) / power_uw
        else:
            hours = 0
        if hours > 0:
            h = int(hours)
            m = int((hours - h) * 60)
            eta_str = f"{h}h {m:02d}m"

    # RAPL hardware watts
    rapl_w = {}
    if e0 and e1:
        for name in e0:
            if name in e1:
                diff = e1[name] - e0[name]
                if diff >= 0:
                    rapl_w[name] = diff / 1e6 / dt

    # Display backlight
    bl_cur = read_int("/sys/class/backlight/intel_backlight/brightness", 0) or 0
    bl_max = read_int("/sys/class/backlight/intel_backlight/max_brightness", 1) or 1
    bl_pct = min(100, max(0, round(bl_cur * 100 / bl_max)))

    # Keyboard backlight
    kbd_cur = read_int("/sys/class/leds/tpacpi::kbd_backlight/brightness", 0) or 0
    kbd_max = read_int("/sys/class/leds/tpacpi::kbd_backlight/max_brightness", 2) or 2

    # Radios
    wifi_on = False
    bt_on = False
    for rf in glob.glob("/sys/class/rfkill/rfkill*"):
        rname = read_str(f"{rf}/name")
        rstate = read_int(f"{rf}/state", 0)
        if rname == "phy0" and rstate == 1:
            wifi_on = True
        if rname in ("hci0", "tpacpi_bluetooth_sw") and rstate == 1:
            bt_on = True

    # Build breakdown that sums cleanly to total system draw
    # When charging or on AC, bat_w is charge rate (not system draw), so use psys or estimated total
    if status == "Discharging" and bat_w > 0.1:
        total_draw_w = bat_w
        total_source = "Battery"
    elif "psys" in rapl_w and rapl_w["psys"] > 0.1:
        total_draw_w = rapl_w["psys"]
        total_source = "Platform (PSYS)"
    else:
        total_draw_w = sum(rapl_w.get(k, 0.0) for k in ("package-0", "dram")) + 2.5
        total_source = "Estimated"

    items = []
    used_w = 0.0

    if "package-0" in rapl_w:
        pkg_w = rapl_w["package-0"]
        core_w = rapl_w.get("core", 0.0)
        uncore_w = rapl_w.get("uncore", 0.0)
        pkg_other_w = max(0.0, pkg_w - core_w - uncore_w)
        dram_w = rapl_w.get("dram", 0.0)

        items.append({"name": "CPU Cores", "watts": round(core_w, 2), "exact": True, "detail": "Intel RAPL"})
        items.append({"name": "Integrated GPU", "watts": round(uncore_w, 2), "exact": True, "detail": "Intel RAPL"})
        if pkg_other_w >= 0.05:
            items.append({"name": "CPU Uncore / Cache", "watts": round(pkg_other_w, 2), "exact": True, "detail": "Intel RAPL"})
        items.append({"name": "Memory (DRAM)", "watts": round(dram_w, 2), "exact": True, "detail": "Intel RAPL"})
        used_w = core_w + uncore_w + pkg_other_w + dram_w

    rem_w = max(0.0, total_draw_w - used_w)

    # Estimate display, keyboard backlight, radios within remaining budget
    est_display = (0.35 + 3.1 * ((bl_pct / 100.0) ** 1.5)) if bl_pct > 0 else 0.0
    est_kbd = (0.15 * kbd_cur) if kbd_cur > 0 else 0.0
    est_radios = (0.45 if wifi_on else 0.0) + (0.10 if bt_on else 0.0)
    est_sum = est_display + est_kbd + est_radios

    scale = min(1.0, (rem_w * 0.85) / est_sum) if est_sum > 0 else 0.0
    disp_w = est_display * scale
    kbd_w = est_kbd * scale
    radio_w = est_radios * scale
    other_w = max(0.0, rem_w - disp_w - kbd_w - radio_w)

    items.append({"name": f"Display ({bl_pct}%)", "watts": round(disp_w, 2), "exact": False, "detail": "Backlight est."})
    if kbd_cur > 0:
        items.append({"name": f"Keyboard Backlight ({kbd_cur}/{kbd_max})", "watts": round(kbd_w, 2), "exact": False, "detail": "LED est."})
    if wifi_on or bt_on:
        rlabel = " + ".join(([ "Wi-Fi" ] if wifi_on else []) + ([ "BT" ] if bt_on else []))
        items.append({"name": rlabel, "watts": round(radio_w, 2), "exact": False, "detail": "Radio est."})
    items.append({"name": "NVMe, Audio & Board", "watts": round(other_w, 2), "exact": False, "detail": "Remaining draw"})

    # Add percentage of total to each item
    denom = max(total_draw_w, 0.01)
    for it in items:
        it["pct"] = round(min(100.0, (it["watts"] / denom) * 100.0), 1)

    # Top processes by CPU usage
    dj = max(j1 - j0, 1)
    ncpu = os.cpu_count() or 1
    by_comm = {}
    for pid, (comm, j_end) in p1.items():
        if pid in p0:
            d = j_end - p0[pid][1]
            if d > 0:
                by_comm[comm] = by_comm.get(comm, 0) + d

    cpu_pkg_w = rapl_w.get("package-0", total_draw_w * 0.35)
    total_proc_j = sum(by_comm.values()) or 1
    top_procs = []
    for comm, d in sorted(by_comm.items(), key=lambda x: x[1], reverse=True)[:5]:
        cpu_pct = (d / dj) * 100.0 * ncpu
        est_w = cpu_pkg_w * (d / total_proc_j)
        if cpu_pct >= 0.2:
            top_procs.append({
                "name": comm,
                "cpuPct": round(cpu_pct, 1),
                "watts": round(est_w, 2),
            })

    result = {
        "status": status,
        "acOnline": ac_online,
        "capacity": capacity,
        "batteryWatts": round(bat_w, 2),
        "totalDrawWatts": round(total_draw_w, 2),
        "totalSource": total_source,
        "voltage": round(voltage_v, 2),
        "eta": eta_str,
        "hasRapl": "package-0" in rapl_w,
        "items": items,
        "topProcs": top_procs,
    }
    print(json.dumps(result))

if __name__ == "__main__":
    main()
