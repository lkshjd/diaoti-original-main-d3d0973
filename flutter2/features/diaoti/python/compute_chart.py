#!/usr/bin/env python3
"""Ephemeris bridge for Moira Flutter
Reads JSON from stdin, computes planet positions via Swiss Ephemeris (same engine as Moira),
outputs JSON to stdout.

Also provides compute_json() for direct call from Chaquopy on Android.
"""

import sys, json, math, os
import swisseph as swe

FLAGS = swe.FLG_SWIEPH | swe.FLG_SPEED

# Planet indices matching Dart ChartData.planetLongitudes/planetAzimuths order
# 0-6: seven luminaries, 7: Rahu (North Node), 8: Ketu (South Node),
# 9: Bo (Mean Apogee/Lilith), 10: Qi (custom Moira ephemeris)
SWE_PLANETS = [
    swe.SUN,          # 0
    swe.MOON,         # 1
    swe.MERCURY,      # 2
    swe.VENUS,        # 3
    swe.MARS,         # 4
    swe.JUPITER,      # 5
    swe.SATURN,       # 6
]

# ---- Qi (Moira custom linear ephemeris) ----
QI_PERIOD = 10227.1792
QI_BASE_JD = 2442485.166667  # March 13, 1975 16:00 GMT
QI_BASE_DEG = 230.5
QI_SPEED = 360.0 / QI_PERIOD


def configure_ephemeris():
    ephe_path = os.environ.get('DIAOTI_SWISSEPH_EPHE_PATH')
    if ephe_path:
        swe.set_ephe_path(ephe_path)


def normalize(d):
    return ((d % 360.0) + 360.0) % 360.0


def sanitize(obj):
    if isinstance(obj, float) and (math.isnan(obj) or math.isinf(obj)):
        return None
    elif isinstance(obj, dict):
        return {k: sanitize(v) for k, v in obj.items()}
    elif isinstance(obj, (list, tuple)):
        return [sanitize(v) for v in obj]
    return obj


def compute_planet(jd_ut, swe_id):
    """Call swe_calc_ut, return (lon, lat, speed_lon_deg_per_day)."""
    xx, _ = swe.calc_ut(jd_ut, swe_id, FLAGS)
    return normalize(xx[0]), xx[1], xx[3]  # lon, lat, speed_lon


def compute_true_node(jd_ut):
    """Rahu (North True Node) via SE_TRUE_NODE."""
    xx, _ = swe.calc_ut(jd_ut, swe.TRUE_NODE, FLAGS)
    return normalize(xx[0]), xx[3]  # lon, speed


def compute_bo(jd_ut):
    """Bo (Mean Lunar Apogee / Lilith) via SE_MEAN_APOG."""
    xx, _ = swe.calc_ut(jd_ut, swe.MEAN_APOG, FLAGS)
    return normalize(xx[0]), xx[1], xx[2], xx[3]


def compute_qi(jd_ut):
    """Qi via Moira custom linear ephemeris."""
    return normalize(QI_BASE_DEG + QI_SPEED * (jd_ut - QI_BASE_JD))


def compute_azimuth(ecl_lon, ecl_lat, dist, jd_ut, obs_lon, obs_lat, mag_shift):
    """Convert ecliptic to Chinese compass azimuth via swe_azalt (SE_ECL2HOR).
    
    swisseph azimuth convention: 0=South, +Westward.
    Original Moira convention:
    moira_az = normalize(135 - swiss_az + mag_shift)
    """
    geo = [obs_lon, obs_lat, 0.0]
    # Clamp latitude to avoid numerical issues near poles
    ecl_lat_safe = max(-89.999, min(89.999, ecl_lat))
    xin = [ecl_lon, ecl_lat_safe, max(dist, 0.001)]
    try:
        az, true_alt, _ = swe.azalt(jd_ut, swe.ECL2HOR, geo, 0.0, 15.0, xin)
        return normalize(135.0 - az + mag_shift)
    except Exception:
        return float('nan')


def approximate_ascendant(jd_ut, lat, lon):
    """Fallback ASC when swe_houses unavailable."""
    t = (jd_ut - 2451545.0) / 36525.0
    lst = _local_sidereal_time(jd_ut, lon)
    obl = 23.439291 - 0.0130042 * t
    y = -math.cos(math.radians(lst)) * math.sin(math.radians(obl))
    x = math.sin(math.radians(lst))
    return normalize(math.degrees(math.atan2(y, x)))


def _local_sidereal_time(jd_ut, lon):
    t = (jd_ut - 2451545.0) / 36525.0
    gmst = 280.46061837 + 360.98564736629 * (jd_ut - 2451545.0) + 0.000387933 * t*t - t*t*t / 38710000.0
    return normalize(gmst + lon)


def compute(jd_ut, obs_lat, obs_lon, mag_shift, ayanamsha=0.0):
    """Main entry point. Returns dict with longitudes, latitudes, speeds, azimuths, houses."""
    
    longitudes = [None] * 11
    latitudes = [None] * 11
    speeds = [None] * 11
    azimuths = [None] * 11

    # ---- Seven Luminaries (Sun - Saturn) ----
    for i, swe_id in enumerate(SWE_PLANETS):
        lon, lat, spd = compute_planet(jd_ut, swe_id)
        longitudes[i] = normalize(lon + ayanamsha) if ayanamsha else lon
        latitudes[i] = lat
        speeds[i] = spd
        az = compute_azimuth(longitudes[i], lat, 1.0, jd_ut, obs_lon, obs_lat, mag_shift)
        azimuths[i] = az

    # ---- Rahu (North True Node) ----
    rahu_lon, rahu_spd = compute_true_node(jd_ut)
    longitudes[7] = normalize(rahu_lon + 180.0 + ayanamsha) if ayanamsha else normalize(rahu_lon + 180.0)
    latitudes[7] = 0.0
    speeds[7] = rahu_spd
    azimuths[7] = compute_azimuth(longitudes[7], 0.0, 0.002569, jd_ut, obs_lon, obs_lat, mag_shift)

    # ---- Ketu (South Node = Rahu + 180) ----
    longitudes[8] = normalize(rahu_lon + ayanamsha) if ayanamsha else rahu_lon
    latitudes[8] = 0.0
    speeds[8] = rahu_spd
    azimuths[8] = compute_azimuth(longitudes[8], 0.0, 0.002569, jd_ut, obs_lon, obs_lat, mag_shift)

    # ---- Bo (Mean Lunar Apogee) ----
    bo_lon, bo_lat, bo_dist, bo_spd = compute_bo(jd_ut)
    longitudes[9] = normalize(bo_lon + ayanamsha) if ayanamsha else bo_lon
    latitudes[9] = bo_lat
    speeds[9] = bo_spd
    azimuths[9] = compute_azimuth(longitudes[9], bo_lat, bo_dist, jd_ut, obs_lon, obs_lat, mag_shift)

    # ---- Qi (Moira custom) ----
    qi_lon = compute_qi(jd_ut)
    longitudes[10] = normalize(qi_lon + ayanamsha) if ayanamsha else qi_lon
    latitudes[10] = 0.0
    speeds[10] = QI_SPEED
    azimuths[10] = compute_azimuth(longitudes[10], 0.0, 0.002569, jd_ut, obs_lon, obs_lat, mag_shift)

    # ---- Houses (Equal system, approximate ASC/MC) ----
    asc = approximate_ascendant(jd_ut, obs_lat, obs_lon)
    mc = normalize(_local_sidereal_time(jd_ut, obs_lon))
    houses = [normalize(asc + (h - 1) * 30.0) for h in range(1, 13)]

    return {
        'longitudes': longitudes,
        'latitudes': latitudes,
        'speeds': speeds,
        'azimuths': azimuths,
        'ascendant': asc,
        'mc': mc,
        'houses': houses,
    }


def compute_json(json_str):
    """Entry point for Chaquopy on Android: takes JSON string, returns JSON string."""
    data = json.loads(json_str)
    if isinstance(data, list):
        results = []
        for item in data:
            r = compute(
                jd_ut=item['jd_ut'],
                obs_lat=item['lat'],
                obs_lon=item['lon'],
                mag_shift=item.get('mag_shift', 0.0),
                ayanamsha=item.get('ayanamsha', 0.0),
            )
            results.append(sanitize(r))
        return json.dumps(results)
    else:
        result = compute(
            jd_ut=data['jd_ut'],
            obs_lat=data['lat'],
            obs_lon=data['lon'],
            mag_shift=data.get('mag_shift', 0.0),
            ayanamsha=data.get('ayanamsha', 0.0),
        )
        result = sanitize(result)
        return json.dumps(result)


if __name__ == '__main__':
    configure_ephemeris()
    raw = sys.stdin.read()
    print(compute_json(raw))
