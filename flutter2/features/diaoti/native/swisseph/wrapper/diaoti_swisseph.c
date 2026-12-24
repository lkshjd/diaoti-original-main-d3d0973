#include "diaoti_swisseph.h"

#include "../src/swephexp.h"

#include <math.h>
#include <stdlib.h>
#include <stdio.h>
#include <string.h>

#ifndef DIAOTI_SWISSEPH_VERSION
#define DIAOTI_SWISSEPH_VERSION "0.1.0-dev"
#endif

#define DIAOTI_PLANET_COUNT 11
#define DIAOTI_HOUSE_COUNT 12
#define DIAOTI_SERR_SIZE 256

typedef struct diaoti_request {
    double jd_ut;
    double lat;
    double lon;
    double mag_shift;
    double ayanamsha;
} diaoti_request;

static const int kSwePlanets[7] = {
    SE_SUN,
    SE_MOON,
    SE_MERCURY,
    SE_VENUS,
    SE_MARS,
    SE_JUPITER,
    SE_SATURN
};

static const double kQiPeriod = 10227.1792;
static const double kQiBaseJd = 2442485.166667;
static const double kQiBaseDeg = 230.5;
static const double kQiSpeed = 360.0 / 10227.1792;
static int g_diaoti_initialized = 0;
#define DIAOTI_FLAGS (SEFLG_SWIEPH | SEFLG_SPEED)

static int write_json_message(char* buffer, int capacity, const char* message) {
    if (buffer == NULL || capacity <= 0) {
        return -1;
    }

    const int written = snprintf(buffer, (size_t)capacity, "%s", message);
    if (written < 0 || written >= capacity) {
        if (capacity > 0) {
            buffer[capacity - 1] = '\0';
        }
        return -1;
    }

    return written;
}

static double normalize_deg(double value) {
    double normalized = fmod(value, 360.0);
    if (normalized < 0.0) {
        normalized += 360.0;
    }
    return normalized;
}

static int json_find_number(const char* start, const char* key, double* out_value) {
    const char* key_pos = strstr(start, key);
    char* end_ptr = NULL;

    if (key_pos == NULL) {
        return 0;
    }

    key_pos = strchr(key_pos, ':');
    if (key_pos == NULL) {
        return 0;
    }

    key_pos += 1;
    *out_value = strtod(key_pos, &end_ptr);
    return end_ptr != key_pos;
}

static int parse_request_object(const char* object_start, diaoti_request* request) {
    if (!json_find_number(object_start, "\"jd_ut\"", &request->jd_ut)) {
        return 0;
    }
    if (!json_find_number(object_start, "\"lat\"", &request->lat)) {
        return 0;
    }
    if (!json_find_number(object_start, "\"lon\"", &request->lon)) {
        return 0;
    }
    if (!json_find_number(object_start, "\"mag_shift\"", &request->mag_shift)) {
        request->mag_shift = 0.0;
    }
    if (!json_find_number(object_start, "\"ayanamsha\"", &request->ayanamsha)) {
        request->ayanamsha = 0.0;
    }
    return 1;
}

static const char* find_next_object(const char* cursor) {
    if (cursor == NULL) {
        return NULL;
    }
    return strchr(cursor, '{');
}

static double compute_qi(double jd_ut) {
    return normalize_deg(kQiBaseDeg + kQiSpeed * (jd_ut - kQiBaseJd));
}

static double internal_azimuth_to_display(double internal_azimuth) {
    return normalize_deg(-internal_azimuth - 45.0);
}

static int compute_azimuth(
    double ecl_lon,
    double ecl_lat,
    double dist,
    const diaoti_request* request,
    double* out_azimuth
) {
    double geopos[3] = {request->lon, request->lat, 0.0};
    double xin[3] = {ecl_lon, ecl_lat, dist};
    double xaz[3] = {0.0, 0.0, 0.0};
    const double safe_lat =
        ecl_lat < -89.999 ? -89.999 : (ecl_lat > 89.999 ? 89.999 : ecl_lat);

    xin[1] = safe_lat;
    if (xin[2] < 0.001) {
        xin[2] = 0.001;
    }
    swe_azalt(
        request->jd_ut,
        SE_ECL2HOR,
        geopos,
        0.0,
        15.0,
        xin,
        xaz
    );
    {
        const double internal_azimuth =
            normalize_deg(135.0 - xaz[0] + request->mag_shift);
        *out_azimuth = internal_azimuth_to_display(internal_azimuth);
    }
    return 1;
}

static int append_single_result(
    const diaoti_request* request,
    char* output_json,
    size_t output_capacity,
    size_t* offset,
    int prepend_comma,
    char* error_json,
    int error_capacity
) {
    double longitudes[DIAOTI_PLANET_COUNT];
    double latitudes[DIAOTI_PLANET_COUNT];
    double speeds[DIAOTI_PLANET_COUNT];
    double azimuths[DIAOTI_PLANET_COUNT];
    double houses[DIAOTI_HOUSE_COUNT];
    double xx[6] = {0.0};
    char serr[DIAOTI_SERR_SIZE] = {0};
    double asc = 0.0;
    double mc = 0.0;
    int i = 0;
    int written = 0;

    for (i = 0; i < 7; ++i) {
        if (swe_calc_ut(request->jd_ut, kSwePlanets[i], DIAOTI_FLAGS, xx, serr) < 0) {
            return write_json_message(error_json, error_capacity, serr);
        }
        longitudes[i] = normalize_deg(xx[0] + request->ayanamsha);
        latitudes[i] = xx[1];
        speeds[i] = xx[3];
        compute_azimuth(longitudes[i], latitudes[i], 1.0, request, &azimuths[i]);
    }

    if (swe_calc_ut(request->jd_ut, SE_TRUE_NODE, DIAOTI_FLAGS, xx, serr) < 0) {
        return write_json_message(error_json, error_capacity, serr);
    }
    longitudes[7] = normalize_deg(xx[0] + 180.0 + request->ayanamsha);
    latitudes[7] = 0.0;
    speeds[7] = xx[3];
    compute_azimuth(longitudes[7], 0.0, 0.002569, request, &azimuths[7]);

    longitudes[8] = normalize_deg(xx[0] + request->ayanamsha);
    latitudes[8] = 0.0;
    speeds[8] = xx[3];
    compute_azimuth(longitudes[8], 0.0, 0.002569, request, &azimuths[8]);

    if (swe_calc_ut(request->jd_ut, SE_MEAN_APOG, DIAOTI_FLAGS, xx, serr) < 0) {
        return write_json_message(error_json, error_capacity, serr);
    }
    longitudes[9] = normalize_deg(xx[0] + request->ayanamsha);
    latitudes[9] = xx[1];
    speeds[9] = xx[3];
    compute_azimuth(longitudes[9], latitudes[9], xx[2], request, &azimuths[9]);

    longitudes[10] = normalize_deg(compute_qi(request->jd_ut) + request->ayanamsha);
    latitudes[10] = 0.0;
    speeds[10] = kQiSpeed;
    compute_azimuth(longitudes[10], 0.0, 0.002569, request, &azimuths[10]);

    {
        double cusp_buf[13] = {0.0};
        double ascmc_buf[10] = {0.0};
        if (swe_houses(request->jd_ut, request->lat, request->lon, 'R', cusp_buf, ascmc_buf) != OK) {
            return write_json_message(error_json, error_capacity, serr[0] != '\0' ? serr : "swe_houses failed");
        }
        asc = normalize_deg(ascmc_buf[0]);
        mc = normalize_deg(ascmc_buf[1]);
        for (i = 0; i < DIAOTI_HOUSE_COUNT; ++i) {
            houses[i] = normalize_deg(cusp_buf[i + 1]);
        }
    }

    if (*offset >= output_capacity) {
        return write_json_message(
            error_json,
            error_capacity,
            "{\"code\":\"OUTPUT_BUFFER_TOO_SMALL\",\"message\":\"output buffer offset exceeded capacity\"}"
        );
    }

    written = snprintf(
        output_json + *offset,
        output_capacity - *offset,
        "%s{\"longitudes\":[%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g],"
        "\"latitudes\":[%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g],"
        "\"speeds\":[%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g],"
        "\"azimuths\":[%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g],"
        "\"ascendant\":%.15g,\"mc\":%.15g,"
        "\"houses\":[%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g,%.15g]}",
        prepend_comma ? "," : "",
        longitudes[0], longitudes[1], longitudes[2], longitudes[3], longitudes[4], longitudes[5], longitudes[6], longitudes[7], longitudes[8], longitudes[9], longitudes[10],
        latitudes[0], latitudes[1], latitudes[2], latitudes[3], latitudes[4], latitudes[5], latitudes[6], latitudes[7], latitudes[8], latitudes[9], latitudes[10],
        speeds[0], speeds[1], speeds[2], speeds[3], speeds[4], speeds[5], speeds[6], speeds[7], speeds[8], speeds[9], speeds[10],
        azimuths[0], azimuths[1], azimuths[2], azimuths[3], azimuths[4], azimuths[5], azimuths[6], azimuths[7], azimuths[8], azimuths[9], azimuths[10],
        asc,
        mc,
        houses[0], houses[1], houses[2], houses[3], houses[4], houses[5], houses[6], houses[7], houses[8], houses[9], houses[10], houses[11]
    );

    if (written < 0 || (size_t)written >= output_capacity - *offset) {
        return write_json_message(
            error_json,
            error_capacity,
            "{\"code\":\"OUTPUT_BUFFER_TOO_SMALL\",\"message\":\"output buffer too small for batch result\"}"
        );
    }

    *offset += (size_t)written;
    return 0;
}

const char* diaoti_version(void) {
    return DIAOTI_SWISSEPH_VERSION;
}

int diaoti_init(const char* ephe_path, char* error_json, int error_capacity) {
    static const char* kNoPathError =
        "{\"code\":\"INVALID_INPUT\",\"message\":\"ephe_path was null or empty\"}";

    if (error_json != NULL && error_capacity > 0) {
        error_json[0] = '\0';
    }

    if (ephe_path == NULL || ephe_path[0] == '\0') {
        return write_json_message(error_json, error_capacity, kNoPathError);
    }

    swe_set_ephe_path((char*)ephe_path);
    g_diaoti_initialized = 1;
    return 0;
}

int diaoti_compute_batch(
    const char* input_json,
    char* output_json,
    int output_capacity,
    char* error_json,
    int error_capacity
) {
    static const char* kNoInputError =
        "{\"code\":\"INVALID_INPUT\",\"message\":\"input_json was null\"}";
    static const char* kEmptyResult = "[]";
    static const char* kParseError =
        "{\"code\":\"INVALID_INPUT\",\"message\":\"failed to parse request JSON; expected an array with at least one object containing jd_ut, lat, lon\"}";
    const char* cursor = NULL;
    size_t offset = 0;
    int found_any = 0;
    diaoti_request request;

    if (output_json != NULL && output_capacity > 0) {
        output_json[0] = '\0';
    }
    if (error_json != NULL && error_capacity > 0) {
        error_json[0] = '\0';
    }

    if (input_json == NULL) {
        return write_json_message(error_json, error_capacity, kNoInputError);
    }

    if (!g_diaoti_initialized) {
        return write_json_message(
            error_json,
            error_capacity,
            "{\"code\":\"NOT_INITIALIZED\",\"message\":\"diaoti_init(ephe_path) must be called before diaoti_compute_batch\"}"
        );
    }

    if (input_json[0] == '\0') {
        if (write_json_message(output_json, output_capacity, kEmptyResult) < 0) {
            return write_json_message(
                error_json,
                error_capacity,
                "{\"code\":\"OUTPUT_BUFFER_TOO_SMALL\",\"message\":\"output buffer too small for empty result\"}"
            );
        }
        return 0;
    }

    cursor = find_next_object(input_json);
    if (cursor == NULL) {
        return write_json_message(error_json, error_capacity, kParseError);
    }

    if (output_capacity < 3) {
        return write_json_message(
            error_json,
            error_capacity,
            "{\"code\":\"OUTPUT_BUFFER_TOO_SMALL\",\"message\":\"output buffer too small to start JSON array\"}"
        );
    }

    output_json[offset++] = '[';
    output_json[offset] = '\0';

    while (cursor != NULL) {
        if (!parse_request_object(cursor, &request)) {
            return write_json_message(error_json, error_capacity, kParseError);
        }
        if (append_single_result(
                &request,
                output_json,
                (size_t)output_capacity,
                &offset,
                found_any,
                error_json,
                error_capacity
            ) != 0) {
            return (error_json != NULL && error_json[0] != '\0') ? -1 : 1;
        }
        found_any = 1;
        cursor = find_next_object(cursor + 1);
    }

    if (offset + 2 > (size_t)output_capacity) {
        return write_json_message(
            error_json,
            error_capacity,
            "{\"code\":\"OUTPUT_BUFFER_TOO_SMALL\",\"message\":\"output buffer too small to close JSON array\"}"
        );
    }

    output_json[offset++] = ']';
    output_json[offset] = '\0';
    return 0;
}
