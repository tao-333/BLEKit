//
//  BLECommunicator.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "BLECommunicator.h"

@interface BLECommunicator ()
@property (nonatomic, strong) dispatch_queue_t workQueue; // 串行队列处理读写与重组
@property (nonatomic, strong) CBCharacteristic *writeCharacteristic;
@property (nonatomic, strong) CBCharacteristic *readCharacteristic;
@property (nonatomic, strong) CBCharacteristic *notifyCharacteristic;
@property (nonatomic, readwrite) BLECommunicatorState state;

@property (nonatomic, strong) NSMutableData *rxBuffer; // 接收缓存用于分片拼接
@end

@implementation BLECommunicator

- (instancetype)initWithBLEProtocol:(nullable BLEProtocol *)protocolImpl {
    self = [super init];
    if (self) {
        _protocolImpl = protocolImpl ?: [BLEProtocol new];
        _workQueue = dispatch_queue_create("com.my.blekit.communicator", DISPATCH_QUEUE_SERIAL);
        _rxBuffer = [NSMutableData data];
        _state = BLECommunicatorStateDisconnected;
    }
    return self;
}

- (void)setState:(BLECommunicatorState)state {
    _state = state;
    if ([self.delegate respondsToSelector:@selector(communicator:didUpdateState:)]) {
        dispatch_async(dispatch_get_main_queue(), ^{
            [self.delegate communicator:self didUpdateState:state];
        });
    }
}

- (void)prepare {
    // 进行服务发现
    self.state = BLECommunicatorStateDiscovering;
    CBUUID *service = self.protocolImpl.serviceUUID;
    if (service) {
        [self.peripheral discoverServices:@[service]];
    } else {
        // 如果 protocol 未指定 service，则发现所有服务
        [self.peripheral discoverServices:nil];
    }
}

#pragma mark - CBPeripheralDelegate

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverServices:(NSError *)error {
    if (error) {
        self.state = BLECommunicatorStateDisconnected;
        return;
    }
    CBUUID *serviceUUID = self.protocolImpl.serviceUUID;
    for (CBService *s in peripheral.services) {
        if (!serviceUUID || [s.UUID isEqual:serviceUUID]) {
            // 请求发现特征
            [peripheral discoverCharacteristics:@[self.protocolImpl.writeCharacteristicUUID ?: [CBUUID UUIDWithString:@"0000"], self.protocolImpl.notifyCharacteristicUUID ?: [CBUUID UUIDWithString:@"0000"]] forService:s];
        }
    }
}

- (void)peripheral:(CBPeripheral *)peripheral didDiscoverCharacteristicsForService:(CBService *)service error:(NSError *)error {
    if (error) {
        self.state = BLECommunicatorStateDisconnected;
        return;
    }
    for (CBCharacteristic *c in service.characteristics) {
        if (self.protocolImpl.writeCharacteristicUUID && [c.UUID isEqual:self.protocolImpl.writeCharacteristicUUID]) {
            self.writeCharacteristic = c;
        }
        if (self.protocolImpl.notifyCharacteristicUUID && [c.UUID isEqual:self.protocolImpl.notifyCharacteristicUUID]) {
            self.notifyCharacteristic = c;
        }
        if (self.protocolImpl.readCharacteristicUUID && [c.UUID isEqual:self.protocolImpl.readCharacteristicUUID]) {
            self.readCharacteristic = c;
        }
    }
    // 如果找到 notify 特征就订阅
    if (self.notifyCharacteristic) {
        [peripheral setNotifyValue:YES forCharacteristic:self.notifyCharacteristic];
    }
    // 标记准备就绪
    self.state = BLECommunicatorStateReady;
}

- (void)peripheral:(CBPeripheral *)peripheral didUpdateNotificationStateForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    // 可处理订阅结果
    if (error) {
        // log
    }
}

- (void)peripheral:(CBPeripheral *)peripheral didUpdateValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    if (error) {
        return;
    }
    NSData *data = characteristic.value;
    if (!data || data.length == 0) return;
    // 在串行队列中执行拆包与回调
    __weak typeof(self) wself = self;
    dispatch_async(self.workQueue, ^{
        __strong typeof(wself) sself = wself;
        if (!sself) return;
        // feed fragment 到 protocol
        NSData *maybeFull = [sself.protocolImpl appendFragment:data];
        if (maybeFull) {
            // 解析出业务 payload
            NSData *payload = [sself.protocolImpl deserializeFrame:maybeFull];
            if (payload) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([sself.delegate respondsToSelector:@selector(communicator:didReceiveProtocolPayload:)]) {
                        [sself.delegate communicator:sself didReceiveProtocolPayload:payload];
                    }
                });
            }
        } else {
            // 如果协议实现需要外部维护 rxBuffer，可以用 rxBuffer 拼接然后再尝试解析
            [sself.rxBuffer appendData:data];
            NSData *attempt = [sself.protocolImpl deserializeFrame:sself.rxBuffer];
            if (attempt) {
                // 已解析，清空 buffer 或移除已解析部分（取决于协议）
                [sself.rxBuffer setLength:0];
                dispatch_async(dispatch_get_main_queue(), ^{
                    if ([sself.delegate respondsToSelector:@selector(communicator:didReceiveProtocolPayload:)]) {
                        [sself.delegate communicator:sself didReceiveProtocolPayload:attempt];
                    }
                });
            }
        }
    });
}

- (void)peripheral:(CBPeripheral *)peripheral didWriteValueForCharacteristic:(CBCharacteristic *)characteristic error:(NSError *)error {
    // 写响应回调（带 response 时）
    dispatch_async(self.workQueue, ^{
        dispatch_async(dispatch_get_main_queue(), ^{
            if ([self.delegate respondsToSelector:@selector(communicator:didWriteData:error:)]) {
                [self.delegate communicator:self didWriteData:characteristic.value error:error];
            }
        });
    });
}

#pragma mark - Send
#pragma mark - Send Payload (分包写入)

- (void)sendPayload:(NSData *)payload completion:(void (^)(NSError * _Nullable error))completion {
    if (self.state != BLECommunicatorStateReady || !self.writeCharacteristic) {
        if (completion) completion([NSError errorWithDomain:@"BLECommunicator"
                                                       code:-1
                                                   userInfo:@{NSLocalizedDescriptionKey:@"Peripheral not ready"}]);
        return;
    }

    // 序列化协议帧（如需要加包头或校验）
    NSData *frame = [self.protocolImpl serializeFrameBody:payload];
    if (!frame || frame.length == 0) {
        if (completion) completion([NSError errorWithDomain:@"BLECommunicator"
                                                       code:-2
                                                   userInfo:@{NSLocalizedDescriptionKey:@"serialize failed"}]);
        return;
    }

    // 分片参数
    CBCharacteristicWriteType type =CBCharacteristicWriteWithoutResponse;
    if(self.writeCharacteristic.properties & CBCharacteristicPropertyWrite)
    {
        type = CBCharacteristicWriteWithResponse;
    }
    NSUInteger mtu = [self.peripheral maximumWriteValueLengthForType:type];
    mtu = mtu > 0 ? mtu : 20;
    BOOL needsResponse = (type == CBCharacteristicWriteWithResponse);
    CBCharacteristicWriteType writeType = needsResponse ? CBCharacteristicWriteWithResponse : CBCharacteristicWriteWithoutResponse;

    // 串行发送任务
    __weak typeof(self) weakSelf = self;
    dispatch_async(self.workQueue, ^{
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) return;

        NSUInteger offset = 0;
        while (offset < frame.length) {
            NSUInteger len = MIN(mtu, frame.length - offset);
            NSData *chunk = [frame subdataWithRange:NSMakeRange(offset, len)];
            offset += len;

            // ✅ 等待 peripheral 可写（适用于 WithoutResponse 模式）
            if (writeType == CBCharacteristicWriteWithoutResponse) {
                while (!self.peripheral.canSendWriteWithoutResponse) {
                    // 阻塞等待系统通知可写（避免过快导致掉包）
                    [NSThread sleepForTimeInterval:0.01];
                }
            }

            [self.peripheral writeValue:chunk forCharacteristic:self.writeCharacteristic type:writeType];

            if (needsResponse) {
                // 如果需要等待 response，则在回调里通知上层
                // 注意：此时 didWriteValueForCharacteristic 会被调用
            } else {
                // 如果不需要 response，可以适当 sleep 让设备缓冲
                [NSThread sleepForTimeInterval:0.005];
            }
        }

        // ✅ 写入完成通知（主线程）
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(nil);
        });
    });
}

- (void)cleanup {
    // 清理引用
    [self.rxBuffer setLength:0];
    self.writeCharacteristic = nil;
    self.notifyCharacteristic = nil;
    self.state = BLECommunicatorStateDisconnected;
}

@end

