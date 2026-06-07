import 'package:wakelock_plus/wakelock_plus.dart';

/// 设备平台控制接口
///
/// 封装唤醒锁、音频焦点等平台相关操作
class DeviceChannel {
  bool _hasWakeLock = false;

  /// 启用/禁用屏幕常亮
  Future<void> setWakeLock(bool enabled) async {
    if (enabled == _hasWakeLock) return;
    await WakelockPlus.toggle(enable: enabled);
    _hasWakeLock = enabled;
  }

  /// 获取当前唤醒锁状态
  bool get hasWakeLock => _hasWakeLock;

  /// 清理资源
  void dispose() {
    // Wakelock 不需要手动释放，应用退出自动清除
  }
}
