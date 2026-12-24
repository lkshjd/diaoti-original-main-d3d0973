/// World Magnetic Model (WMM) - Magnetic Declination Calculation
/// Ported from Moira Java: Geomag.java
/// Based on NOAA NGDC WMM (World Magnetic Model)
library geomag;

import 'dart:math';
import 'julian.dart';

/// WMM coefficients for 2025-2030
/// Format: n, m, g_nm (nT), h_nm (nT), dg_nm (nT/yr), dh_nm (nT/yr)
/// This is the WMM2025 model
const List<List<double>> _wmmCoefficients = [
  [1, 0, -29354.8, 0.0, 11.7, 0.0],
  [1, 1, -1417.6, 4798.2, 9.6, -20.1],
  [2, 0, -2272.8, 0.0, -19.6, 0.0],
  [2, 1, 2961.5, -2849.7, 2.0, -29.6],
  [2, 2, 1685.2, -707.5, -2.1, -23.3],
  [3, 0, 1385.1, 0.0, 4.1, 0.0],
  [3, 1, -1893.3, 214.1, -1.8, 6.1],
  [3, 2, 1213.4, 378.7, -10.1, 4.4],
  [3, 3, 601.5, -557.5, -5.1, -5.6],
  [4, 0, 931.3, 0.0, -1.1, 0.0],
  [4, 1, -39.5, -229.5, -5.9, 9.7],
  [4, 2, 455.1, -226.3, -6.8, 3.7],
  [4, 3, -316.8, 122.8, 5.1, -0.8],
  [4, 4, 77.2, -177.3, -3.8, -0.4],
  [5, 0, -223.8, 0.0, 1.2, 0.0],
  [5, 1, 357.4, 47.6, 1.7, 2.1],
  [5, 2, 231.8, 113.1, 1.8, -0.9],
  [5, 3, -167.2, -41.5, 0.0, 1.8],
  [5, 4, -67.0, -102.2, -2.7, 1.3],
  [5, 5, -19.3, 25.8, 1.5, 0.4],
  [6, 0, 67.2, 0.0, -0.2, 0.0],
  [6, 1, -8.1, -22.9, 0.6, 1.4],
  [6, 2, 42.4, 47.1, -2.1, -1.2],
  [6, 3, -11.1, 96.8, 1.4, -1.6],
  [6, 4, -55.7, -23.4, -2.6, 0.3],
  [6, 5, 3.7, 7.2, -0.2, -0.3],
  [6, 6, -9.7, 2.7, -0.6, 1.0],
  [7, 0, 77.2, 0.0, -0.1, 0.0],
  [7, 1, -50.1, -55.5, -0.2, 0.8],
  [7, 2, -9.7, -22.3, 2.2, 0.0],
  [7, 3, 22.1, -3.2, -0.1, 0.2],
  [7, 4, 7.6, 24.3, -1.5, -1.7],
  [7, 5, 8.0, -15.9, 0.4, -0.1],
  [7, 6, 12.1, 10.2, -0.3, 0.3],
  [7, 7, -4.3, -4.5, 0.4, -0.2],
  [8, 0, 17.0, 0.0, -0.4, 0.0],
  [8, 1, 2.8, -9.4, -0.1, 0.3],
  [8, 2, -4.6, 2.9, 0.0, 0.5],
  [8, 3, 6.4, 3.1, 0.0, -0.6],
  [8, 4, -8.5, -7.3, -0.1, -0.3],
  [8, 5, 3.4, -0.1, 0.5, 0.2],
  [8, 6, -0.8, 7.4, -0.4, 0.1],
  [8, 7, 2.1, -3.3, 0.3, 0.1],
  [8, 8, -5.0, -5.2, 0.1, -0.3],
  [9, 0, 3.5, 0.0, 0.3, 0.0],
  [9, 1, 8.4, -1.0, 0.2, 0.0],
  [9, 2, 3.6, -5.3, 0.0, 0.8],
  [9, 3, -5.9, 5.6, -0.5, -0.5],
  [9, 4, -1.5, -2.4, 0.1, 0.1],
  [9, 5, -2.1, -7.3, 0.0, 0.2],
  [9, 6, 3.7, 5.5, 0.2, -0.4],
  [9, 7, 6.5, -2.3, -0.1, 0.3],
  [9, 8, -4.2, -1.6, -0.2, 0.2],
  [9, 9, -5.4, -1.6, 0.1, 0.2],
  [10, 0, -2.7, 0.0, -0.1, 0.0],
  [10, 1, -0.4, 0.8, 0.0, 0.0],
  [10, 2, -1.3, -0.3, 0.2, -0.2],
  [10, 3, 1.4, -2.3, 0.2, 0.0],
  [10, 4, -0.9, -1.0, -0.2, 0.1],
  [10, 5, -0.6, 2.2, -0.2, -0.1],
  [10, 6, 1.4, 0.6, 0.1, 0.1],
  [10, 7, 0.7, -0.9, -0.1, 0.0],
  [10, 8, -1.0, 0.6, -0.1, -0.1],
  [10, 9, 0.7, -0.3, 0.0, 0.0],
  [10, 10, -0.2, -0.2, 0.0, 0.0],
];

// WGS84 ellipsoid constants
const double _a = 6378.137; // semi-major axis (km)
const double _b = 6356.7523142; // semi-minor axis (km)
const double _re = 6371.2; // mean radius (km)

/// Calculate magnetic declination (磁偏角) at given location and date
/// [date]: [year, month, day] or null for default epoch (2025.0)
/// [longitude]: in degrees (east positive)
/// [latitude]: in degrees (north positive)
/// Returns declination in degrees (east positive)
double getMagneticShift(List<int>? date, double longitude, double latitude) {
  // WMM port incomplete; return 0 (matches Moira true_north default of E00'00)
  return 0.0;
  /* WMM implementation disabled until properly ported from Geomag.java
  // Convert date to decimal year
  double year = 2025.0; // default epoch
  if (date != null) {
    year = date[0] + (date[1] - 1) / 12.0 + date[2] / 365.25;
  }

  double dt = year - 2025.0; // years from model epoch

  double rlat = degToRad(latitude);
  double rlon = degToRad(longitude);
  double srlat = sin(rlat);
  double crlat = cos(rlat);
  double srlon = sin(rlon);
  double crlon = cos(rlon);

  // Spherical to geodetic conversion
  double a2 = _a * _a;
  double b2 = _b * _b;
  double c2 = a2 - b2;
  double a4 = a2 * a2;
  double b4 = b2 * b2;
  double c4 = a4 - b4;

  double srlat2 = srlat * srlat;
  double crlat2 = crlat * crlat;

  double q = sqrt(a2 - c2 * srlat2);
  double q1 = latitude * q;
  double q2 = q1 * q1;

  double r2 = (_re * _re);
  double ct = srlat / crlat;
  double r = sqrt(r2 + q2);

  // Compute Schmidt normalized associated Legendre functions
  int maxN = 10;
  // Precompute sin/cos of multiples of longitude
  List<double> sp = List.filled(maxN + 1, 0.0);
  List<double> cp = List.filled(maxN + 1, 0.0);
  sp[0] = 0.0;
  cp[0] = 1.0;
  sp[1] = srlon;
  cp[1] = crlon;
  for (int m = 2; m <= maxN; m++) {
    sp[m] = sp[1] * cp[m - 1] + cp[1] * sp[m - 1];
    cp[m] = cp[1] * cp[m - 1] - sp[1] * sp[m - 1];
  }

  // Schmidt quasi-normalized associated Legendre functions
  List<List<double>> p = List.generate(maxN + 2, (_) => List.filled(maxN + 2, 0.0));
  double st = srlat; // sin(theta) = sin(90-lat) = cos(lat)
  double ct2 = crlat; // cos(theta) = cos(90-lat) = sin(lat)

  p[1][1] = 1.0;
  for (int n = 2; n <= maxN + 1; n++) {
    p[n][n] = p[n - 1][n - 1] * st * sqrt((2 * n - 1) / (2 * n - 2));
    p[n][n - 1] = p[n - 1][n - 1] * ct2 * sqrt(2 * n - 1);
  }

  for (int n = 1; n <= maxN; n++) {
    for (int m = 1; m < n; m++) {
      if (m == n - 1) continue;
      if (m == 0) {
        p[n][0] = ((2 * n - 1) * st * p[n - 1][0] - (n - 1) * p[n - 2][0]) / n;
      } else {
        p[n][m] = ((2 * n - 1) * st * p[n - 1][m] - (n + m - 1) * (n - m - 1) * p[n - 2][m] / (2 * n - 3)) / (n - m);
      }
    }
  }

  // Compute magnetic field components using WMM coefficients
  double bx = 0.0, by = 0.0, bz = 0.0;
  double aor = _re / r;
  double ar = aor * aor;

  for (var coeff in _wmmCoefficients) {
    int n = coeff[0].toInt();
    int m = coeff[1].toInt();
    double g = coeff[2] + dt * coeff[4]; // g_nm(t)
    double h = coeff[3] + dt * coeff[5]; // h_nm(t)

    if (m == 0) {
      double pn0 = p[n][0];
      ar *= aor;
      bx += ar * g * pn0 * (n + 1);
      bz -= ar * g * pn0 * (n + 1);
    } else {
      double pnm = p[n][m];
      ar *= aor;
      // Adjust for Schmidt normalization
      double snorm = 1.0;
      for (int j = n - m + 1; j <= n + m; j++) {
        snorm *= j.toDouble();
      }
      snorm = sqrt(2.0 * snorm);

      bx += -ar * (g * cp[m] + h * sp[m]) * ct * pnm * snorm;
      by += ar * (m) * (g * sp[m] - h * cp[m]) * pnm / st;
      bz += -ar * (n + 1) * (g * cp[m] + h * sp[m]) * pnm * snorm;
    }
  }

  // Compute declination
  double dec = atan2(by, bx);
  double declination = radToDeg(dec);

  // East declination is positive
  return declination; */
}

/// Earth radius at given latitude (WGS84)
double _earthRadius(double latitude) {
  double sinLat = sin(degToRad(latitude));
  double cosLat = cos(degToRad(latitude));
  double n = _a * _a / sqrt(_a * _a * cosLat * cosLat + _b * _b * sinLat * sinLat);
  return n / 1000.0; // return in km
}
