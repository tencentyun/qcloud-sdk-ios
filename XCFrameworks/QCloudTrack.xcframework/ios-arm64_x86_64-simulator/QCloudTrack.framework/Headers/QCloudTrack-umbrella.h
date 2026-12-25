#ifdef __OBJC__
#import <UIKit/UIKit.h>
#else
#ifndef FOUNDATION_EXPORT
#if defined(__cplusplus)
#define FOUNDATION_EXPORT extern "C"
#else
#define FOUNDATION_EXPORT extern
#endif
#endif
#endif

#import "QCloudBaseTrackService.h"
#import "QCloudIReport.h"
#import "QCloudTrack.h"
#import "QCloudTrackConstants.h"
#import "QCloudTrackService.h"
#import "QCloudTrackNetworkUtils.h"
#import "QCloudTrackVersion.h"

FOUNDATION_EXPORT double QCloudTrackVersionNumber;
FOUNDATION_EXPORT const unsigned char QCloudTrackVersionString[];

#import "QCloudBeaconTrackService.h"
#import "QCloudSimpleBeaconTrackService.h"
#import "QCloudTrackBeacon.h"
#import "QCloudClsLifecycleCredentialProvider.h"
#import "QCloudClsSessionCredentials.h"
#import "QCloudCLSTrackService.h"
#import "QCloudTrackCLS.h"
