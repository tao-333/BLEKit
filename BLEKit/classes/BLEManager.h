//
//  BLEManager.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import <Foundation/Foundation.h>
#import <CoreBluetooth/CoreBluetooth.h>
#import "BLECommunicator.h"
#import "BLEProtocol_A.h"

NS_ASSUME_NONNULL_BEGIN

extern   NSString * const kBLERecvDataNotification;

///设备状态改变的回调
typedef void (^UpdateStateBlock)(CBManagerState state);
///广播数据的回调
typedef void (^AdvertisementDataBlock)(CBPeripheral *peripheral, NSDictionary *data);
///扫描设备的回调
typedef void (^ScanDeviceBlock)(NSArray *scanArray, NSError *__nullable error);
///连接设备的回调
typedef void (^ConnectedBlock)(CBPeripheral *peripheral, NSError *__nullable error);
///断开连接的回调
typedef void (^DisconnectedBlock)(CBPeripheral *peripheral, NSError *error);
///过滤设备的回调
typedef BOOL (^FilterPeripheralBlock)(CBPeripheral *peripheral);

// 通信回调
typedef void (^CommunicatorStateUpdateHandler)(BLECommunicatorState state);
typedef void (^ReceivedDataHandler)(NSData *data);
typedef void (^WriteDataHandler)(NSData *data, NSError *error);


@interface BLEManager : NSObject
/**
 *  蓝牙主端原始manager BLEManager基于其封装
 */
@property(nonatomic, strong) CBCentralManager *centralManager;
@property(nonatomic, strong) NSOperationQueue *operationQueue;

/**
 *  设备通信器
 */
@property(nonatomic, strong) BLECommunicator *communicator;
@property(nonatomic, copy) CommunicatorStateUpdateHandler communicatorStateUpdateHandler;
@property(nonatomic, copy) ReceivedDataHandler receivedDataHandler;
@property(nonatomic, copy) WriteDataHandler riteDataHandler;

/// 设备状态改变的回调
@property(nonatomic, copy) UpdateStateBlock updateStateBlock;

/// 扫描相关
@property(nonatomic,strong) NSArray<CBUUID *> *scanServiceUUIDs;
@property(nonatomic,strong) NSDictionary *scanOptions;
@property(nonatomic, assign) NSTimeInterval scanTimeOutInterval;
@property(nonatomic, copy) AdvertisementDataBlock advertDataBlock;
@property(nonatomic, copy) ScanDeviceBlock scanDeviceBlock;

/// 连接相关
@property(nonatomic,strong) NSDictionary *connectOptions;
@property(nonatomic, assign) NSTimeInterval connectTimeOutInterval;
@property(nonatomic, copy) ConnectedBlock connectedBlock;
@property(nonatomic, copy) DisconnectedBlock disconnectedBlock;

/// 扫描过滤逻辑
@property(nonatomic, copy) FilterPeripheralBlock filterPeripheralBlock;

// 单例
+ (BLEManager*)shareInstance;

/// 扫描
- (void)startScan;
- (void)stopScan;

/// 连接
- (void)connect:(CBPeripheral *)peripheral;
- (void)disconnect:(CBPeripheral *)peripheral;
- (void)cancelConnection:(CBPeripheral *)peripheral;

// 写入数据
- (void)writeData:(NSData *)payload completion:(void(^)(NSError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END

