//
//  ViewController.m
//  BLEKit
//
//  Created by tao on 2025/10/23.
//

#import "ViewController.h"
#import "BLEKit.h"

@interface ViewController ()

@end

@implementation ViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    // Do any additional setup after loading the view.
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(BLERecvData:) name:kBLERecvDataNotification object:nil];
    [self ble];
    
}

- (void)ble {
    
    // 初始化协议 & 通信器
    BLEProtocol_A *protocolA = [[BLEProtocol_A alloc] init];
    BLECommunicator *communicator = [[BLECommunicator alloc] initWithBLEProtocol:protocolA];
    // 注入到 BLEManager
    
    BLEManager *manager = [BLEManager shareInstance];
    [manager setCommunicator:communicator];
    
    manager.updateStateBlock = ^(CBManagerState state) {
        if (state != CBManagerStatePoweredOn) {
            NSLog(@"蓝牙不可用");
            return;
        }
    };
    
    // 发现设备回调
    manager.scanDeviceBlock = ^(NSArray * _Nonnull scanArray, NSError * _Nullable error) {
        if (scanArray.count > 0 && !error) {
            
        }
    };

    // 设置连接成功回调
    manager.connectedBlock = ^(CBPeripheral *peripheral, NSError *error) {
        NSLog(@"已连接 %@", peripheral.name);
        if (peripheral && !error) {
            [self getDeviceInfo]; // 比如获取设备信息进行数据同步
        }
    };
    
    manager.receivedDataHandler = ^(NSData * _Nonnull data) {
        NSLog(@"收到ble数据%@", data);
    };
    
    // 扫描
    [manager startScan];
}

- (void)getDeviceInfo {
    // 发送数据（由 BLEProtocol_A 封包）
    NSData *data = [@"getDevInfo" dataUsingEncoding:NSUTF8StringEncoding];
    [[BLEManager shareInstance] writeData:data completion:^(NSError * _Nullable error) {
        if (error) {
            NSLog(@"写入失败: %@", error.localizedDescription);
        } else {
            NSLog(@"数据发送完成");
        }
    }];
}

- (void)BLERecvData:(NSNotification *)notification {
    NSData *payload = notification.userInfo[@"payload"];
    NSLog(@"收到ble数据%@", payload);
}

@end

