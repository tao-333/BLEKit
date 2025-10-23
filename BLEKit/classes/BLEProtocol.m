//
//  BLEProtocol.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "BLEProtocol.h"

@implementation BLEProtocol

- (instancetype)init {
    self = [super init];
    if (self) {
    }
    return self;
}

- (CBUUID *)serviceUUID {
    return nil; // 子类覆盖
}

- (CBUUID *)writeCharacteristicUUID {
    return nil; // 子类覆盖
}

- (CBUUID *)notifyCharacteristicUUID {
    return nil; // 子类覆盖
}

- (NSData *)serializeFrameBody:(NSData *)payload {
    // 默认直接返回 payload（子类应进行包头、校验等封装）
    return payload ?: [NSData data];
}

- (nullable NSData *)deserializeFrame:(NSData *)rawData {
    // 默认把 rawData 视为已经完整的 frame
    if (rawData && rawData.length > 0) return rawData;
    return nil;
}

- (nullable NSData *)appendFragment:(NSData *)fragment {
    // 默认不支持分片拼接，直接交回 fragment（若为完整帧）
    return [self deserializeFrame:fragment];
}

- (NSString *)protocolName {
    return @"BLEProtocol";
}

@end

