#ifndef DIAOTI_SWISSEPH_H
#define DIAOTI_SWISSEPH_H

#ifdef __cplusplus
extern "C" {
#endif

#if defined(_WIN32)
#define DIAOTI_API __declspec(dllexport)
#else
#define DIAOTI_API __attribute__((visibility("default")))
#endif

DIAOTI_API const char* diaoti_version(void);
DIAOTI_API int diaoti_init(
    const char* ephe_path,
    char* error_json,
    int error_capacity
);
DIAOTI_API int diaoti_compute_batch(
    const char* input_json,
    char* output_json,
    int output_capacity,
    char* error_json,
    int error_capacity
);

#ifdef __cplusplus
}
#endif

#endif
