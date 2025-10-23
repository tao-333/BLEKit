//
//  BLEToy.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface BLEToy : NSObject
+ (NSData *)hexStringToData:(NSString *)str;
+ (NSString *)dataToHexString:(NSData *)data;
+ (NSString *)dataToMD5:(NSData *)data;
+ (NSString *)dataToBase64EncodedString:(NSData *)data;
+ (UInt8)calibrate_crc8:(NSData *)data;
+ (UInt16)calibrate_crc16:(NSData *)data;
@end

NS_ASSUME_NONNULL_END
