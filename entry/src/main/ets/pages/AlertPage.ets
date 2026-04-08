import { router } from '@kit.ArkUI';
import { AppStorageUtil } from '../services/AppStorageUtil';
import { AlertThresholdService, AlertThreshold, AlertConfig } from '../services/AlertThresholdService';

@Entry
@Component
struct AlertPage {
  @StorageLink('is_connected') isConnected: boolean = false;
  
  // 使用完整的配置对象作为状态
  @State config: AlertConfig = AlertThresholdService.getAlertConfig();
  
  // 强制刷新状态
  @State refreshKey: number = 0;

  aboutToAppear(): void {
    console.log('[AlertPage] aboutToAppear, isConnected=' + this.isConnected);
    this.loadConfig();
  }

  // 加载配置
  private loadConfig(): void {
    this.config = AlertThresholdService.getAlertConfig();
    this.refreshKey += 1; // 强制UI更新
  }

  // 刷新数据
  private refreshCurrentData(): void {
    this.loadConfig();
    this.refreshKey += 1; // 强制UI更新
    console.log('[AlertPage] Data refreshed');
  }

  // 切换预警开关
  private toggleAlertEnabled(): void {
    AlertThresholdService.setAlertEnabled(!this.config.enabled);
    this.loadConfig();
  }

  // 使用推荐阈值
  private useRecommendedThresholds(): void {
    AlertThresholdService.useRecommendedThresholds();
    this.loadConfig();
    this.autoRefresh(); // 自动触发刷新
  }

  // 更新阈值
  private updateThreshold(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2', 
                         minValue: string, maxValue: string): void {
    const minVal = parseInt(minValue) || 0;
    const maxVal = parseInt(maxValue) || 0;
    
    if (minVal > 0 && maxVal > 0) {
      AlertThresholdService.updateThreshold(type, minVal, maxVal);
      this.loadConfig();
      this.autoRefresh(); // 自动触发刷新
    }
  }

  // 自动刷新数据（模拟点击两次刷新按钮）
  private autoRefresh(): void {
    // 模拟点击两次刷新按钮的效果
    setTimeout(() => {
      this.refreshCurrentData();
    }, 100);
    
    setTimeout(() => {
      this.refreshCurrentData();
    }, 300);
  }

  build() {
    Scroll() {
      Column() {
        // 顶部标题栏
        Row() {
          Text('<')
            .fontSize(24)
            .onClick(() => {
              router.back();
            })
          Text('阈值预警')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 20 })
        }
        .width('90%')
        .margin({ top: 20, bottom: 30 })

        // 顶部状态栏 - 按钮行
        Row() {
          // 刷新数据按钮
          Button('刷新数据')
            .width('45%')
            .height(50)
            .backgroundColor('#2196F3')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .onClick(() => {
              this.refreshCurrentData();
            })
          
          // 预警开关按钮
          Button(this.config.enabled ? '预警开启' : '预警关闭')
            .width('45%')
            .height(50)
            .backgroundColor(this.config.enabled ? '#2196F3' : '#F44336')
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .onClick(() => {
              this.toggleAlertEnabled();
            })
        }
        .width('90%')
        .height(50)
        .margin({ bottom: 20 })
        .justifyContent(FlexAlign.SpaceBetween)

        // 四个阈值方格
        Column({ space: 15 }) {
          this.ThresholdCard('温度', 'temperature', '°C', this.refreshKey)
          this.ThresholdCard('湿度', 'humidity', '%', this.refreshKey)
          this.ThresholdCard('光照', 'lightLevel', 'lux', this.refreshKey)
          this.ThresholdCard('二氧化碳', 'co2', 'ppm', this.refreshKey)
        }
        .width('90%')

        // 使用推荐数据按钮
        Button('使用推荐数据')
          .width('90%')
          .height(50)
          .backgroundColor('#388E3C')
          .fontSize(16)
          .onClick(() => {
            this.useRecommendedThresholds();
          })
          .margin({ top: 20, bottom: 30 })
      }
      .width('100%')
      .backgroundColor('#4CAF50')
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#4CAF50')
    .scrollBar(BarState.Auto)
  }



  @Builder
  ThresholdCard(title: string, type: 'temperature' | 'humidity' | 'lightLevel' | 'co2', unit: string, refreshKey: number) {
    Row() {
      // 左侧：阈值设置方格
      Column({ space: 8 }) {
        Text(title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .width('100%')
          .textAlign(TextAlign.Center)
        
        Row() {
          TextInput({ text: this.getThresholdValue(type, 'min') })
            .type(InputType.Number)
            .width(60)
            .height(35)
            .fontSize(14)
            .onChange((value: string) => {
              this.updateThreshold(type, value, this.getThresholdValue(type, 'max'));
            })
          Text(' - ')
            .fontSize(14)
            .fontColor('#666666')
          TextInput({ text: this.getThresholdValue(type, 'max') })
            .type(InputType.Number)
            .width(60)
            .height(35)
            .fontSize(14)
            .onChange((value: string) => {
              this.updateThreshold(type, this.getThresholdValue(type, 'min'), value);
            })
          Text(unit)
            .fontSize(14)
            .fontColor('#666666')
            .margin({ left: 5 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
      }
      .width('60%')
      .padding(10)
      .backgroundColor('#E8F5E9')
      .borderRadius(8)

      // 右侧：当前值显示方格
      Column() {
        Row() {
          Text(this.getThresholdValue(type, 'current'))
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.getCurrentValueColor(this.getAlertStatus(type)))
          
          // 预警指示灯
          Circle({ width: 12, height: 12 })
            .fill(this.getAlertColor(this.getAlertStatus(type)))
            .margin({ left: 8 })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        
        Text('当前值')
          .fontSize(12)
          .fontColor('#666666')
      }
      .width('30%')
      .padding(10)
      .backgroundColor(this.getBackgroundColor(this.getAlertStatus(type)))
      .borderRadius(8)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height(90)
    .justifyContent(FlexAlign.SpaceBetween)
  }

  // 获取阈值值
  private getThresholdValue(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2', field: 'min' | 'max' | 'current'): string {
    let threshold: AlertThreshold;
    
    if (type === 'temperature') {
      threshold = this.config.temperature;
    } else if (type === 'humidity') {
      threshold = this.config.humidity;
    } else if (type === 'lightLevel') {
      threshold = this.config.lightLevel;
    } else {
      threshold = this.config.co2;
    }
    
    if (field === 'min') {
      return threshold.minValue.toString();
    } else if (field === 'max') {
      return threshold.maxValue.toString();
    } else {
      return threshold.currentValue.toFixed(1);
    }
  }

  // 检查预警状态：0-正常，1-低于阈值，2-高于阈值
  private getAlertStatus(type: 'temperature' | 'humidity' | 'lightLevel' | 'co2'): number {
    let threshold: AlertThreshold;
    
    if (type === 'temperature') {
      threshold = this.config.temperature;
    } else if (type === 'humidity') {
      threshold = this.config.humidity;
    } else if (type === 'lightLevel') {
      threshold = this.config.lightLevel;
    } else {
      threshold = this.config.co2;
    }
    
    if (!this.config.enabled) {
      return 0; // 预警关闭时显示正常状态
    }
    
    const current = threshold.currentValue;
    if (current < threshold.minValue) {
      return 1; // 低于阈值
    } else if (current > threshold.maxValue) {
      return 2; // 高于阈值
    } else {
      return 0; // 正常范围
    }
  }

  // 获取指示灯颜色
  private getAlertColor(status: number): string {
    switch (status) {
      case 0: // 正常
        return '#4CAF50'; // 绿色
      case 1: // 低于阈值
        return '#2196F3'; // 蓝色
      case 2: // 高于阈值
        return '#F44336'; // 红色
      default:
        return '#4CAF50'; // 默认绿色
    }
  }

  // 获取当前值文本颜色
  private getCurrentValueColor(status: number): string {
    switch (status) {
      case 0: // 正常
        return '#4CAF50'; // 绿色
      case 1: // 低于阈值
        return '#2196F3'; // 蓝色
      case 2: // 高于阈值
        return '#F44336'; // 红色
      default:
        return '#4CAF50'; // 默认绿色
    }
  }

  // 获取背景颜色
  private getBackgroundColor(status: number): string {
    switch (status) {
      case 0: // 正常
        return '#E8F5E9'; // 浅绿色
      case 1: // 低于阈值
        return '#E3F2FD'; // 浅蓝色
      case 2: // 高于阈值
        return '#FFEBEE'; // 浅红色
      default:
        return '#E8F5E9'; // 默认浅绿色
    }
  }
}