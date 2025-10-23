//
//  BLEProtocol_A.h
//  BLEKit_V2
//
//  Created by tao on 2025/10/23.
//

/**
 * BLEProtocol_A
 * 示例协议实现：
 *  - 定义了固定服务与特征 UUID
 *  - 在发送时添加简单帧头（长度 + 校验）
 *  - 在接收时解析并验证完整数据帧
 */

#import "BLEProtocol.h"

NS_ASSUME_NONNULL_BEGIN

@interface BLEProtocol_A : BLEProtocol

@end

NS_ASSUME_NONNULL_END
