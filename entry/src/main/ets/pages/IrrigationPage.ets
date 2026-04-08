import { router } from '@kit.ArkUI';
import { mqttService } from '../services/MqttService';
import { ControlStateUtil, setProgrammaticUpdate, getProgrammaticUpdate } from '../services/ControlState';
import { SensorDataModel, sensorDataModel } from '../services/SensorDataModel';
import { promptAction } from '@kit.ArkUI';
import { AppStorageUtil } from '../services/AppStorageUtil';

@Entry
@Component
struct IrrigationPage {
  @State sensorData: SensorDataModel = sensorDataModel;
  @StorageLink('irrigationOn') irrigationOn: boolean = false;
  @StorageLink('irrigationAutoMode') irrigationAutoMode: boolean = true;
  @StorageLink('targetMoisture') targetMoisture: number = 50;
  @StorageLink('is_connected') isConnected: boolean = false;
  @State tankWaterLevel: number = 80;
  @State pumpEfficiency: number = 85;
  @State isMqttMode: boolean = false;
  @State recommendedPumpEfficiency: number = 92;
  @State estimatedIrrigationTime: number = 240;
  @State exhaustFanOn: boolean = false;
  @State ventilationOn: boolean = false;
  @State adaptiveStatus: string = '';

  aboutToAppear(): void {
    this.isMqttMode = AppStorageUtil.isConnected();
    console.log('[IrrigationPage] aboutToAppear, isMqttMode=' + this.isMqttMode + ', irrigationOn=' + this.irrigationOn + ', irrigationAutoMode=' + this.irrigationAutoMode);
  }

  private toggleIrrigation(): void {
    if (this.irrigationAutoMode && this.isMqttMode) {
      promptAction.showDialog({
        title: '自动模式提示',
        message: '当前处于自动模式，系统会根据土壤湿度自动控制灌溉。\\n\\n手动操作可能会被自动控制覆盖，是否继续？',
        buttons: [
          { text: '取消', color: '#888888' },
          { text: '继续操作', color: '#4CAF50' }
        ]
      }, (err, data) => {
        if (!err && data.index === 1) {
          this.doToggleIrrigation();
        }
      });
    } else {
      this.doToggleIrrigation();
    }
  }

  private doToggleIrrigation(): void {
    const newState = !this.irrigationOn;
    console.log('[IrrigationPage] doToggleIrrigation: ' + this.irrigationOn + ' -> ' + newState);
    ControlStateUtil.updateIrrigation(newState, this.irrigationAutoMode, this.targetMoisture);
    if (this.isMqttMode) {
      mqttService.publishIrrigationCommand(newState, this.irrigationAutoMode, this.targetMoisture);
    }
  }

  private toggleAutoMode(): void {
    const newAutoMode = !this.irrigationAutoMode;
    console.log('[IrrigationPage] toggleAutoMode: ' + this.irrigationAutoMode + ' -> ' + newAutoMode);
    ControlStateUtil.updateIrrigation(this.irrigationOn, newAutoMode, this.targetMoisture);
    if (this.isMqttMode) {
      mqttService.publishIrrigationCommand(this.irrigationOn, newAutoMode, this.targetMoisture);
    }
  }

  private updateTargetMoisture(value: number): void {
    console.log('[IrrigationPage] updateTargetMoisture: ' + value);
    ControlStateUtil.updateIrrigation(this.irrigationOn, undefined, value);
    if (this.isMqttMode) {
      mqttService.publishTargetMoistureCommand(value);
    }
  }

  private refreshData(): void {
    console.log('[IrrigationPage] refreshData');
    // 模拟数据刷新效果 - 创建一个新的SensorDataModel实例
    const newData = new SensorDataModel();
    // 复制当前数据到新实例
    newData.temperature = sensorDataModel.temperature;
    newData.humidity = sensorDataModel.humidity;
    newData.soilMoisture = sensorDataModel.soilMoisture;
    newData.lightLevel = sensorDataModel.lightLevel;
    newData.waterLevel = sensorDataModel.waterLevel;
    newData.co2 = sensorDataModel.co2;
    newData.timestamp = sensorDataModel.timestamp;

    this.sensorData = newData;
    if (this.isMqttMode) {
      // 如果是MQTT模式，可以请求最新数据
      promptAction.showToast({
        message: '数据已刷新',
        duration: 1500
      });
    } else {
      promptAction.showToast({
        message: '本地数据已刷新',
        duration: 1500
      });
    }
  }

  private refreshTemperature(): void {
    console.log('[IrrigationPage] refreshTemperature');
    // 模拟温度数据刷新
    const newData = new SensorDataModel();
    newData.temperature = sensorDataModel.temperature;
    newData.humidity = this.sensorData.humidity;
    newData.soilMoisture = this.sensorData.soilMoisture;
    newData.lightLevel = this.sensorData.lightLevel;
    newData.waterLevel = this.sensorData.waterLevel;
    newData.co2 = this.sensorData.co2;
    newData.timestamp = Date.now();

    this.sensorData = newData;
    promptAction.showToast({
      message: '温度数据已刷新',
      duration: 1000
    });
  }

  private refreshHumidity(): void {
    console.log('[IrrigationPage] refreshHumidity');
    // 模拟湿度数据刷新
    const newData = new SensorDataModel();
    newData.temperature = this.sensorData.temperature;
    newData.humidity = sensorDataModel.humidity;
    newData.soilMoisture = this.sensorData.soilMoisture;
    newData.lightLevel = this.sensorData.lightLevel;
    newData.waterLevel = this.sensorData.waterLevel;
    newData.co2 = this.sensorData.co2;
    newData.timestamp = Date.now();

    this.sensorData = newData;
    promptAction.showToast({
      message: '湿度数据已刷新',
      duration: 1000
    });
  }

  private toggleExhaustFan(): void {
    this.exhaustFanOn = !this.exhaustFanOn;
    console.log('[IrrigationPage] toggleExhaustFan: ' + this.exhaustFanOn);
    if (this.isMqttMode) {
      // 如果是MQTT模式，发送控制命令
      mqttService.publishExhaustFanCommand(this.exhaustFanOn);
    }
    promptAction.showToast({
      message: this.exhaustFanOn ? '排气扇已开启' : '排气扇已关闭',
      duration: 1000
    });
  }

  private toggleVentilation(): void {
    this.ventilationOn = !this.ventilationOn;
    console.log('[IrrigationPage] toggleVentilation: ' + this.ventilationOn);
    if (this.isMqttMode) {
      // 如果是MQTT模式，发送控制命令
      mqttService.publishVentilationCommand(this.ventilationOn);
    }
    promptAction.showToast({
      message: this.ventilationOn ? '通风口已开启' : '通风口已关闭',
      duration: 1000
    });
  }

  private adaptiveWaterControl(): void {
    console.log('[IrrigationPage] adaptiveWaterControl');
    
    // 基于湿度和温度自动调节水泵
    const humidity = this.sensorData.humidity;
    const temperature = this.sensorData.temperature;
    
    let newPumpEfficiency = 85; // 默认值
    let status = '';
    
    if (humidity < 30) {
      // 湿度低，增加水泵效率
      newPumpEfficiency = 95;
      status = '因为湿度过低自动增加了水泵效率';
    } else if (humidity > 80) {
      // 湿度高，降低水泵效率
      newPumpEfficiency = 60;
      status = '因为湿度过高自动降低了水泵效率';
    } else if (temperature > 30) {
      // 温度高，适当增加水泵效率
      newPumpEfficiency = 90;
      status = '因为温度过高自动调整了水泵效率';
    } else {
      status = '当前环境条件良好，维持正常水泵效率';
    }
    
    this.pumpEfficiency = newPumpEfficiency;
    this.adaptiveStatus = status;
    
    promptAction.showToast({
      message: '自适应水量控制已执行',
      duration: 1500
    });
  }

  private adaptiveTemperatureControl(): void {
    console.log('[IrrigationPage] adaptiveTemperatureControl');
    
    const temperature = this.sensorData.temperature;
    const humidity = this.sensorData.humidity;
    
    let status = '';
    
    if (temperature > 32 || humidity > 85) {
      // 温度过高或湿度过高，开启排气扇和通风口
      this.exhaustFanOn = true;
      this.ventilationOn = true;
      status = `因为温度${temperature}°C${humidity > 85 ? '和湿度过高' : '过高'}自动打开了排气扇和通风口`;
    } else if (temperature < 15) {
      // 温度过低，关闭排气扇和通风口
      this.exhaustFanOn = false;
      this.ventilationOn = false;
      status = '因为温度过低自动关闭了排气扇和通风口';
    } else if (temperature > 28) {
      // 温度较高，只开启通风口
      this.exhaustFanOn = false;
      this.ventilationOn = true;
      status = '因为温度较高自动打开了通风口';
    } else {
      status = '当前温度适宜，维持环境控制设备状态';
    }
    
    this.adaptiveStatus = status;
    
    // 如果是MQTT模式，发送控制命令
    if (this.isMqttMode) {
      if (this.exhaustFanOn !== this.exhaustFanOn) {
        mqttService.publishExhaustFanCommand(this.exhaustFanOn);
      }
      if (this.ventilationOn !== this.ventilationOn) {
        mqttService.publishVentilationCommand(this.ventilationOn);
      }
    }
    
    promptAction.showToast({
      message: '自适应温度控制已执行',
      duration: 1500
    });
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
          Text('智能温湿度控制')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 20 });
        }
        .width('90%')
        .margin({ top: 20, bottom: 30 });

        // 第一行：温度和湿度
        Row({ space: 10 }) {
          Column() {
            Text('当前温度')
              .fontSize(14)
              .fontColor('#666666');
            Text(`${this.sensorData.temperature.toFixed(1)}°C`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FF9800')
              .margin({ top: 5 });
            Button('刷新')
              .width('100%')
              .height(28)
              .fontSize(12)
              .backgroundColor('#FF9800')
              .fontColor('#FFFFFF')
              .margin({ top: 8 })
              .onClick(() => {
                this.refreshTemperature();
              });
          }
          .width('45%')
          .height(120)
          .padding(10)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);

          Column() {
            Text('当前湿度')
              .fontSize(14)
              .fontColor('#666666');
            Text(`${this.sensorData.humidity.toFixed(0)}%`)
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor('#2196F3')
              .margin({ top: 5 });
            Button('刷新')
              .width('100%')
              .height(28)
              .fontSize(12)
              .backgroundColor('#2196F3')
              .fontColor('#FFFFFF')
              .margin({ top: 8 })
              .onClick(() => {
                this.refreshHumidity();
              });
          }
          .width('45%')
          .height(120)
          .padding(10)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);
        }
        .width('90%')
        .margin({ bottom: 10 });

        // 第二行：排气扇和通风口
        Row({ space: 10 }) {
          Column() {
            Text('排气扇')
              .fontSize(14)
              .fontColor('#666666');
            Button(this.exhaustFanOn ? '关闭' : '开启')
              .width('100%')
              .height(28)
              .fontSize(12)
              .backgroundColor(this.exhaustFanOn ? '#FF5722' : '#4CAF50')
              .fontColor('#FFFFFF')
              .margin({ top: 8 })
              .onClick(() => {
                this.toggleExhaustFan();
              });
          }
          .width('45%')
          .height(80)
          .padding(10)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);

          Column() {
            Text('通风口')
              .fontSize(14)
              .fontColor('#666666');
            Button(this.ventilationOn ? '关闭' : '开启')
              .width('100%')
              .height(28)
              .fontSize(12)
              .backgroundColor(this.ventilationOn ? '#FF5722' : '#4CAF50')
              .fontColor('#FFFFFF')
              .margin({ top: 8 })
              .onClick(() => {
                this.toggleVentilation();
              });
          }
          .width('45%')
          .height(80)
          .padding(10)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center);
        }
        .width('90%')
        .margin({ bottom: 20 });



        Column({ space: 15 }) {
          Column() {
            Row() {
              Text('水箱水量')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Blank();
              Text('不可由app进行调节')
                .fontSize(12)
                .fontColor('#666666')
                .fontWeight(FontWeight.Bold);
            }
            .width('100%')
            .margin({ bottom: 10 });

            Row() {
              Text('当前: ')
                .fontSize(14);
              Text(`${this.tankWaterLevel}%`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold);
            }
            .width('100%')
            .margin({ bottom: 8 });

            Slider({
              value: this.tankWaterLevel,
              min: 0,
              max: 100,
              step: 1,
              style: SliderStyle.OutSet
            })
              .blockColor('#388E3C')
              .trackColor('#C8E6C9')
              .enabled(false);
          }
          .width('100%')
          .height(100) // 高度减少为原来的2/3
          .padding(12)
          .backgroundColor('#E8F5E9')
          .borderRadius(10);

          Column() {
            Row() {
              Text('水泵能效')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Blank();
              Text(this.pumpEfficiency === 0 ? '关闭' : '开启')
                .fontSize(12)
                .fontColor(this.pumpEfficiency === 0 ? '#F44336' : '#4CAF50')
                .fontWeight(FontWeight.Bold);
            }
            .width('100%')
            .margin({ bottom: 10 });

            Row() {
              Text('当前: ')
                .fontSize(14);
              Text(`${this.pumpEfficiency}%`)
                .fontSize(14)
                .fontWeight(FontWeight.Bold);
            }
            .width('100%')
            .margin({ bottom: 8 });

            Slider({
              value: this.pumpEfficiency,
              min: 0,
              max: 100,
              step: 1,
              style: SliderStyle.OutSet
            })
              .blockColor('#388E3C')
              .trackColor('#C8E6C9')
              .onChange((value: number) => {
                this.pumpEfficiency = Math.round(value);
              });
          }
          .width('100%')
          .height(100) // 高度减少为原来的2/3
          .padding(12)
          .backgroundColor('#E8F5E9')
          .borderRadius(10);
        }
        .width('90%')
        .margin({ bottom: 20 });



        // 自适应控制按钮
        Row({ space: 10 }) {
          Button('自适应温度控制')
            .width('45%')
            .height(50)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#FF9800')
            .fontColor('#FFFFFF')
            .borderRadius(8)
            .onClick(() => {
              this.adaptiveTemperatureControl();
            });

          Button('自适应水量控制')
            .width('45%')
            .height(50)
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .backgroundColor('#2196F3')
            .fontColor('#FFFFFF')
            .borderRadius(8)
            .onClick(() => {
              this.adaptiveWaterControl();
            });
        }
        .width('90%')
        .margin({ bottom: 15 });

        // 自适应控制状态说明
        Row() {
          Text(this.adaptiveStatus)
            .fontSize(12)
            .fontColor('#666666')
            .textAlign(TextAlign.Center)
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis });
        }
        .width('90%')
        .padding(10)
        .backgroundColor('#F5F5F5')
        .borderRadius(5)
        .margin({ bottom: 30 });
      }
      .width('100%')
      .backgroundColor('#4CAF50');
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#4CAF50')
    .scrollBar(BarState.Auto);
  }
}