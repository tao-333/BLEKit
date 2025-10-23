//
//  BLEProtocol.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>

NS_ASSUME_NONNULL_BEGIN

/**
 BLEProtocol: 抽象基类，定义协议相关的接口
 - 子类应重写服务/特征 UUID、拆包/组包逻辑
 - 只处理“协议层”数据，不直接与 CBPeripheral 交互（Communicator 调用协议方法）
 */
@interface BLEProtocol : NSObject

/// 服务与特征（默认 nil，子类重写）
@property (nonatomic, readonly) CBUUID *serviceUUID;
@property (nonatomic, readonly) CBUUID *writeCharacteristicUUID;
@property (nonatomic, readonly) CBUUID *readCharacteristicUUID;
@property (nonatomic, readonly) CBUUID *notifyCharacteristicUUID;


/// 是否需要 writeWithResponse（默认 YES）
@property (nonatomic, assign) BOOL needsWriteResponse;

/// 初始化
- (instancetype)init;

/// 子类重写：把要发送的“帧体”（application payload）打包成要写入的整包（包含头/尾/校验等）
- (NSData *)serializeFrameBody:(NSData *)payload;

/// 子类重写：从收到的 raw data 中解析出完整帧
/// 返回 nil 表示不完整或非法；返回非 nil 表示一个完整的 protocol frame（只包含业务 body 或包含头）
- (nullable NSData *)deserializeFrame:(NSData *)rawData;

/// 子类可重写：如果协议支持分片拼接，communicator 会把片段按顺序 feed 到这里
- (nullable NSData *)appendFragment:(NSData *)fragment;

/// 可选：子类提供一个友好名称（用于日志）
- (NSString *)protocolName;

@end

NS_ASSUME_NONNULL_END

