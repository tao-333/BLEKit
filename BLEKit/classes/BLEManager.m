//
//  BLEManager.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "BLEManager.h"
#import "BLEError.h"
#import "CBPeripheral+BLECenter.h"
#import "BLEToy.h"

#define kScanTimeOutInterval 30
#define kConnectTimeOutInterval 10
NSString *const kBLERecvDataNotification = @"kBLERecvDataNotification";

@interface BLEManager ()<CBCentralManagerDelegate>
@property(nonatomic, readonly) BOOL isWork;
@property(nonatomic, strong) NSMutableArray *scanPeripherals;
@property(nonatomic, assign) BOOL isScaning;
@property(nonatomic, strong) dispatch_source_t scanTimer;
@property(nonatomic, strong) dispatch_source_t connectTimer;
@end

@implementation BLEManager

+ (BLEManager*)shareInstance {
    static BLEManager* sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[self alloc] initCenterManager];
    });
    return sharedInstance;
}

- (instancetype)initCenterManager {
    if (self = [super init]) {
        if (!_centralManager) {
            _centralManager = [[CBCentralManager alloc] initWithDelegate:self queue:nil options:nil];
        }
        _isWork = NO;
        _scanTimeOutInterval = kScanTimeOutInterval;
        _connectTimeOutInterval = kConnectTimeOutInterval;
        _operationQueue = [[NSOperationQueue alloc] init];
        _operationQueue.name = @"BLEOprationQueue";
        _operationQueue.maxConcurrentOperationCount = 50;
        _scanPeripherals = [NSMutableArray array];
    }
    return self;
}

#pragma mark - 扫描逻辑
- (void)startScan {
    if (!_isWork) {
        NSError *error = [self makeError:kBLEScanErrorCode msg:kBLEScanErrorMessage];
        !self.scanDeviceBlock ?: self.scanDeviceBlock(@[], error);
        return;
    }
    // 如果正在扫描，则先停止上一次
    if (_isScaning) {
        [self stopScan];
    }
    
    _isScaning = YES;
    [_scanPeripherals removeAllObjects];
    [_centralManager scanForPeripheralsWithServices:[self scanServiceUUIDs]
                                            options:[self scanOptions]];
    // 启动扫描超时定时器
    __weak typeof(self) weakSelf = self;
    _scanTimer = [self scheduleTimeoutAfter:self.scanTimeOutInterval
                                      label:@"ScanTimer"
                                      block:^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        [strongSelf handleScanTimeout];
    }];
}

- (void)stopScan {
    [_centralManager stopScan];
    [self cancelTimer:_scanTimer];
}

- (void)handleScanTimeout {
    [self stopScan];
    if (self.scanDeviceBlock) {
        NSError *error = [self makeError:kBLEScanErrorCode msg:kBLEScanErrorMessage];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.scanDeviceBlock(@[], error);
        });
    }
}

#pragma mark - 连接逻辑
- (void)connect:(CBPeripheral*)peripheral {
//    [self stopScan];
    if (!peripheral) return;

    [_centralManager connectPeripheral:peripheral options:[self connectOptions]];

    // 启动连接超时定时器
    __weak typeof(self) weakSelf = self;
    _connectTimer = [self scheduleTimeoutAfter:self.connectTimeOutInterval
                                         label:@"ConnectTimer"
                                         block:^{
        __strong typeof(weakSelf) strongSelf = weakSelf;
        [strongSelf handleConnectTimeout:peripheral];
    }];
}

- (void)disconnect:(CBPeripheral *)peripheral {
    if (!peripheral || peripheral.state != CBPeripheralStateConnected) return;
    
    // 如果当前设备处于已连接状态
    if (peripheral.state == CBPeripheralStateConnected) {
        [_centralManager cancelPeripheralConnection:peripheral];
    }
}

- (void)cancelConnection:(CBPeripheral *)peripheral {
    if (!peripheral) return;
    
    if (peripheral.state == CBPeripheralStateConnecting) {
        [self cancelTimer:_connectTimer];// 取消连接超时定时器
        [_centralManager cancelPeripheralConnection:peripheral];
    }
}

- (void)handleConnectTimeout:(CBPeripheral *)peripheral {
    [self cancelConnection:peripheral];
    [self cancelTimer:_connectTimer];

    if (self.connectedBlock) {
        NSError *error = [self makeError:kBLEConnectErrorCode msg:kBLEConnectErrorMessage];
        dispatch_async(dispatch_get_main_queue(), ^{
            self.connectedBlock(peripheral, error);
        });
    }
}

#pragma mark - 写入数据
- (void)writeData:(NSData *)payload completion:(void(^)(NSError * _Nullable error))completion {
    [self.communicator sendPayload:payload completion:^(NSError * _Nullable error) {
        if (error) {
            NSLog(@"BLE发送数据失败: %@", error.localizedDescription);
        }
        if (completion) {
            completion(error);
        }
    }];
}

#pragma mark - CBCentralManagerDelegate
// 蓝牙状态变化（初始化或用户打开/关闭蓝牙时会触发）
- (void)centralManagerDidUpdateState:(CBCentralManager *)central {
    switch (central.state) {
        case CBManagerStateUnknown:
            NSLog(@"[BLEManager] 蓝牙状态未知");
            break;
        case CBManagerStateResetting:
            NSLog(@"[BLEManager] 蓝牙正在重置");
            break;
        case CBManagerStateUnsupported:
            NSLog(@"[BLEManager] 当前设备不支持BLE");
            break;
        case CBManagerStateUnauthorized:
            NSLog(@"[BLEManager] 无BLE使用权限");
            break;
        case CBManagerStatePoweredOff:
            NSLog(@"[BLEManager] 蓝牙已关闭");
            _isWork = NO;
            break;
        case CBManagerStatePoweredOn:
            NSLog(@"[BLEManager] 蓝牙已开启，可正常工作");
            _isWork = YES;
            break;
    }
    !self.updateStateBlock?:self.updateStateBlock(central.state);
    
}
// 扫描到设备
- (void)centralManager:(CBCentralManager *)central
 didDiscoverPeripheral:(CBPeripheral *)peripheral
     advertisementData:(NSDictionary<NSString *, id> *)advertisementData
                  RSSI:(NSNumber *)RSSI {

    if (!peripheral || !peripheral.name) return;

    // 过滤重复设备
    if (![_scanPeripherals containsObject:peripheral]) {
        [_scanPeripherals addObject:peripheral];
    }

    peripheral.rssi = RSSI;
    NSString *localName = [advertisementData valueForKey:@"kCBAdvDataLocalName"];
    peripheral.localName = localName;
    // eg:解析设备mac地址
    NSData *dmac = advertisementData[CBAdvertisementDataManufacturerDataKey];
    if (dmac.length >= 6) {
        NSString *mac=[BLEToy dataToHexString:dmac];
        peripheral.mac = [mac substringWithRange:NSMakeRange(mac.length-12, 12)];
    }
    // 广播数据回调
    !self.advertDataBlock?:self.advertDataBlock(peripheral,advertisementData);
    // 回调发现设备
    self.scanDeviceBlock(_scanPeripherals, nil);
}
// 连接成功
- (void)centralManager:(CBCentralManager *)central
  didConnectPeripheral:(CBPeripheral *)peripheral {
    [self cancelTimer:_connectTimer];

    // 触发连接回调
    if (self.connectedBlock) {
        dispatch_async(dispatch_get_main_queue(), ^{
            self.connectedBlock(peripheral, nil);
        });
    }
    // 如果外部没有设置 communicator，默认使用BLEProtocol
    if (!self.communicator) {
        BLEProtocol *defaultProtocol = [[BLEProtocol alloc] init];
        self.communicator = [[BLECommunicator alloc] initWithBLEProtocol:defaultProtocol];
    }
    self.communicator.peripheral = peripheral;
    // 设置 delegate
    self.communicator.delegate = (id<BLECommunicatorDelegate>)self;
    peripheral.delegate = self.communicator;

    // 启动服务发现
    [self.communicator prepare];

}

#pragma mark - BLECommunicatorDelegate

- (void)communicator:(BLECommunicator *)comm didUpdateState:(BLECommunicatorState)state {
    // 在这里将状态变化通知上层
    if (self.communicatorStateUpdateHandler) {
        self.communicatorStateUpdateHandler(state);
    }
}

- (void)communicator:(BLECommunicator *)comm didReceiveProtocolPayload:(NSData *)payload {
    // 将接收到的数据传递给上层
    if (self.receivedDataHandler) {
        self.receivedDataHandler(payload);
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:kBLERecvDataNotification
                                                        object:self
                                                      userInfo:@{@"payload": payload}];
}

- (void)communicator:(BLECommunicator *)comm didWriteData:(NSData *)data error:(NSError *)error {
    // 将写入结果传递给上层
    if (self.riteDataHandler) {
        self.riteDataHandler(data, error);
    }
}

#pragma mark - GCD 定时器
- (dispatch_source_t)scheduleTimeoutAfter:(NSTimeInterval)seconds
                                   label:(NSString *)label
                                   block:(dispatch_block_t)block {
    if (seconds <= 0 || !block) return nil;

    dispatch_queue_t queue = dispatch_get_global_queue(DISPATCH_QUEUE_PRIORITY_DEFAULT, 0);
    dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, queue);
    dispatch_source_set_timer(timer,
                              dispatch_time(DISPATCH_TIME_NOW, (int64_t)(seconds * NSEC_PER_SEC)),
                              DISPATCH_TIME_FOREVER,
                              0);
    dispatch_source_set_event_handler(timer, block);
    dispatch_resume(timer);

    NSLog(@"[BLEManager] 启动 %@ 超时计时器 (%.1f秒)", label, seconds);
    return timer;
}

- (void)cancelTimer:(dispatch_source_t)timerRef {
    if (timerRef) {
        dispatch_source_cancel(timerRef);
        timerRef = nil;
    }
}

#pragma mark - 错误封装
- (NSError *)makeError:(NSInteger)code msg:(NSString*)msg {
    return [NSError errorWithDomain:kBLEErrorDomain
                               code:code
                           userInfo:@{NSLocalizedFailureReasonErrorKey: msg}];
}

@end
