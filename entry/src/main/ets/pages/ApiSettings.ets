import { common } from '@kit.AbilityKit';
import { http } from '@kit.NetworkKit';
import { ApiConfig } from '../common/ApiConfig';

interface HttpHeaderMap {
  'Content-Type': string;
  'Authorization': string;
}

interface TestMessage {
  role: string;
  content: string;
}

interface TestPayload {
  model: string;
  messages: TestMessage[];
  max_tokens: number;
}

interface TestChoice {
  message: TestMessage;
}

interface TestResponse {
  choices: TestChoice[];
}

/**
 * API 设置页：
 * 使用者粘贴自己的 DeepSeek Key → 保存到应用私有 Preferences。
 * 源码与安装包里都不含任何真实密钥。
 */
@Entry
@Component
struct ApiSettings {
  @State keyInput: string = '';
  @State savedMask: string = '';
  @State testing: boolean = false;

  onPageShow(): void {
    this.refresh();
  }

  ctx(): common.UIAbilityContext {
    return this.getUIContext().getHostContext() as common.UIAbilityContext;
  }

  toast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      console.error(`[HeartBox] toast failed: ${JSON.stringify(err)}`);
    }
  }

  refresh(): void {
    ApiConfig.load(this.ctx());
    this.savedMask = ApiConfig.ready() ? ApiConfig.masked() : '';
  }

  save(): void {
    const key: string = this.keyInput.trim();
    if (key.length === 0) {
      this.toast('请先粘贴你的 API Key');
      return;
    }
    if (key.indexOf('sk-') !== 0 || key.length < 20) {
      this.toast('Key 格式不对，应以 sk- 开头');
      return;
    }
    const ok: boolean = ApiConfig.save(this.ctx(), key);
    if (ok) {
      this.keyInput = '';
      this.refresh();
      this.toast('已保存到本机，只有这台设备能看到');
    } else {
      this.toast('保存失败，请重试');
    }
  }

  clearKey(): void {
    ApiConfig.clear(this.ctx());
    this.refresh();
    this.toast('已清除本机密钥');
  }

  /** 用当前密钥真实调用一次 DeepSeek，验证连通性 */
  async test(): Promise<void> {
    if (this.testing) {
      return;
    }
    ApiConfig.load(this.ctx());
    const key: string = ApiConfig.key();
    if (key.length === 0) {
      this.toast('还没有保存密钥，先粘贴并保存');
      return;
    }

    this.testing = true;
    const client: http.HttpRequest = http.createHttp();
    try {
      const payload: TestPayload = {
        model: 'deepseek-chat',
        messages: [{ role: 'user', content: '只回复两个字：连通' }],
        max_tokens: 16
      };
      const header: HttpHeaderMap = {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${key}`
      };
      const resp: http.HttpResponse = await client.request('https://api.deepseek.com/chat/completions', {
        method: http.RequestMethod.POST,
        header: header,
        extraData: JSON.stringify(payload),
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: 15000,
        readTimeout: 30000
      });

      if (resp.responseCode !== 200) {
        this.toast(`连接失败：HTTP ${resp.responseCode}`);
        return;
      }
      const body: string = resp.result as string;
      const data: TestResponse = JSON.parse(body) as TestResponse;
      if (data.choices.length === 0) {
        this.toast('连接成功，但返回内容为空');
        return;
      }
      this.toast(`连通成功：${data.choices[0].message.content.trim()}`);
    } catch (err) {
      console.error(`[HeartBox] api test failed: ${JSON.stringify(err)}`);
      this.toast('网络异常或密钥无效，请检查后重试');
    } finally {
      this.testing = false;
      client.destroy();
    }
  }

  build() {
    Column() {
      Row() {
        Button('‹')
          .width(38)
          .height(38)
          .fontSize(20)
          .fontColor('#FFFFFF')
          .backgroundColor('#26FFFFFF')
          .borderRadius(19)
          .onClick(() => {
            this.getUIContext().getRouter().back();
          })

        Text('API 设置')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .layoutWeight(1)
          .textAlign(TextAlign.Center)

        Blank().width(38)
      }
      .width('100%')
      .padding({ left: 18, right: 18, top: 52, bottom: 10 })
      .alignItems(VerticalAlign.Center)

      Scroll() {
        Column({ space: 14 }) {
          Column({ space: 8 }) {
            Text('当前状态')
              .fontSize(12)
              .fontColor('#B3FFFFFF')
              .width('100%')
            if (this.savedMask.length > 0) {
              Text(`已配置：${this.savedMask}`)
                .fontSize(13)
                .fontColor('#8FE3B0')
                .width('100%')
            } else {
              Text('未配置：在线回复不可用，会使用本地回复')
                .fontSize(13)
                .fontColor('#FFD48A')
                .width('100%')
            }
          }
          .width('100%')
          .padding(16)
          .borderRadius(18)
          .backgroundColor('#1FFFFFFF')
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Column({ space: 10 }) {
            Text('粘贴你的 DeepSeek API Key')
              .fontSize(12)
              .fontColor('#B3FFFFFF')
              .width('100%')

            TextInput({ placeholder: 'sk-xxxxxxxxxxxxxxxx', text: this.keyInput })
              .type(InputType.Password)
              .height(46)
              .fontSize(13)
              .fontColor('#FFFFFF')
              .placeholderColor('#80FFFFFF')
              .backgroundColor('#14FFFFFF')
              .borderRadius(12)
              .border({ width: 1, color: '#33FFFFFF' })
              .onChange((value: string) => {
                this.keyInput = value;
              })

            Row({ space: 10 }) {
              Button('保存到本机')
                .layoutWeight(1)
                .height(42)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .backgroundColor('#6A5ACD')
                .borderRadius(21)
                .onClick(() => {
                  this.save();
                })

              Button(this.testing ? '测试中…' : '测试连接')
                .layoutWeight(1)
                .height(42)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .backgroundColor('#2EFFFFFF')
                .borderRadius(21)
                .enabled(!this.testing)
                .onClick(() => {
                  this.test();
                })
            }
            .width('100%')

            Button('清除本机密钥')
              .width('100%')
              .height(38)
              .fontSize(12)
              .fontColor('#FFB4B4')
              .backgroundColor('#14FFFFFF')
              .borderRadius(19)
              .onClick(() => {
                this.clearKey();
              })
          }
          .width('100%')
          .padding(16)
          .borderRadius(18)
          .backgroundColor('#1FFFFFFF')
          .border({ width: 1, color: '#26FFFFFF' })
          .alignItems(HorizontalAlign.Start)

          Column({ space: 6 }) {
            Text('说明')
              .fontSize(12)
              .fontColor('#B3FFFFFF')
              .width('100%')
            Text('1. 密钥只保存在本机应用私有存储，不会上传到任何服务器，也不会写进安装包。')
              .fontSize(11)
              .lineHeight(18)
              .fontColor('#8CFFFFFF')
              .width('100%')
            Text('2. 每个使用者需要自己去 platform.deepseek.com 申请自己的 Key。')
              .fontSize(11)
              .lineHeight(18)
              .fontColor('#8CFFFFFF')
              .width('100%')
            Text('3. 卸载 App 或点「清除本机密钥」后，密钥即被删除。')
              .fontSize(11)
              .lineHeight(18)
              .fontColor('#8CFFFFFF')
              .width('100%')
          }
          .width('100%')
          .padding(16)
          .borderRadius(18)
          .backgroundColor('#14FFFFFF')
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .padding({ left: 18, right: 18, bottom: 30 })
        .alignItems(HorizontalAlign.Center)
      }
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .align(Alignment.Top)
    }
    .width('100%')
    .height('100%')
    .linearGradient({
      direction: GradientDirection.Bottom,
      colors: [[0xFF1A1B41, 0.0], [0xFF4A3B52, 0.5], [0xFF2D1E3E, 1.0]]
    })
    .alignItems(HorizontalAlign.Center)
  }
}
