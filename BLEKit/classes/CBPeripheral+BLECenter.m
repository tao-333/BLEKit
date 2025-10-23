//
//  CBPeripheral+BLECenter.m
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

#import "CBPeripheral+BLECenter.h"
#import <objc/runtime.h>

@implementation CBPeripheral (BLECenter)
- (NSNumber *)rssi {
    return  objc_getAssociatedObject(self,@selector(rssi)) ;
}
- (void)setRssi:(NSNumber *)rssi {
    objc_setAssociatedObject(self, @selector(rssi),rssi,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (NSString *)localName {
    return objc_getAssociatedObject(self, @selector(localName)) ;
}
- (void)setLocalName:(NSString *)localName {
    objc_setAssociatedObject(self, @selector(localName), localName, OBJC_ASSOCIATION_COPY_NONATOMIC);
}
- (NSString *)mac {
     return objc_getAssociatedObject(self, @selector(mac)) ;
}
- (void)setMac:(NSString *)mac {
     objc_setAssociatedObject(self, @selector(mac), mac, OBJC_ASSOCIATION_COPY_NONATOMIC);
}

@end
