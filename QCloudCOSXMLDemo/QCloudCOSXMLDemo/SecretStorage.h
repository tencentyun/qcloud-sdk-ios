//
//  SecretStorage.h
//  QCloudCOSXMLDemoTests
//
//  Created by karisli(李雪) on 2019/1/22.
//  Copyright © 2019 Tencent. All rights reserved.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface SecretStorage : NSObject
+ (instancetype)sharedInstance;

@property (nonatomic, copy) NSString *appID;
@property (nonatomic, copy) NSString *secretID;
@property (nonatomic, copy) NSString *secretKey;
@property (nonatomic, copy) NSString *uin;
@property (nonatomic, copy) NSString *region;

/// newcos 环境配置（读取 key.json 中 "newcos" 子对象，未配置时各属性为 nil）
@property (nonatomic, copy) NSString *newcosAppID;
@property (nonatomic, copy) NSString *newcosSecretID;
@property (nonatomic, copy) NSString *newcosSecretKey;
/// newcos 加白 bucket：新加坡 AZ（COLD，TLC Express 测试用）
@property (nonatomic, copy) NSString *newcosBucketSingapore;
/// newcos 加白 bucket：广州多 AZ（QLC，MAZ_EXPRESS_LITE / MAZ_COLD 测试用）
@property (nonatomic, copy) NSString *newcosBucketGuangzhou;
@end

NS_ASSUME_NONNULL_END
