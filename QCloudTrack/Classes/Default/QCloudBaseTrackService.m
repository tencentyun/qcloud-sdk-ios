//
//  QCloudBaseTrackService.m
//  QCloudTrack
//
//  Created by garenwang on 2023/12/18.
//

#import "QCloudBaseTrackService.h"
#import "QCloudSPMLinkShim.h"

@implementation QCloudBaseTrackService
- (BOOL)isDebug {
    return QCloudIsDebug();
}

- (void)reportWithEventCode:(NSString *)eventCode params:(NSDictionary *)params{
    
}
@end
