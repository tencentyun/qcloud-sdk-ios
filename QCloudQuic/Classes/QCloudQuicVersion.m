#import "QCloudQuicVersion.h"
NSString * const QCloudQuicModuleVersion = @"6.5.9";
NSString * const QCloudQuicModuleName = @"QCloudQuic";
@interface QCloudQCloudQuicLoad : NSObject
@end

@implementation QCloudQCloudQuicLoad
+ (NSString *)moduleName {
    return QCloudQuicModuleName;
}
+ (NSString *)moduleVersion {
    return QCloudQuicModuleVersion;
}
@end
