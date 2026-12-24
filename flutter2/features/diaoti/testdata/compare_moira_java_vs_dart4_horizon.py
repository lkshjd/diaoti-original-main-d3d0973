#!/usr/bin/env python3
"""
Compare chart-face degrees between original Moira Java conventions and current dart4.

Checks both:
- 黄道静盘盘面度数
- 地平动盘盘面度数

Reference:
- Ecliptic chart degree: normalize(315 - ecl_lon)
- Horizon chart degree : normalize(135 - swe_az + mag_shift)
"""

from __future__ import annotations

import json
import os
from dataclasses import dataclass
from typing import Iterable

import swisseph as swe


FLAGS = swe.FLG_SWIEPH | swe.FLG_SPEED
SWE_PLANETS = [
    swe.SUN,
    swe.MOON,
    swe.MERCURY,
    swe.VENUS,
    swe.MARS,
    swe.JUPITER,
    swe.SATURN,
]
PLANET_NAMES = ["日", "月", "水", "金", "火", "木", "土", "罗", "计", "孛", "气"]

QI_PERIOD = 10227.1792
QI_BASE_JD = 2442485.166667
QI_BASE_DEG = 230.5
QI_SPEED = 360.0 / QI_PERIOD


def normalize(d: float) -> float:
    return ((d % 360.0) + 360.0) % 360.0


def circular_diff(a: float, b: float) -> float:
    d = abs(normalize(a) - normalize(b))
    return min(d, 360.0 - d)


def julian_day_ut(y: int, m: int, d: int, hh: int, mm: int, ss: int = 0) -> float:
    if m <= 2:
        y -= 1
        m += 12
    a = int(y / 100)
    b = 2 - a + int(a / 4)
    return (
        int(365.25 * (y + 4716))
        + int(30.6001 * (m + 1))
        + d
        + (hh + mm / 60 + ss / 3600) / 24
        + b
        - 1524.5
    )


def compute_planet(jd_ut: float, swe_id: int) -> tuple[float, float, float]:
    xx, _ = swe.calc_ut(jd_ut, swe_id, FLAGS)
    return normalize(xx[0]), xx[1], xx[3]


def compute_true_node(jd_ut: float) -> tuple[float, float]:
    xx, _ = swe.calc_ut(jd_ut, swe.TRUE_NODE, FLAGS)
    return normalize(xx[0]), xx[3]


def compute_bo(jd_ut: float) -> tuple[float, float]:
    xx, _ = swe.calc_ut(jd_ut, swe.MEAN_APOG, FLAGS)
    return normalize(xx[0]), xx[3]


def compute_qi(jd_ut: float) -> float:
    return normalize(QI_BASE_DEG + QI_SPEED * (jd_ut - QI_BASE_JD))


def ecliptic_chart_deg(ecl_lon: float) -> float:
    return normalize(315.0 - ecl_lon)


def swe_raw_azimuth(ecl_lon: float, ecl_lat: float, dist: float, jd_ut: float, lon: float, lat: float) -> float:
    geo = [lon, lat, 0.0]
    xin = [ecl_lon, max(-89.999, min(89.999, ecl_lat)), max(dist, 0.001)]
    az, _true_alt, _app_alt = swe.azalt(jd_ut, swe.ECL2HOR, geo, 0.0, 15.0, xin)
    return normalize(az)


def horizon_chart_deg(sw_az: float, mag_shift: float) -> float:
    return normalize(135.0 - sw_az + mag_shift)


@dataclass(frozen=True)
class Case:
    name: str
    y: int
    m: int
    d: int
    hh: int
    mm: int
    lon: float
    lat: float
    mag_shift: float = 0.0

    @property
    def jd_ut(self) -> float:
        return julian_day_ut(self.y, self.m, self.d, self.hh, self.mm, 0)


DEFAULT_CASES: list[Case] = [
    Case("beijing_sample", 2026, 6, 23, 0, 14, 116.4, 39.9),
    Case("urumqi_sample", 2026, 6, 15, 17, 58, 87.6, 43.8),
    Case("shanghai_sample", 2026, 6, 22, 10, 30, 121.47, 31.23),
    Case("guangzhou_sample", 2026, 6, 22, 10, 30, 113.27, 23.13),
]


def compute_case(case: Case) -> list[dict]:
    rows: list[dict] = []
    longitudes: list[float] = []
    latitudes: list[float] = []

    for swe_id in SWE_PLANETS:
        lon, lat, _spd = compute_planet(case.jd_ut, swe_id)
        longitudes.append(lon)
        latitudes.append(lat)

    rahu_lon, _rahu_spd = compute_true_node(case.jd_ut)
    bo_lon, _bo_spd = compute_bo(case.jd_ut)
    qi_lon = compute_qi(case.jd_ut)

    longitudes.extend([normalize(rahu_lon + 180.0), rahu_lon, bo_lon, qi_lon])
    latitudes.extend([0.0, 0.0, 0.0, 0.0])

    for i, name in enumerate(PLANET_NAMES):
        ecl_java = ecliptic_chart_deg(longitudes[i])
        ecl_dart4 = ecliptic_chart_deg(longitudes[i])
        raw_az = swe_raw_azimuth(
            longitudes[i],
            latitudes[i],
            0.002569 if i >= 7 else 1.0,
            case.jd_ut,
            case.lon,
            case.lat,
        )
        hor_java = horizon_chart_deg(raw_az, case.mag_shift)
        hor_dart4 = horizon_chart_deg(raw_az, case.mag_shift)
        rows.append(
            {
                "name": name,
                "ecliptic_java_deg": ecl_java,
                "ecliptic_dart4_deg": ecl_dart4,
                "ecliptic_diff_deg": circular_diff(ecl_java, ecl_dart4),
                "raw_swe_az": raw_az,
                "horizon_java_deg": hor_java,
                "horizon_dart4_deg": hor_dart4,
                "horizon_diff_deg": circular_diff(hor_java, hor_dart4),
            }
        )

    return rows


def summarize(cases: Iterable[Case]) -> dict:
    summary: dict[str, dict] = {}
    case_outputs: list[dict] = []
    for case in cases:
        rows = compute_case(case)
        case_outputs.append({"case": case.__dict__, "jd_ut": case.jd_ut, "rows": rows})
        for row in rows:
            entry = summary.setdefault(
                row["name"],
                {
                    "max_ecliptic_diff": -1.0,
                    "max_horizon_diff": -1.0,
                    "case_ecliptic": None,
                    "case_horizon": None,
                },
            )
            if row["ecliptic_diff_deg"] > entry["max_ecliptic_diff"]:
                entry["max_ecliptic_diff"] = row["ecliptic_diff_deg"]
                entry["case_ecliptic"] = case.name
            if row["horizon_diff_deg"] > entry["max_horizon_diff"]:
                entry["max_horizon_diff"] = row["horizon_diff_deg"]
                entry["case_horizon"] = case.name
    return {"summary": summary, "cases": case_outputs}


def main() -> None:
    ephe_path = os.environ.get("DIAOTI_SWISSEPH_EPHE_PATH")
    if ephe_path:
        swe.set_ephe_path(ephe_path)

    result = summarize(DEFAULT_CASES)

    print("=== Moira Java vs dart4 chart-face degree comparison ===")
    print("Reference formulas:")
    print("  Ecliptic: normalize(315 - ecl_lon)")
    print("  Horizon : normalize(135 - swe_az + mag_shift)")
    print()

    print("=== Max diff by star ===")
    for name in PLANET_NAMES:
        item = result["summary"][name]
        print(
            f"{name:>2} "
            f"eclDiff={item['max_ecliptic_diff']:.6f} case={item['case_ecliptic']} "
            f"horDiff={item['max_horizon_diff']:.6f} case={item['case_horizon']}"
        )

    print()
    print("=== Detailed per case ===")
    for case_data in result["cases"]:
        c = case_data["case"]
        print(
            f"[{c['name']}] {c['y']:04d}-{c['m']:02d}-{c['d']:02d} "
            f"{c['hh']:02d}:{c['mm']:02d} lon={c['lon']} lat={c['lat']} jd_ut={case_data['jd_ut']:.9f}"
        )
        for row in case_data["rows"]:
            print(
                f"  {row['name']:>2} "
                f"eclJava={row['ecliptic_java_deg']:.6f} "
                f"eclDart4={row['ecliptic_dart4_deg']:.6f} "
                f"eclDiff={row['ecliptic_diff_deg']:.6f} | "
                f"horJava={row['horizon_java_deg']:.6f} "
                f"horDart4={row['horizon_dart4_deg']:.6f} "
                f"horDiff={row['horizon_diff_deg']:.6f}"
            )
        print()

    out_path = os.path.join(os.path.dirname(__file__), "moira_java_vs_dart4_horizon_report.json")
    with open(out_path, "w", encoding="utf-8") as f:
        json.dump(result, f, ensure_ascii=False, indent=2)
    print(f"JSON report written to: {out_path}")


if __name__ == "__main__":
    main()
