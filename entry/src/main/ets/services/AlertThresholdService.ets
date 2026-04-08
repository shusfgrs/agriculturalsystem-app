

// 阈值配置接口
export interface AlertThreshold {
  minValue: number;
  maxValue: number;
  currentValue: number;
  isAlert: boolean;
}

// 预警配置接口
export interface AlertConfig {
  enabled: boolean;
  temperature: AlertThreshold;
  humidity: AlertThreshold;
  lightLevel: AlertThreshold;
  co2: AlertThreshold;
}

// 默认阈值配置
const DEFAULT_THRESHOLDS: AlertConfig = {
  enabled: true,
  temperature: { minValue: 15, maxValue: 35, currentValue: 25, isAlert: false },
  humidity: { minValue: 30, maxValue: 80, currentValue: 60, isAlert: false },
  lightLevel: { minValue: 100, maxValue: 800, currentValue: 300, isAlert: false },
  co2: { minValue: 300, maxValue: 1000, currentValue: 450, isAlert: false }
};

// 推荐阈值配置
const RECOMMENDED_THRESHOLDS: AlertConfig = {
  enabled: true,
  temperature: { minValue: 18, maxValue: 28, currentValue: 25, isAlert: false },
  humidity: { minValue: 40, maxValue: 70, currentValue: 60, isAlert: false },
  lightLevel: { minValue: 200, maxValue: 600, currentValue: 300, isAlert: false },
  co2: { minValue: 350, maxValue: 800, currentValue: 450, isAlert: false }
};

export class AlertThresholdService {
  
  // 获取预警配置
  static getAlertConfig(): AlertConfig {
    const config = AppStorage.get<AlertConfig>('alertConfig');
    if (!config) {
      // 如果不存在，使用默认配置
      AppStorage.setOrCreate('alertConfig', DEFAULT_THRESHOLDS);
      return DEFAULT_THRESHOLDS;
    }
    return config;
  }

  // 设置预警配置
  static setAlertConfig(config: AlertConfig): void {
    AppStorage.setOrCreate('alertConfig', config);
  }

  // 启用/禁用预警
  static setAlertEnabled(enabled: boolean): void {
    const config = AlertThresholdService.getAlertConfig();
    config.enabled = enabled;
    AlertThresholdService.setAlertConfig(config);
  }

  // 获取预警启用状态
  static isAlertEnabled(): boolean {
    return AlertThresholdService.getAlertConfig().enabled;
  }

  // 更新阈值
  static updateThreshold(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2', minValue: number, maxValue: number): void {
    const config = AlertThresholdService.getAlertConfig();
    
    if (type === 'temperature') {
      config.temperature.minValue = minValue;
      config.temperature.maxValue = maxValue;
      config.temperature.isAlert = config.temperature.currentValue < minValue || config.temperature.currentValue > maxValue;
    } else if (type === 'humidity') {
      config.humidity.minValue = minValue;
      config.humidity.maxValue = maxValue;
      config.humidity.isAlert = config.humidity.currentValue < minValue || config.humidity.currentValue > maxValue;
    } else if (type === 'lightLevel') {
      config.lightLevel.minValue = minValue;
      config.lightLevel.maxValue = maxValue;
      config.lightLevel.isAlert = config.lightLevel.currentValue < minValue || config.lightLevel.currentValue > maxValue;
    } else if (type === 'co2') {
      config.co2.minValue = minValue;
      config.co2.maxValue = maxValue;
      config.co2.isAlert = config.co2.currentValue < minValue || config.co2.currentValue > maxValue;
    }
    
    AlertThresholdService.setAlertConfig(config);
  }

  // 更新当前值
  static updateCurrentValue(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2', currentValue: number): void {
    const config = AlertThresholdService.getAlertConfig();
    
    if (type === 'temperature') {
      config.temperature.currentValue = currentValue;
      config.temperature.isAlert = currentValue < config.temperature.minValue || currentValue > config.temperature.maxValue;
    } else if (type === 'humidity') {
      config.humidity.currentValue = currentValue;
      config.humidity.isAlert = currentValue < config.humidity.minValue || currentValue > config.humidity.maxValue;
    } else if (type === 'lightLevel') {
      config.lightLevel.currentValue = currentValue;
      config.lightLevel.isAlert = currentValue < config.lightLevel.minValue || currentValue > config.lightLevel.maxValue;
    } else if (type === 'co2') {
      config.co2.currentValue = currentValue;
      config.co2.isAlert = currentValue < config.co2.minValue || currentValue > config.co2.maxValue;
    }
    
    AlertThresholdService.setAlertConfig(config);
  }

  // 获取阈值
  static getThreshold(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2'): AlertThreshold {
    const config = AlertThresholdService.getAlertConfig();
    
    if (type === 'temperature') return config.temperature;
    if (type === 'humidity') return config.humidity;
    if (type === 'lightLevel') return config.lightLevel;
    if (type === 'co2') return config.co2;
    
    return config.temperature; // 默认返回温度
  }

  // 检查是否有预警
  static hasAlert(): boolean {
    if (!AlertThresholdService.isAlertEnabled()) return false;
    
    const config = AlertThresholdService.getAlertConfig();
    return config.temperature.isAlert || 
           config.humidity.isAlert || 
           config.lightLevel.isAlert || 
           config.co2.isAlert;
  }

  // 使用推荐阈值
  static useRecommendedThresholds(): void {
    const config = AlertThresholdService.getAlertConfig();
    const recommended = RECOMMENDED_THRESHOLDS;
    
    config.temperature.minValue = recommended.temperature.minValue;
    config.temperature.maxValue = recommended.temperature.maxValue;
    config.humidity.minValue = recommended.humidity.minValue;
    config.humidity.maxValue = recommended.humidity.maxValue;
    config.lightLevel.minValue = recommended.lightLevel.minValue;
    config.lightLevel.maxValue = recommended.lightLevel.maxValue;
    config.co2.minValue = recommended.co2.minValue;
    config.co2.maxValue = recommended.co2.maxValue;
    
    // 更新预警状态
    config.temperature.isAlert = config.temperature.currentValue < config.temperature.minValue || 
                                config.temperature.currentValue > config.temperature.maxValue;
    config.humidity.isAlert = config.humidity.currentValue < config.humidity.minValue || 
                             config.humidity.currentValue > config.humidity.maxValue;
    config.lightLevel.isAlert = config.lightLevel.currentValue < config.lightLevel.minValue || 
                               config.lightLevel.currentValue > config.lightLevel.maxValue;
    config.co2.isAlert = config.co2.currentValue < config.co2.minValue || 
                        config.co2.currentValue > config.co2.maxValue;
    
    AlertThresholdService.setAlertConfig(config);
  }

  // 初始化默认值
  static initDefaults(): void {
    if (AppStorage.get<AlertConfig>('alertConfig') === undefined) {
      AlertThresholdService.setAlertConfig(DEFAULT_THRESHOLDS);
    }
  }
}