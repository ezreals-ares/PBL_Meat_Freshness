const BasePage = require('./BasePage');

class HomePage extends BasePage {
  get appTitle() {
    return this.byDescContains('MEATFRESH AI');
  }

  get heroBanner() {
    return this.byDescContains('CEK KESEGARAN');
  }

  get startCheckButton() {
    return this.byDescContains('MULAI CEK');
  }

  get quickHistoryButton() {
    return this.byDescContains('SEMUA SCAN');
  }

  get quickUploadButton() {
    return this.byDescContains('DARI GALERI');
  }

  get photoGuideCard() {
    return this.byDescContains('Pastikan objek');
  }

  get safetyDisclaimer() {
    return this.byDescContains('Disclaimer Keamanan Pangan');
  }

  async waitForScreenLoaded() {
    await this.waitForVisible(this.appTitle, 20000);
    await this.waitForVisible(this.heroBanner, 20000);
    await this.dismissFtueIfPresent();
  }

  async tapStartCheck() {
    await this.waitAndClick(this.startCheckButton);
  }

  async tapQuickHistory() {
    await this.waitAndClick(this.quickHistoryButton);
  }

  async tapQuickUpload() {
    await this.waitAndClick(this.quickUploadButton);
  }
}

module.exports = new HomePage();
