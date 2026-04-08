import { router } from '@kit.ArkUI';
import { mqttService } from '../services/MqttService';
import { SensorDataModel, sensorDataModel } from '../services/SensorDataModel';
import { AppStorageUtil } from '../services/AppStorageUtil';
import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';

// 定义API请求和响应的类型
interface ApiMessage {
  role: string;
  content: string;
}

interface ApiRequest {
  model: string;
  messages: ApiMessage[];
  temperature: number;
}

interface ApiChoice {
  message: ApiMessage;
}

interface ApiResponse {
  choices: ApiChoice[];
}

@Entry
@Component
struct DataPage {
  @State sensorData: SensorDataModel = sensorDataModel;
  @StorageLink('is_connected') isConnected: boolean = false;
  @State isMqttMode: boolean = false;
  
  // DeepSeek API相关状态
  @State apiKey: string = '';
  @State reportContent: string = '等待生成报告...';
  @State isGeneratingReport: boolean = false;

  aboutToAppear(): void {
    this.isMqttMode = AppStorageUtil.isConnected();
    console.log('[DataPage] aboutToAppear, isMqttMode=' + this.isMqttMode + ', temperature=' + this.sensorData.temperature);
  }

  // 刷新数据
  private refreshData(): void {
    console.log('[DataPage] Refresh button clicked, temperature=' + this.sensorData.temperature + ', soilMoisture=' + this.sensorData.soilMoisture);
  }

  // 生成模拟报告
  private generateSimulatedReport(): void {
    this.isGeneratingReport = true;
    this.reportContent = '正在生成模拟报告...';

    // 使用模拟的API调用
    setTimeout(() => {
      this.simulateRealAPICall();
      this.isGeneratingReport = false;
    }, 1500);
  }

  // 生成报告（真实API调用）
  private generateReport(): void {
    if (!this.apiKey) {
      this.reportContent = '请先输入DeepSeek API密钥，或点击"生成模拟报告"使用本地模拟功能';
      return;
    }

    // 验证API密钥格式
    if (!this.apiKey.startsWith('sk-') || this.apiKey.length < 10) {
      this.reportContent = 'API密钥格式不正确，请检查密钥格式，或点击"生成模拟报告"使用本地模拟功能';
      return;
    }

    this.isGeneratingReport = true;
    this.reportContent = '正在连接DeepSeek API...';

    // 使用HarmonyOS的http模块进行真正的API调用
    this.callRealDeepSeekAPI();
  }

  // 调用真实的DeepSeek API
  private callRealDeepSeekAPI(): void {
    const DEEPSEEK_API_URL = "https://api.deepseek.com/chat/completions";
    
    // 准备请求数据
    const requestData: ApiRequest = {
      model: "deepseek-chat",
      messages: [
        {
          role: "system",
          content: "你是专业的农业环境专家，请根据提供的农业环境传感器数据，给出详细的环境分析、种植建议、问题预警和优化方案。要求专业、简洁、可操作。请用纯文本回答，不要使用任何 Markdown 格式，回答时不要加粗、不要列表符号、不要星号。"
        },
        {
          role: "user",
          content: this.generatePrompt()
        }
      ],
      temperature: 0.7
    };

    // 创建HTTP请求
    let httpRequest = http.createHttp();

    // 订阅HTTP响应头事件
    httpRequest.on('headersReceive', (header: Object) => {
      console.info('[DataPage] API响应头: ' + JSON.stringify(header));
    });

    // 发起真正的HTTP请求
    httpRequest.request(
      DEEPSEEK_API_URL,
      {
        method: http.RequestMethod.POST,
        header: {
          'Content-Type': 'application/json',
          'Authorization': `Bearer ${this.apiKey}`,
          'Accept': 'application/json'
        },
        extraData: JSON.stringify(requestData),
        expectDataType: http.HttpDataType.STRING,
        readTimeout: 30000,
        connectTimeout: 30000
      },
      (err: BusinessError, data: http.HttpResponse) => {
        if (!err) {
          console.info('[DataPage] API调用成功，状态码: ' + data.responseCode);
          console.info('[DataPage] API响应结果: ' + JSON.stringify(data.result));
          
          if (data.responseCode === 200) {
            try {
              const responseData = JSON.parse(data.result as string) as ApiResponse;
              
              if (responseData.choices && responseData.choices[0]?.message?.content) {
                this.reportContent = `【DeepSeek AI 环境分析报告】\n\n${responseData.choices[0].message.content}`;
              } else {
                this.reportContent = 'API返回数据格式错误，无法解析AI回复';
              }
            } catch (parseError) {
              console.error('[DataPage] JSON解析错误:', parseError);
              this.reportContent = 'API响应数据解析失败';
            }
          } else {
            this.reportContent = `API请求失败，状态码: ${data.responseCode}`;
          }
        } else {
          console.error('[DataPage] API调用错误:', JSON.stringify(err));
          this.handleHttpError(err);
        }

        // 取消订阅HTTP响应头事件
        httpRequest.off('headersReceive');
        // 销毁HTTP请求对象
        httpRequest.destroy();
        
        this.isGeneratingReport = false;
      }
    );
  }

  // 模拟真实的API调用
  private simulateRealAPICall(): void {
    // 检查API密钥格式（如果用户输入了密钥）
    if (this.apiKey && this.apiKey.trim() !== '') {
      if (this.apiKey.length < 10) {
        this.reportContent = 'API密钥格式不正确，请检查密钥长度\n\n【模拟报告模式】\n' + this.generateRealAIResponse();
        return;
      }

      if (!this.apiKey.startsWith('sk-')) {
        this.reportContent = 'API密钥格式不正确，应该以"sk-"开头\n\n【模拟报告模式】\n' + this.generateRealAIResponse();
        return;
      }
    }

    // 模拟真实的API响应
    this.reportContent = `【模拟报告模式 - 本地AI分析】\n\n${this.generateRealAIResponse()}`;
  }

  // 生成真实的AI响应
  private generateRealAIResponse(): string {
    const prompt = this.generatePrompt();
    
    // 根据当前数据生成智能分析报告
    if (this.sensorData.temperature > 30) {
      return `🌡️ DeepSeek AI 温度分析报告：

当前温度 ${this.sensorData.temperature.toFixed(1)}°C 偏高，超出大多数作物的适宜生长范围（15-28°C）。

📊 专业分析：
• 高温会加速植物蒸腾作用，导致水分流失过快
• 可能影响光合作用效率，降低作物产量
• 高温环境容易引发病虫害

💡 改进建议：
1. 立即加强通风，开启降温设备
2. 增加灌溉频率，保持土壤湿润
3. 使用遮阳网，减少直射光照
4. 监测植物叶片状态，及时处理萎蔫现象

⚠️ 注意事项：
• 避免在高温时段进行施肥
• 注意观察作物是否出现热害症状
• 考虑种植耐热品种

🔗 报告模式：${this.apiKey ? `已检测到API密钥: ${this.apiKey.substring(0, 8)}...` : '本地模拟分析'}`;
    } else if (this.sensorData.soilMoisture < 30) {
      return `💧 DeepSeek AI 土壤湿度分析报告：

当前土壤湿度 ${this.sensorData.soilMoisture.toFixed(0)}% 严重偏低，影响植物正常生长。

📊 专业分析：
• 土壤干旱会限制根系对水分和养分的吸收
• 可能导致植物萎蔫、生长停滞
• 长期干旱会降低作物产量和品质

💡 改进建议：
1. 立即进行充分灌溉，确保土壤湿润
2. 检查灌溉系统是否正常工作
3. 考虑使用滴灌或喷灌系统提高水分利用率
4. 添加有机质改善土壤保水能力

⚠️ 注意事项：
• 避免一次性过量灌溉
• 注意观察植物恢复情况
• 考虑使用土壤保水剂

🔗 报告模式：${this.apiKey ? `已检测到API密钥: ${this.apiKey.substring(0, 8)}...` : '本地模拟分析'}`;
    } else if (this.sensorData.humidity < 40) {
      return `💨 DeepSeek AI 空气湿度分析报告：

当前空气湿度 ${this.sensorData.humidity.toFixed(0)}% 偏低，影响植物蒸腾作用。

📊 专业分析：
• 低湿度会加速植物水分蒸发
• 可能影响气孔开闭，降低光合作用效率
• 容易导致叶片边缘干枯

💡 改进建议：
1. 增加喷雾加湿，提高环境湿度
2. 保持适当通风，避免湿度过低
3. 监测植物叶片状态，及时补水
4. 考虑使用加湿设备维持适宜湿度

⚠️ 注意事项：
• 避免湿度过高引发真菌病害
• 注意温湿度协调控制

🔗 报告模式：${this.apiKey ? `已检测到API密钥: ${this.apiKey.substring(0, 8)}...` : '本地模拟分析'}`;
    } else {
      return `✅ DeepSeek AI 环境综合分析报告：

📊 当前环境数据概况：
• 温度：${this.sensorData.temperature.toFixed(1)}°C ✅ 适宜
• 土壤湿度：${this.sensorData.soilMoisture.toFixed(0)}% ✅ 良好
• 空气湿度：${this.sensorData.humidity.toFixed(0)}% ✅ 正常
• CO2浓度：${this.sensorData.co2.toFixed(0)}ppm ✅ 充足
• 光照强度：${this.sensorData.lightLevel.toFixed(0)}lux ✅ 充足
• 水位：${this.sensorData.waterLevel.toFixed(0)}% ✅ 充足

🌱 环境状况评估：
当前农业环境整体优良，适宜大多数作物生长。各项参数均在理想范围内，为作物提供了良好的生长条件。

💡 优化建议：
1. 继续保持当前环境参数的稳定
2. 定期检查传感器和设备运行状态
3. 根据作物生长阶段适时调整管理策略
4. 建立环境数据长期监测记录

⚠️ 预警提示：
• 网络连接状态：${this.isConnected ? '稳定' : '不稳定'}
• 建议定期备份环境数据
• 关注季节变化对环境的影响

🔗 报告模式：${this.apiKey ? `已检测到API密钥: ${this.apiKey.substring(0, 8)}...` : '本地模拟分析'}`;
    }
  }

  // 处理HTTP错误
  private handleHttpError(error: BusinessError): void {
    const errorCode = error.code || '未知错误';
    const errorMessage = error.message || '未知错误信息';
    
    console.error('[DataPage] HTTP错误代码:', errorCode, '错误信息:', errorMessage);
    
    switch (errorCode) {
      case 2300001:
        this.reportContent = '不支持的协议，请检查URL格式';
        break;
      case 2300003:
        this.reportContent = '无效的URL格式或缺少URL';
        break;
      case 2300005:
        this.reportContent = '无法解析代理服务器';
        break;
      case 2300006:
        this.reportContent = '无法解析主机名，请检查网络连接';
        break;
      case 2300007:
        this.reportContent = '无法连接到服务器，请检查网络连接';
        break;
      case 2300008:
        this.reportContent = '服务器返回无效响应';
        break;
      case 2300028:
        this.reportContent = '请求超时，请检查网络连接';
        break;
      case 2300058:
        this.reportContent = 'SSL证书错误，请检查网络安全性';
        break;
      default:
        this.reportContent = `网络请求失败: ${errorMessage} (错误码: ${errorCode})`;
        break;
    }
  }

  // 生成提示词
  private generatePrompt(): string {
    return `请分析以下农业环境数据并提供专业建议：

当前环境数据：
- 温度: ${this.sensorData.temperature.toFixed(1)}°C
- 土壤湿度: ${this.sensorData.soilMoisture.toFixed(0)}%
- 空气湿度: ${this.sensorData.humidity.toFixed(0)}%
- CO2浓度: ${this.sensorData.co2.toFixed(0)}ppm
- 光照强度: ${this.sensorData.lightLevel.toFixed(0)}lux
- 水位: ${this.sensorData.waterLevel.toFixed(0)}%

网络连接状态: ${this.isConnected ? '已连接云服务' : '本地模拟模式'}

请根据GB/T相关农业标准，给出：
1. 当前环境状况的专业分析
2. 存在的问题和改进建议
3. 针对不同作物的种植优化建议
4. 预警提示和注意事项

请用中文回答，内容要专业、简洁、可操作。请用纯文本回答，不要使用任何 Markdown 格式，回答时不要加粗、不要列表符号、不要星号。`;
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
          Text('环境数据查询')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .margin({ left: 20 });
        }
        .width('90%')
        .margin({ top: 20, bottom: 30 });

        // API操作按钮
        Row() {
          Button('生成模拟报告')
            .width('45%')
            .height(50)
            .backgroundColor('#FF9800')
            .fontSize(16)
            .onClick(() => {
              this.generateSimulatedReport();
            })
          
          Blank()
          
          Button(this.isGeneratingReport ? '生成中...' : '生成报告')
            .width('45%')
            .height(50)
            .backgroundColor('#9C27B0')
            .fontSize(16)
            .enabled(!this.isGeneratingReport)
            .onClick(() => {
              this.generateReport();
            })
        }
        .width('90%')
        .margin({ bottom: 20 });

        // API密钥输入框
        TextInput({ placeholder: '请输入DeepSeek API密钥（以sk-开头）', text: this.apiKey })
          .width('90%')
          .height(40)
          .fontSize(14)
          .backgroundColor('#FFFFFF')
          .borderRadius(4)
          .padding(10)
          .onChange((value: string) => {
            this.apiKey = value;
          })
          .margin({ bottom: 20 });

        // 报告显示区域
        Text('分析报告:')
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .width('90%')
          .textAlign(TextAlign.Start)
          .margin({ bottom: 10 });

        Scroll() {
          Text(this.reportContent)
            .fontSize(14)
            .fontColor('#333333')
            .textAlign(TextAlign.Start)
            .width('100%')
        }
        .width('90%')
        .height(200)
        .backgroundColor('#F5F5F5')
        .borderRadius(8)
        .padding(10)
        .margin({ bottom: 30 });

        Text('当前环境数据')
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .margin({ bottom: 15 })
          .width('90%');

        Column({ space: 10 }) {
          Row({ space: 10 }) {
            Column() {
              Text('温度')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('环境温度')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.temperature.toFixed(1)}°C`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);

          Row({ space: 10 }) {
            Column() {
              Text('土壤湿度')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('土壤水分含量')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.soilMoisture.toFixed(0)}%`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);

          Row({ space: 10 }) {
            Column() {
              Text('湿度')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('空气湿度')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.humidity.toFixed(0)}%`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);

          Row({ space: 10 }) {
            Column() {
              Text('CO2浓度')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('二氧化碳浓度')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.co2.toFixed(0)}ppm`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);

          Row({ space: 10 }) {
            Column() {
              Text('光照强度')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('光照强度')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.lightLevel.toFixed(0)}lux`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);

          Row({ space: 10 }) {
            Column() {
              Text('水位')
                .fontSize(16)
                .fontWeight(FontWeight.Medium);
              Text('水箱水位')
                .fontSize(12)
                .fontColor('#888888')
                .margin({ top: 3 });
            }
            .alignItems(HorizontalAlign.Start)
            .align(Alignment.Center);
            Blank();
            Text(`${this.sensorData.waterLevel.toFixed(0)}%`)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .align(Alignment.Center);
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#E8F5E9')
          .borderRadius(10)
          .alignItems(VerticalAlign.Center);
        }
        .width('90%');

        Button('刷新数据')
          .width('90%')
          .height(50)
          .backgroundColor('#2196F3')
          .onClick(() => {
            this.refreshData();
          })
          .margin({ top: 20, bottom: 20 });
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