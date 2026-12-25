#ifndef QCloudSPMLinkShim_h
#define QCloudSPMLinkShim_h

#ifdef __cplusplus
extern "C" {
#endif

// SwiftPM compiles the shim in the host configuration, including for Release binaries.
int QCloudIsDebug(void);

#ifdef __cplusplus
}
#endif
#endif
