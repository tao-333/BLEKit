//
//  BLEToy.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "BLEToy.h"

@implementation BLEToy
+ (NSData *)hexStringToData:(NSString *)str {return nil;}
+ (NSString *)dataToHexString:(NSData *)data{
    const unsigned char *bytes = [data bytes];
    NSMutableString *string = [NSMutableString stringWithCapacity:(data.length*2)];
    for (int loop=0; loop<(data.length); loop++) {
        [string appendFormat:@"%02X", *bytes];
        bytes++;
    }
    return (string);
}
+ (NSString *)dataToMD5:(NSData *)data{return nil;}
+ (NSString *)dataToBase64EncodedString:(NSData *)data{return nil;}
+ (UInt8)calibrate_crc8:(NSData *)data{return 0;}
+ (UInt16)calibrate_crc16:(NSData *)data{return 0;}

@end
