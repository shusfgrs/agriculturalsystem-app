import { router } from '@kit.ArkUI';
import { mqttService } from '../services/MqttService';
import { ControlStateUtil, setProgrammaticUpdate, getProgrammaticUpdate } from '../services/ControlState';
import { SensorDataModel, sensorDataModel } from '../services/SensorDataModel';
import { promptAction } from '@kit.ArkUI';
import { AppStorageUtil } from '../services/AppStorageUtil';

@Entry
@Component
struct LightPage {
  @State sensorData: SensorDataModel = sensorDataModel;
  @StorageLink('lightAutoMode') lightAutoMode: boolean = true;
  @StorageLink('is_connected') isConnected: boolean = false;
  @State currentLightLevel: number = 300;
  @State eastBrightness: number = 50;
  @State westBrightness: number = 50;
  @State southBrightness: number = 50;
  @State northBrightness: number = 50;
  @State lightDirection: string = '东南';
  @State recommendedStrength: number = 400;
  @State recommendedDirection: string = '东南';
  @State isMqttMode: boolean = false;
  @State currentTime: string = '';
  private timeIntervalId: number = -1;

  aboutToAppear(): void {
    this.isMqttMode = AppStorageUtil.isConnected();
    this.currentLightLevel = this.sensorData.lightLevel;
    this.startTimeUpdate();
    // 初始化光照方向
    this.lightDirection = this.calculateLightDirection(new Date());
    console.log('[LightPage] aboutToAppear, isMqttMode=' + this.isMqttMode + ', lightAutoMode=' + this.lightAutoMode);
  }

  aboutToDisappear(): void {
    this.stopTimeUpdate();
  }

  private startTimeUpdate(): void {
    this.updateCurrentTime();
    this.timeIntervalId = setInterval(() => {
      this.updateCurrentTime();
    }, 1000);
  }

  private stopTimeUpdate(): void {
    if (this.timeIntervalId !== -1) {
      clearInterval(this.timeIntervalId);
      this.timeIntervalId = -1;
    }
  }

  private updateCurrentTime(): void {
    const now = new Date();
    const hours = now.getHours().toString().padStart(2, '0');
    const minutes = now.getMinutes().toString().padStart(2, '0');
    const seconds = now.getSeconds().toString().padStart(2, '0');
    this.currentTime = `${hours}:${minutes}:${seconds}`;
    
    // 更新光照方向
    this.lightDirection = this.calculateLightDirection(now);
  }

  private calculateLightDirection(currentTime: Date): string {
    const hours = currentTime.getHours();
    const minutes = currentTime.getMinutes();
    
    // 将时间转换为分钟数，便于比较
    const totalMinutes = hours * 60 + minutes;
    
    // 根据您提供的时间-方向对应关系
    if (totalMinutes >= 0 && totalMinutes < 360) { // 00:00 - 05:59
      return '无';
    } else if (totalMinutes >= 360 && totalMinutes < 420) { // 06:00 - 06:59
      return '东偏北';
    } else if (totalMinutes >= 420 && totalMinutes < 480) { // 07:00 - 07:59
      return '东偏南';
    } else if (totalMinutes >= 480 && totalMinutes < 540) { // 08:00 - 08:59
      return '东偏南';
    } else if (totalMinutes >= 540 && totalMinutes < 600) { // 09:00 - 09:59
      return '东南偏东';
    } else if (totalMinutes >= 600 && totalMinutes < 660) { // 10:00 - 10:59
      return '东南偏南';
    } else if (totalMinutes >= 660 && totalMinutes < 720) { // 11:00 - 11:59
      return '南偏东';
    } else if (totalMinutes >= 720 && totalMinutes < 780) { // 12:00 - 12:59
      return '南偏西';
    } else if (totalMinutes >= 780 && totalMinutes < 840) { // 13:00 - 13:59
      return '南偏西';
    } else if (totalMinutes >= 840 && totalMinutes < 900) { // 14:00 - 14:59
      return '南偏西';
    } else if (totalMinutes >= 900 && totalMinutes < 960) { // 15:00 - 15:59
      return '西南偏南';
    } else if (totalMinutes >= 960 && totalMinutes < 1020) { // 16:00 - 16:59
      return '西南偏西';
    } else if (totalMinutes >= 1020 && totalMinutes < 1080) { // 17:00 - 17:59
      return '西偏南';
    } else if (totalMinutes >= 1080 && totalMinutes < 1140) { // 18:00 - 18:59
      return '西偏南';
    } else { // 19:00 - 23:59
      return '无';
    }
  }



  private toggleAutoMode(): void {
    const newAutoMode = !this.lightAutoMode;
    console.log('[LightPage] toggleAutoMode: ' + this.lightAutoMode + ' -> ' + newAutoMode);
    ControlStateUtil.updateLight(true, newAutoMode);
    if (this.isMqttMode) {
      mqttService.publishLightCommand(true, newAutoMode);
    }
  }

  private updateBrightness(): void {
    if (this.isMqttMode) {
      mqttService.publishLightDirectionalCommand(
        this.eastBrightness,
        this.westBrightness,
        this.southBrightness,
        this.northBrightness
      );
    }
  }

  build() {
    Scroll() {
      Column() {
        Row() {
          Text('<')
            .fontSize(24)
            .onClick(() => {
              router.back();
            });
          Text('智能光照')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 20 });
        }
        .width('90%')
        .margin({ top: 20, bottom: 30 });

        // 当前时间显示方格
        Row({ space: 10 }) {
          Column() {
            Text('当前时间')
              .fontSize(14)
              .fontColor('#666666');
            Text(this.currentTime)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#4CAF50')
              .margin({ top: 5 });
          }
          .width('100%')
          .height(80)
          .padding(15)
          .backgroundColor('#FFFFFF')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);
        }
        .width('90%')
        .margin({ bottom: 20 });

        Row({ space: 10 }) {
          Column() {
            Text('当前光照强度')
              .fontSize(14)
              .fontColor('#666666');
            Row({ space: 5 }) {
              Text(`${this.sensorData.lightLevel.toFixed(0)}`)
                .fontSize(24)
                .fontWeight(FontWeight.Bold);
              Text(' lux')
                .fontSize(14)
                .fontColor('#666666');
            }
            .margin({ top: 5 });
          }
          .width('48%')
          .height(80)
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);

          Column() {
            Text('当前光照方向')
              .fontSize(14)
              .fontColor('#666666');
            Text(this.lightDirection)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .margin({ top: 5 });
          }
          .width('48%')
          .height(80)
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);
        }
        .width('90%')
        .margin({ bottom: 20 });

        Column({ space: 15 }) {
          this.LightSliderBuilder('东向灯强', this.eastBrightness, (value: number) => {
            this.eastBrightness = value;
            this.updateBrightness();
          });

          this.LightSliderBuilder('西向灯强', this.westBrightness, (value: number) => {
            this.westBrightness = value;
            this.updateBrightness();
          });

          this.LightSliderBuilder('南向灯强', this.southBrightness, (value: number) => {
            this.southBrightness = value;
            this.updateBrightness();
          });

          this.LightSliderBuilder('北向灯强', this.northBrightness, (value: number) => {
            this.northBrightness = value;
            this.updateBrightness();
          });
        }
        .width('90%')
        .margin({ bottom: 20 });

        Column() {
          Row() {
            Text('补光设备自适应调节')
              .fontSize(16)
              .fontWeight(FontWeight.Medium);
            Blank();
            Text(this.lightAutoMode ? '已开启' : '已关闭')
              .fontSize(14)
              .fontColor(this.lightAutoMode ? '#4CAF50' : '#F44336');
          }
          .width('100%')
          .padding({ left: 15, right: 15, top: 15, bottom: 10 });

          Divider();

          Row() {
            Text('推荐补光强')
              .fontSize(14);
            Text(`${this.recommendedStrength.toString()} k`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .margin({ left: 5 });
            Blank();
            Text('补光方向')
              .fontSize(14);
            Text(`${this.recommendedDirection}`)
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .margin({ left: 5 });
          }
          .width('100%')
          .padding({ left: 15, right: 15, top: 10, bottom: 10 });

          Divider();

          // 自适应按钮
          Button(this.lightAutoMode ? '关闭自适应模式' : '开启自适应模式')
            .width('50%')
            .height(50)
            .fontSize(16)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#4CAF50')
            .fontColor('#FFFFFF')
            .borderRadius(8)
            .margin({ left: 15, right: 15, top: 15, bottom: 15 })
            .onClick(() => {
              this.toggleAutoMode();
            });
        }
        .width('90%')
        .backgroundColor('#E8F5E9')
        .borderRadius(10)
        .margin({ bottom: 20 });


      }
      .width('100%')
      .backgroundColor('#4CAF50');
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#4CAF50')
    .scrollBar(BarState.Auto);
  }

  @Builder
  LightSliderBuilder(label: string, brightness: number, onChange: (value: number) => void) {
    Row({ space: 10 }) {
      Text(label)
        .fontSize(16)
        .width('25%');

      Slider({
        value: brightness,
        min: 0,
        max: 100,
        step: 5,
        style: SliderStyle.OutSet
      })
        .blockColor('#388E3C')
        .trackColor('#C8E6C9')
        .width('60%')
        .onChange((sliderValue: number) => {
          const roundedValue = Math.round(sliderValue);
          onChange(roundedValue);
        });

      Column() {
        Circle({ width: 12, height: 12 })
          .fill(this.isMqttMode ? '#4CAF50' : '#F44336');
        Text(this.isMqttMode ? '已连接' : '离线')
          .fontSize(8)
          .fontColor(this.isMqttMode ? '#4CAF50' : '#F44336')
          .margin({ top: 2 });
      }
      .width('15%')
      .justifyContent(FlexAlign.Center)
      .alignItems(HorizontalAlign.Center);
    }
    .width('100%')
    .height(60) // 高度减少为原来的2/3
    .padding(12)
    .backgroundColor('#E8F5E9')
    .borderRadius(10)
    .alignItems(VerticalAlign.Center);
  }
}