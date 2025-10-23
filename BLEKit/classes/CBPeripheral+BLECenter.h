//
//  CBPeripheral+BLECenter.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import <CoreBluetooth/CoreBluetooth.h>

NS_ASSUME_NONNULL_BEGIN

@interface CBPeripheral (BLECenter)
@property(nonatomic,strong) NSNumber *rssi;
@property(nonatomic,copy) NSString *localName;
@property(nonatomic,copy) NSString *mac;
@end

NS_ASSUME_NONNULL_END
