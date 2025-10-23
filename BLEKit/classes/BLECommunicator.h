//
//  BLECommunicator.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import "BLEProtocol.h"

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, BLECommunicatorState) {
    BLECommunicatorStateDisconnected,
    BLECommunicatorStateConnecting,
    BLECommunicatorStateDiscovering,
    BLECommunicatorStateReady,
};

@class BLECommunicator;
@protocol BLECommunicatorDelegate <NSObject>
@optional
- (void)communicator:(BLECommunicator *)comm didUpdateState:(BLECommunicatorState)state;
- (void)communicator:(BLECommunicator *)comm didReceiveProtocolPayload:(NSData *)payload;
- (void)communicator:(BLECommunicator *)comm didWriteData:(NSData *)data error:(nullable NSError *)error;
@end

@interface BLECommunicator : NSObject <CBPeripheralDelegate>

@property (nonatomic, weak) id<BLECommunicatorDelegate> delegate;
@property (nonatomic, strong) CBPeripheral *peripheral;
@property (nonatomic, strong) BLEProtocol *protocolImpl;

/// 当前状态
@property (nonatomic, assign, readonly) BLECommunicatorState state;

/// 初始化：protocolImpl 可为空（将使用默认 BLEProtocol 实例）
- (instancetype)initWithBLEProtocol:(nullable BLEProtocol *)protocolImpl;


/// 外部调用：开始准备工作（发现服务/特征），由 BleManager 在 connect 成功后调用
- (void)prepare;

/// 发送应用层 payload（protocol 做封包)
- (void)sendPayload:(NSData *)payload completion:(void(^)(NSError * _Nullable error))completion;

/// 主动断开后清理
- (void)cleanup;

@end

NS_ASSUME_NONNULL_END

