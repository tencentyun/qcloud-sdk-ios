//
//  COSStorageClass.h
//  COSStorageClass
//
//  Created by tencent
//  Copyright (c) 2015年 tencent. All rights reserved.
//

#import "QCloudCOSStorageClassEnum.h"

QCloudCOSStorageClass QCloudCOSStorageClassDumpFromString(NSString *key) {
    if (NO) {
    } else if ([key isEqualToString:@"STANDARD"]) {
        return QCloudCOSStorageStandard;
    } else if ([key isEqualToString:@"STANDARD_IA"]) {
        return QCloudCOSStorageStandardIA;
    } else if ([key isEqualToString:@"ARCHIVE"]) {
        return QCloudCOSStorageARCHIVE;
    } else if ([key isEqualToString:@"MAZ_STANDARD"]) {
        return QCloudCOSStorageMAZ_Standard;
    } else if ([key isEqualToString:@"MAZ_STANDARD_IA"]) {
        return QCloudCOSStorageMAZ_StandardIA;
    } else if ([key isEqualToString:@"INTELLIGENT_TIERING"]) {
        return QCloudCOSStorageINTELLIGENT_TIERING;
    } else if ([key isEqualToString:@"MAZ_INTELLIGENT_TIERING"]) {
        return QCloudCOSStorageMAZ_INTELLIGENT_TIERING;
    } else if ([key isEqualToString:@"DEEP_ARCHIVE"]) {
        return QCloudCOSStorageDEEP_ARCHIVE;
    } else if ([key isEqualToString:@"COLD"]) {
        return QCloudCOSStorageCOLD;
    } else if ([key isEqualToString:@"MAZ_COLD"]) {
        return QCloudCOSStorageMAZ_COLD;
    } else if ([key isEqualToString:@"EXPRESS"]) {
        return QCloudCOSStorageEXPRESS;
    } else if ([key isEqualToString:@"MAZ_EXPRESS"]) {
        return QCloudCOSStorageMAZ_EXPRESS;
    } else if ([key isEqualToString:@"EXPRESS_LITE"]) {
        return QCloudCOSStorageEXPRESS_LITE;
    } else if ([key isEqualToString:@"MAZ_EXPRESS_LITE"]) {
        return QCloudCOSStorageMAZ_EXPRESS_LITE;
    }
    return 0;
}
NSString *QCloudCOSStorageClassTransferToString(QCloudCOSStorageClass type) {
    switch (type) {
        case QCloudCOSStorageStandard: {
            return @"STANDARD";
        }
        case QCloudCOSStorageStandardIA: {
            return @"STANDARD_IA";
        }
        case QCloudCOSStorageARCHIVE: {
            return @"ARCHIVE";
        }
        case QCloudCOSStorageMAZ_Standard: {
            return @"MAZ_STANDARD";
        }
        case QCloudCOSStorageMAZ_StandardIA: {
            return @"MAZ_STANDARD_IA";
        }
        case QCloudCOSStorageINTELLIGENT_TIERING: {
            return @"INTELLIGENT_TIERING";
        }
        case QCloudCOSStorageMAZ_INTELLIGENT_TIERING: {
            return @"MAZ_INTELLIGENT_TIERING";
        }
        case QCloudCOSStorageDEEP_ARCHIVE: {
            return @"DEEP_ARCHIVE";
        }
        case QCloudCOSStorageCOLD: {
            return @"COLD";
        }
        case QCloudCOSStorageMAZ_COLD: {
            return @"MAZ_COLD";
        }
        case QCloudCOSStorageEXPRESS: {
            return @"EXPRESS";
        }
        case QCloudCOSStorageMAZ_EXPRESS: {
            return @"MAZ_EXPRESS";
        }
        case QCloudCOSStorageEXPRESS_LITE: {
            return @"EXPRESS_LITE";
        }
        case QCloudCOSStorageMAZ_EXPRESS_LITE: {
            return @"MAZ_EXPRESS_LITE";
        }
        default:
            return nil;
    }
}
