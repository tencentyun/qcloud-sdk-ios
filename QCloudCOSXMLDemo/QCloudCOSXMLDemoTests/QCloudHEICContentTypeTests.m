//
//  QCloudHEICContentTypeTests.m
//  QCloudCOSXMLDemoTests
//

#import <XCTest/XCTest.h>
#import <UIKit/UIKit.h>
#import <QCloudCOSXML/QCloudCOSXML.h>
#import "SecretStorage.h"

static NSString * const kHEICBucket = @"heic-content-type-test-1253960454";
static NSString * const kHEICRegion = @"ap-beijing";
static NSString * const kHEICServiceKey = @"HEICPolicyService";

@interface QCloudHEICTestSignatureProvider : NSObject <QCloudSignatureProvider>
@property (nonatomic, strong) QCloudCredential *credential;
@end

@implementation QCloudHEICTestSignatureProvider
- (void)signatureWithFields:(QCloudSignatureFields *)fields
                    request:(QCloudBizHTTPRequest *)request
                 urlRequest:(NSMutableURLRequest *)urlRequest
                  compelete:(QCloudHTTPAuthentationContinueBlock)continueBlock {
    QCloudAuthentationV5Creator *creator = [[QCloudAuthentationV5Creator alloc] initWithCredential:self.credential];
    continueBlock([creator signatureForData:urlRequest], nil);
}
@end

@interface QCloudHEICContentTypeTests : XCTestCase
@property (nonatomic, strong) QCloudCOSTransferMangerService *heicTransferManager;
@end

@implementation QCloudHEICContentTypeTests

- (void)tearDown {
    if (self.heicTransferManager) {
        [QCloudCOSTransferMangerService removeTransferMangerServiceWithKey:kHEICServiceKey];
        self.heicTransferManager = nil;
    }
    [super tearDown];
}

#pragma mark - HEIC Content-Type 真实上传测试

- (QCloudCOSTransferMangerService *)heicTestTransferManager {
    if (self.heicTransferManager) {
        return self.heicTransferManager;
    }

    SecretStorage *secrets = [SecretStorage sharedInstance];
    BOOL valid = secrets.secretID.length > 0 &&
                 secrets.secretKey.length > 0 &&
                 [secrets.appID isEqualToString:@"1253960454"] &&
                 [secrets.region isEqualToString:kHEICRegion];
    XCTAssertTrue(valid, @"请在 key.json 中配置固定测试桶对应的账号和地域");
    if (!valid) {
        return nil;
    }
    QCloudHEICTestSignatureProvider *provider = [QCloudHEICTestSignatureProvider new];
    provider.credential = [QCloudCredential new];
    provider.credential.secretID = secrets.secretID;
    provider.credential.secretKey = secrets.secretKey;

    QCloudServiceConfiguration *configuration = [QCloudServiceConfiguration new];
    configuration.appID = secrets.appID;
    configuration.signatureProvider = provider;
    QCloudCOSXMLEndPoint *endpoint = [QCloudCOSXMLEndPoint new];
    endpoint.useHTTPS = YES;
    endpoint.regionName = secrets.region;
    configuration.endpoint = endpoint;
    self.heicTransferManager = [QCloudCOSTransferMangerService registerCOSTransferMangerWithConfiguration:configuration withKey:kHEICServiceKey];
    return self.heicTransferManager;
}

- (NSURL *)heicImageURL {
    NSURL *imageURL = [[NSBundle bundleForClass:self.class] URLForResource:@"test-multipart" withExtension:@"heic"];
    XCTAssertNotNil(imageURL, @"未找到 test-multipart.heic 测试图片");
    if (imageURL) {
        XCTAssertNotNil([UIImage imageWithContentsOfFile:imageURL.path], @"test-multipart.heic 无法解码");
    }
    return imageURL;
}

- (void)verifyHEICObject:(NSString *)object contentType:(NSString *)contentType size:(NSUInteger)size {
    QCloudCOSXMLService *service = self.heicTransferManager.cosService;
    QCloudHeadObjectRequest *head = [QCloudHeadObjectRequest new];
    head.bucket = kHEICBucket;
    head.object = object;
    XCTestExpectation *headExpectation = [self expectationWithDescription:@"HEIC HeadObject"];
    __block NSString *versionID = nil;
    [head setFinishBlock:^(NSDictionary *headers, NSError *error) {
        XCTAssertNil(error, @"HeadObject 失败：%@", error);
        NSHTTPURLResponse *response = headers.__originHTTPURLResponse__;
        XCTAssertNotNil(response, @"HeadObject 原始 HTTP 响应为空");
        XCTAssertEqualObjects(response.MIMEType, contentType);
        XCTAssertEqual(response.expectedContentLength, (long long)size);
        versionID = headers[@"x-cos-version-id"] ?: headers[@"X-Cos-Version-Id"];
        [headExpectation fulfill];
    }];
    [service HeadObject:head];
    [self waitForExpectationsWithTimeout:80 handler:nil];

    QCloudDeleteObjectRequest *deleteRequest = [QCloudDeleteObjectRequest new];
    deleteRequest.bucket = kHEICBucket;
    deleteRequest.object = object;
    deleteRequest.versionID = versionID;
    XCTestExpectation *deleteExpectation = [self expectationWithDescription:@"删除 HEIC 测试对象"];
    [deleteRequest setFinishBlock:^(id outputObject, NSError *error) {
        XCTAssertNil(error, @"清理测试对象失败：%@", error);
        [deleteExpectation fulfill];
    }];
    [service DeleteObject:deleteRequest];
    [self waitForExpectationsWithTimeout:80 handler:nil];
}

- (void)uploadHEICImage:(NSData *)image
      objectExtension:(NSString *)extension
  expectedContentType:(NSString *)expectedContentType {
    QCloudCOSTransferMangerService *transferManager = [self heicTestTransferManager];
    if (!transferManager) {
        return;
    }
    QCloudCOSXMLUploadObjectRequest *put = [QCloudCOSXMLUploadObjectRequest new];
    put.bucket = kHEICBucket;
    put.object = [NSString stringWithFormat:@"heic-content-type-tests/%@.%@", NSUUID.UUID.UUIDString, extension];
    put.body = image;
    XCTestExpectation *uploadExpectation = [self expectationWithDescription:@"HEIC UploadObject"];
    __block BOOL uploaded = NO;
    [put setFinishBlock:^(QCloudUploadObjectResult *result, NSError *error) {
        XCTAssertNil(error, @"UploadObject 失败：%@", error);
        XCTAssertNotNil(result);
        uploaded = error == nil;
        [uploadExpectation fulfill];
    }];
    [transferManager UploadObject:put];
    [self waitForExpectationsWithTimeout:80 handler:nil];

    if (uploaded) {
        [self verifyHEICObject:put.object contentType:expectedContentType size:image.length];
    }
}

- (void)testHEICUploadObjectFromData {
    NSURL *imageURL = [self heicImageURL];
    NSData *image = imageURL ? [NSData dataWithContentsOfURL:imageURL] : nil;
    XCTAssertGreaterThan(image.length, 0u);
    if (image.length == 0) {
        return;
    }
    [self uploadHEICImage:image objectExtension:@"HEIC"
       expectedContentType:@"image/heic"];
    [self uploadHEICImage:image objectExtension:@"heif"
       expectedContentType:@"image/heif"];
}

- (void)cleanupMultipartUpload:(QCloudCOSXMLUploadObjectRequest *)put uploadID:(NSString *)uploadID {
    [put cancel];
    QCloudAbortMultipfartUploadRequest *abort = [QCloudAbortMultipfartUploadRequest new];
    abort.bucket = kHEICBucket;
    abort.object = put.object;
    abort.uploadId = uploadID;
    XCTestExpectation *expectation = [self expectationWithDescription:@"清理未完成的 HEIC 分片上传"];
    [abort setFinishBlock:^(id outputObject, NSError *error) {
        XCTAssertNil(error, @"清理分片上传失败：%@", error);
        [expectation fulfill];
    }];
    [self.heicTransferManager.cosService AbortMultipfartUpload:abort];
    [self waitForExpectationsWithTimeout:80 handler:nil];
}

- (void)testHEICBucketPolicyRejectsNonImageContentType {
    NSURL *imageURL = [self heicImageURL];
    QCloudCOSTransferMangerService *transferManager = [self heicTestTransferManager];
    if (!imageURL || !transferManager) {
        return;
    }
    QCloudCOSXMLUploadObjectRequest *put = [QCloudCOSXMLUploadObjectRequest new];
    put.bucket = kHEICBucket;
    put.object = [NSString stringWithFormat:@"heic-content-type-tests/%@.heic", NSUUID.UUID.UUIDString];
    put.body = imageURL;
    NSUInteger size = (NSUInteger)QCloudFileSize(imageURL.path);
    put.contentType = @"application/octet-stream";
    __block NSString *uploadID = nil;
    put.initMultipleUploadFinishBlock = ^(QCloudInitiateMultipartUploadResult *result, QCloudCOSXMLUploadObjectResumeData resumeData) {
        uploadID = result.uploadId;
    };
    XCTestExpectation *expectation = [self expectationWithDescription:@"非图片 Content-Type 应被真实 Bucket Policy 拒绝"];
    __block BOOL uploaded = NO;
    [put setFinishBlock:^(QCloudUploadObjectResult *result, NSError *error) {
        XCTAssertNotNil(error);
        XCTAssertEqual(error.code, 403);
        uploaded = error == nil;
        [expectation fulfill];
    }];
    [transferManager UploadObject:put];
    [self waitForExpectationsWithTimeout:80 handler:nil];
    XCTAssertNil(uploadID, @"Bucket Policy 应在初始化分片上传时拒绝非图片类型");
    if (uploaded) {
        [self verifyHEICObject:put.object contentType:@"application/octet-stream" size:size];
    } else if (uploadID) {
        [self cleanupMultipartUpload:put uploadID:uploadID];
    }
}

- (void)testHEICMultipartUploadContentType {
    // test-multipart.heic 由现有 1.png 图片转码得到，大于 1 MB 的分片阈值。
    NSURL *imageURL = [self heicImageURL];
    if (!imageURL) {
        return;
    }
    NSUInteger size = (NSUInteger)QCloudFileSize(imageURL.path);

    QCloudCOSTransferMangerService *transferManager = [self heicTestTransferManager];
    if (!transferManager) {
        return;
    }
    QCloudCOSXMLUploadObjectRequest *put = [QCloudCOSXMLUploadObjectRequest new];
    put.bucket = kHEICBucket;
    put.object = [NSString stringWithFormat:@"heic-content-type-tests/%@.HEIC", NSUUID.UUID.UUIDString];
    put.body = imageURL;
    XCTAssertGreaterThan(size, (NSUInteger)put.mutilThreshold);
    if (size <= (NSUInteger)put.mutilThreshold) {
        return;
    }

    __block NSString *uploadID = nil;
    put.initMultipleUploadFinishBlock = ^(QCloudInitiateMultipartUploadResult *result, QCloudCOSXMLUploadObjectResumeData resumeData) {
        uploadID = result.uploadId;
    };
    XCTestExpectation *expectation = [self expectationWithDescription:@"HEIC UploadObject 自动分片上传"];
    __block BOOL uploaded = NO;
    [put setFinishBlock:^(QCloudUploadObjectResult *result, NSError *error) {
        XCTAssertNil(error, @"HEIC 分片上传失败：%@", error);
        XCTAssertNotNil(result);
        uploaded = error == nil;
        [expectation fulfill];
    }];
    [transferManager UploadObject:put];
    [self waitForExpectationsWithTimeout:120 handler:nil];

    XCTAssertNotNil(uploadID, @"高级上传接口没有触发分片上传");
    if (uploaded) {
        [self verifyHEICObject:put.object contentType:@"image/heic" size:size];
    } else if (uploadID) {
        [self cleanupMultipartUpload:put uploadID:uploadID];
    }
}

@end
