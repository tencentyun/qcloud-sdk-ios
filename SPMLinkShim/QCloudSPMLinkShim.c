#include "QCloudSPMLinkShim.h"

// SwiftPM compiles this target in the consumer's configuration.
int QCloudIsDebug(void) {
#ifdef QCLOUD_SPM_DEBUG
    return 1;
#else
    return 0;
#endif
}
