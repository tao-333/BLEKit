//
//  BLEError.h
//  BLEKit
//
//  Created by tao on 2025/10/23.
//


// Error Domain
NSString * const kBLEErrorDomain = @"BLEErrorDomain";

// Error Code
const NSInteger kBLEPowerOffErrorCode = 1000;
const NSInteger kBLEScanErrorCode = 1001;
const NSInteger kBLEConnectErrorCode = 1002;

// Error Message
NSString * const kBLEPowerOffErrorMessage = @"蓝牙未开启";
NSString * const kBLEScanErrorMessage = @"扫描错误";
NSString * const kBLEConnectErrorMessage = @"连接错误";


