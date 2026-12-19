import BackupExtensionAbility from '@ohos.application.BackupExtensionAbility';
import hilog from '@ohos.hilog';

const TAG = 'XiaohanCidian';
const DOMAIN = 0x0000;

export default class EntryBackupAbility extends BackupExtensionAbility {
  async onBackup(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'onBackup ok');
  }

  async onRestore(): Promise<void> {
    hilog.info(DOMAIN, TAG, 'onRestore ok');
  }
}
