//
//  BLEProtocol_A.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "BLEProtocol_A.h"

@implementation BLEProtocol_A {
    NSMutableData *_rxBuffer; // 用于拼接碎片数据
}

#pragma mark - 初始化

- (instancetype)init {
    self = [super init];
    if (self) {
        _rxBuffer = [NSMutableData data];
    }
    return self;
}

#pragma mark - Service / Characteristic UUIDs

- (CBUUID *)serviceUUID {
    return [CBUUID UUIDWithString:@"FFF0"];
}

- (CBUUID *)writeCharacteristicUUID {
    return [CBUUID UUIDWithString:@"FFF1"];
}

- (CBUUID *)notifyCharacteristicUUID {
    return [CBUUID UUIDWithString:@"FFF2"];
}

#pragma mark - 数据封包 (发送)

- (NSData *)serializeFrameBody:(NSData *)payload {
    if (!payload) return nil;

    uint16_t length = (uint16_t)payload.length;
    uint8_t header[3];
    header[0] = 0xAA; // 起始标志
    header[1] = (length >> 8) & 0xFF;
    header[2] = (length & 0xFF);

    NSMutableData *packet = [NSMutableData dataWithBytes:header length:3];
    [packet appendData:payload];

    // 简单 CRC 校验（最后1字节）
    uint8_t crc = 0;
    const uint8_t *bytes = packet.bytes;
    for (NSUInteger i = 0; i < packet.length; i++) {
        crc ^= bytes[i];
    }
    [packet appendBytes:&crc length:1];

    return packet;
}

#pragma mark - 数据拆包 (接收)

- (nullable NSData *)deserializeFrame:(NSData *)rawData {
    if (rawData.length < 5) return nil; // 最小包长度: 3头 + 1数据 + 1CRC

    const uint8_t *bytes = rawData.bytes;
    if (bytes[0] != 0xAA) {
        // 如果不是起始标志，丢弃缓存
        [_rxBuffer setLength:0];
        return nil;
    }

    uint16_t length = (bytes[1] << 8) | bytes[2];
    NSUInteger totalLength = 3 + length + 1; // header + payload + crc
    if (rawData.length < totalLength) {
        // 数据不完整，等待更多
        return nil;
    }

    // 校验 CRC
    uint8_t crc = 0;
    for (NSUInteger i = 0; i < totalLength - 1; i++) {
        crc ^= bytes[i];
    }

    if (crc != bytes[totalLength - 1]) {
        NSLog(@"❌ CRC 校验失败");
        [_rxBuffer setLength:0];
        return nil;
    }

    // 提取负载数据
    NSData *payload = [rawData subdataWithRange:NSMakeRange(3, length)];
    return payload;
}

#pragma mark - 分片拼接

- (nullable NSData *)appendFragment:(NSData *)fragment {
    if (!fragment || fragment.length == 0) return nil;
    [_rxBuffer appendData:fragment];

    NSData *completeFrame = [self deserializeFrame:_rxBuffer];
    if (completeFrame) {
        [_rxBuffer setLength:0]; // 清空缓存
        return completeFrame;
    }
    return nil;
}

#pragma mark - 子类名称

- (NSString *)protocolName {
    return @"BLEProtocol_A";
}

@end

