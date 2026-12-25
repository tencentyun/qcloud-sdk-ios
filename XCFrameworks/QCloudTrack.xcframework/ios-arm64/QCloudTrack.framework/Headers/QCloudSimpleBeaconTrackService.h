#if __has_include(<QCloudTrackBeacon/QCloudTrackBeacon.h>)
//
//  QCloudSimpleBeaconTrackService.h
//  QCloudTrack
//
//  Created by garenwang on 2023/12/27.
//

#import "QCloudBeaconTrackService.h"

NS_ASSUME_NONNULL_BEGIN

@interface QCloudSimpleBeaconTrackService : QCloudBeaconTrackService

+(QCloudSimpleBeaconTrackService *)service;

@end

NS_ASSUME_NONNULL_END

#endif
