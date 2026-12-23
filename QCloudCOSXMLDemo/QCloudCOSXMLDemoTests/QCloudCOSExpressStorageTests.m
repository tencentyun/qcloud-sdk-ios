//
//  QCloudCOSExpressStorageTests.m
//  QCloudCOSXMLDemoTests
//
//  Express 系列与冷存储上传测试（newcos 环境）
//
//  环境说明：
//  - Express 系列（EXPRESS / MAZ_EXPRESS / EXPRESS_LITE / MAZ_EXPRESS_LITE）：白名单，仅支持 newcos
//  - 冷存储（COLD / MAZ_COLD）：白名单，newcos 和老 COS 均支持（本文件覆盖 newcos 侧，老 COS 侧见 QCloudCOSTransferTests）
//  - Express 支持地域：COS Express（TLC）新加坡单 AZ；COS Express Lite（多AZ）（QLC）广州
//  - 该 appid 的 newcos 桶域名不会自动劫持，需将桶域名通过 hosts 指向 newcos 集群 IP，
//    否则请求落到通用接入层，会出现分片上传 500、存储类型降级等问题。
//
//  使用前提：
//  在 key.json 的 "newcos" 子对象中配置加白账号与 bucket（参考老 COS 配置方式）：
//  {
//    "newcos": {
//      "secretID": "...", "secretKey": "...", "appId": "1324958141",
//      "bucketSingapore": "...",
//      "bucketGuangzhou": "..."
//    }
//  }
//  bucketSingapore 用于新加坡单 AZ：EXPRESS / COLD；
//  bucketGuangzhou 用于广州多 AZ：MAZ_EXPRESS_LITE / MAZ_COLD。
//  基础配置缺失时用例自动 XCTSkip。
//

#import <XCTest/XCTest.h>
#import <QCloudCOSXML/QCloudCOSXML.h>
#import "QCloudTestTempVariables.h"
#import "QCloudCOSXMLTestUtility.h"
#import "SecretStorage.h"

#pragma mark - newcos 环境配置（key.json "newcos" 子对象，参考老 COS 方式）

// 加白 bucket 地域（公开信息，bucket 名与凭证从 SecretStorage 读取）
static NSString * const kNewCOSRegionSingapore = @"ap-singapore";   // TLC 单AZ：EXPRESS；多AZ：COLD
static NSString * const kNewCOSRegionGuangzhou = @"ap-guangzhou";   // QLC 多AZ：MAZ_EXPRESS_LITE / MAZ_COLD

static NSString * const kNewCOSServiceKey = @"NewCOSService";

@interface QCloudCOSExpressStorageTests : XCTestCase <QCloudSignatureProvider>
@property (nonatomic, strong) NSMutableArray *tempFilePathArray;
@end

@implementation QCloudCOSExpressStorageTests

- (void)setUp {
    [super setUp];
    self.tempFilePathArray = [[NSMutableArray alloc] init];
    SecretStorage *secrets = [SecretStorage sharedInstance];
    if (secrets.newcosSecretID.length == 0 || secrets.newcosSecretKey.length == 0 ||
        secrets.newcosBucketSingapore.length == 0 || secrets.newcosBucketGuangzhou.length == 0) {
        XCTSkip(@"newcos 测试环境未配置：请在 key.json 的 newcos 子对象中填入加白账号与 bucket 信息");
    }
    [self registerNewCOSService];
}

- (void)tearDown {
    [super tearDown];
    NSFileManager *manager = [NSFileManager defaultManager];
    for (NSString *tempFilePath in self.tempFilePathArray) {
        if ([manager fileExistsAtPath:tempFilePath]) {
            [manager removeItemAtPath:tempFilePath error:nil];
        }
    }
}

- (void)registerNewCOSService {
    if ([QCloudCOSXMLService hasCosxmlServiceForKey:kNewCOSServiceKey]) {
        return;
    }
    QCloudServiceConfiguration *configuration = [QCloudServiceConfiguration new];
    configuration.appID = [SecretStorage sharedInstance].newcosAppID;
    configuration.signatureProvider = self;
    QCloudCOSXMLEndPoint *endpoint = [[QCloudCOSXMLEndPoint alloc] init];
    endpoint.useHTTPS = YES;
    endpoint.regionName = kNewCOSRegionSingapore;
    configuration.endpoint = endpoint;
    [QCloudCOSXMLService registerCOSXMLWithConfiguration:configuration withKey:kNewCOSServiceKey];
    [QCloudCOSTransferMangerService registerCOSTransferMangerWithConfiguration:configuration withKey:kNewCOSServiceKey];
}

- (void)signatureWithFields:(QCloudSignatureFields *)fileds
                    request:(QCloudBizHTTPRequest *)request
                 urlRequest:(NSMutableURLRequest *)urlRequst
                  compelete:(QCloudHTTPAuthentationContinueBlock)continueBlock {
    QCloudCredential *credential = [QCloudCredential new];
    credential.secretID = [SecretStorage sharedInstance].newcosSecretID;
    credential.secretKey = [SecretStorage sharedInstance].newcosSecretKey;
    QCloudAuthentationV5Creator *creator = [[QCloudAuthentationV5Creator alloc] initWithCredential:credential];
    QCloudSignature *signature = [creator signatureForData:urlRequst];
    continueBlock(signature, nil);
}

#pragma mark - tool

- (NSString *)tempFileWithSize:(int)size {
    NSString *filePath = QCloudPathJoin(QCloudTempDir(), [NSUUID UUID].UUIDString);
    if (!QCloudFileExist(filePath)) {
        [[NSFileManager defaultManager] createFileAtPath:filePath contents:[NSData data] attributes:nil];
    }
    NSFileHandle *handler = [NSFileHandle fileHandleForWritingAtPath:filePath];
    [handler truncateFileAtOffset:size];
    [handler closeFile];
    [self.tempFilePathArray addObject:filePath];
    return filePath;
}

/// 分块上传 + HeadObject 读取验证：一次覆盖「携带存储类型上传」与「枚举正确透出」。
/// expected 为服务端实际存储类型；广州多 AZ 桶会把 EXPRESS_LITE 提升为 MAZ_EXPRESS_LITE。
- (void)uploadAndVerifyStorageClass:(QCloudCOSStorageClass)storageClass
                             bucket:(NSString *)bucket
                             region:(NSString *)region
                           expected:(NSString *)expected
                        description:(NSString *)description {
    QCloudCOSXMLUploadObjectRequest *put = [QCloudCOSXMLUploadObjectRequest new];
    NSURL *url = [NSURL fileURLWithPath:[self tempFileWithSize:3 * 1024 * 1024]];
    put.body = url;
    put.object = [NSUUID UUID].UUIDString;
    put.bucket = bucket;
    put.regionName = region;
    put.storageClass = storageClass;
    XCTestExpectation *exp = [self expectationWithDescription:description];
    [put setFinishBlock:^(QCloudUploadObjectResult *result, NSError *error) {
        XCTAssertNil(error, @"%@ 上传失败: %@", description, error.localizedDescription);
        XCTAssertNotNil(result);
        XCTAssertNotNil(result.location);
        if (error || !result) {
            [exp fulfill];
            return;
        }

        QCloudHeadObjectRequest *head = [QCloudHeadObjectRequest new];
        head.bucket = put.bucket;
        head.regionName = put.regionName;
        head.object = put.object;
        [head setFinishBlock:^(NSDictionary *headers, NSError *headError) {
            XCTAssertNil(headError, @"%@ HeadObject 失败", description);
            NSString *actual = headers[@"x-cos-storage-class"];
            // COS 对 STANDARD 可能省略响应头；其余存储类型应原样透出
            XCTAssertEqualObjects((actual ?: @"STANDARD").uppercaseString, expected.uppercaseString,
                                  @"%@ 存储类型透出不符", description);
            [exp fulfill];
        }];
        [[QCloudCOSXMLService cosxmlServiceForKey:kNewCOSServiceKey] HeadObject:head];
    }];
    [[QCloudCOSTransferMangerService costransfermangerServiceForKey:kNewCOSServiceKey] UploadObject:put];
    [self waitForExpectationsWithTimeout:200 handler:nil];
}

#pragma mark - 桶形态 ↔ 存储类型用例（国内站）

// 新加坡单 AZ 桶：EXPRESS / COLD；广州多 AZ 桶：EXPRESS_LITE（提升为 MAZ_EXPRESS_LITE）/ MAZ_EXPRESS_LITE / MAZ_COLD。
// MAZ_EXPRESS 由 QCloudCOSXMLBaseTests 的枚举转换用例覆盖（当前自测桶未提供该能力的组合）。

- (void)testNewCOSMultiUploadWithExpress {
    [self uploadAndVerifyStorageClass:QCloudCOSStorageEXPRESS
                               bucket:[SecretStorage sharedInstance].newcosBucketSingapore
                               region:kNewCOSRegionSingapore
                             expected:@"EXPRESS"
                          description:@"EXPRESS 分块上传"];
}

- (void)testNewCOSMultiUploadWithExpressLite {
    [self uploadAndVerifyStorageClass:QCloudCOSStorageEXPRESS_LITE
                               bucket:[SecretStorage sharedInstance].newcosBucketGuangzhou
                               region:kNewCOSRegionGuangzhou
                             expected:@"MAZ_EXPRESS_LITE"
                          description:@"EXPRESS_LITE 分块上传（多 AZ 桶提升）"];
}

- (void)testNewCOSMultiUploadWithMazExpressLite {
    [self uploadAndVerifyStorageClass:QCloudCOSStorageMAZ_EXPRESS_LITE
                               bucket:[SecretStorage sharedInstance].newcosBucketGuangzhou
                               region:kNewCOSRegionGuangzhou
                             expected:@"MAZ_EXPRESS_LITE"
                          description:@"MAZ_EXPRESS_LITE 分块上传"];
}

- (void)testNewCOSMultiUploadWithCold {
    [self uploadAndVerifyStorageClass:QCloudCOSStorageCOLD
                               bucket:[SecretStorage sharedInstance].newcosBucketSingapore
                               region:kNewCOSRegionSingapore
                             expected:@"COLD"
                          description:@"COLD 分块上传（newcos）"];
}

- (void)testNewCOSMultiUploadWithMazCold {
    [self uploadAndVerifyStorageClass:QCloudCOSStorageMAZ_COLD
                               bucket:[SecretStorage sharedInstance].newcosBucketGuangzhou
                               region:kNewCOSRegionGuangzhou
                             expected:@"MAZ_COLD"
                          description:@"MAZ_COLD 分块上传（newcos）"];
}

@end
