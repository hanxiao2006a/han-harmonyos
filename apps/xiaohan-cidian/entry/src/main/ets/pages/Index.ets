import common from '@ohos.app.ability.common';
import fs from '@ohos.file.fs';
import hilog from '@ohos.hilog';
import webview from '@ohos.web.webview';
import zlib from '@ohos.zlib';

const TAG = 'XiaohanCidian';
const DOMAIN = 0x0000;
// 内嵌网页版本标记：换新版 HTML 时改这里，旧解压缓存会被刷新
const APP_VERSION = 'v53-20261219';

@Entry
@Component
struct Index {
  private controller: webview.WebviewController = new webview.WebviewController();
  @State pageUrl: string = '';
  @State statusText: string = '正在准备词典…';
  @State failed: boolean = false;

  aboutToAppear(): void {
    this.preparePage();
  }

  private async preparePage(): Promise<void> {
    try {
      const context = getContext(this) as common.UIAbilityContext;
      const filesDir = context.filesDir;
      const htmlPath = `${filesDir}/index.html`;
      const versionPath = `${filesDir}/version.txt`;

      let needExtract = true;
      try {
        const versionFile = fs.openSync(versionPath, fs.OpenMode.READ_ONLY);
        const buf = new ArrayBuffer(64);
        const readLen = fs.readSync(versionFile.fd, buf);
        fs.closeSync(versionFile);
        const saved = String.fromCharCode(...new Uint8Array(buf.slice(0, readLen))).trim();
        if (saved === APP_VERSION && fs.accessSync(htmlPath)) {
          needExtract = false;
        }
      } catch (e) {
        needExtract = true;
      }

      if (needExtract) {
        this.statusText = '首次打开，正在解压词典数据…';
        // 从 rawfile 读出 gzip，写入沙箱后解压
        const gzData = await context.resourceManager.getRawFileContent('index.html.gz');
        const gzPath = `${filesDir}/index.html.gz`;
        const gzFile = fs.openSync(gzPath,
          fs.OpenMode.CREATE | fs.OpenMode.TRUNC | fs.OpenMode.WRITE_ONLY);
        fs.writeSync(gzFile.fd, gzData.buffer);
        fs.closeSync(gzFile);

        await zlib.decompressFile(gzPath, htmlPath);

        const versionFile = fs.openSync(versionPath,
          fs.OpenMode.CREATE | fs.OpenMode.TRUNC | fs.OpenMode.WRITE_ONLY);
        fs.writeSync(versionFile.fd, APP_VERSION);
        fs.closeSync(versionFile);
        hilog.info(DOMAIN, TAG, 'Embedded page extracted, version %{public}s', APP_VERSION);
      }

      this.pageUrl = `file://${htmlPath}`;
    } catch (e) {
      hilog.error(DOMAIN, TAG, 'Prepare page failed: %{public}s', JSON.stringify(e));
      this.failed = true;
      this.statusText = '词典数据准备失败，请重开应用再试。';
    }
  }

  onBackPress(): boolean {
    if (this.pageUrl && this.controller.accessBackward()) {
      this.controller.backward();
      return true;
    }
    return false;
  }

  build() {
    Column() {
      if (this.pageUrl) {
        Web({ src: this.pageUrl, controller: this.controller })
          .width('100%')
          .height('100%')
          .javaScriptAccess(true)
          .domStorageAccess(true)
          .databaseAccess(true)
          .fileAccess(true)
          .imageAccess(true)
          .onlineImageAccess(true)
          .mixedMode(MixedMode.All)
          .mediaPlayGestureAccess(false)
          .geolocationAccess(false)
          .zoomAccess(false)
          .onErrorReceive((event) => {
            hilog.error(DOMAIN, TAG, 'Web error: %{public}s %{public}d',
              event?.request.getRequestUrl() ?? '', event?.error.getErrorCode() ?? -1);
          })
      } else {
        Column() {
          if (!this.failed) {
            LoadingProgress()
              .width(48)
              .height(48)
              .color('#3B82F6')
          }
          Text(this.statusText)
            .fontSize(16)
            .fontColor('#333333')
            .margin({ top: 16 })
          if (this.failed) {
            Button('重试')
              .margin({ top: 16 })
              .onClick(() => {
                this.failed = false;
                this.statusText = '正在准备词典…';
                this.preparePage();
              })
          }
        }
        .width('100%')
        .height('100%')
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#F7F9FC')
  }
}
