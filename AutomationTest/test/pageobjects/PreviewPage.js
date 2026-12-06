const BasePage = require('./BasePage');

class PreviewPage extends BasePage {
  get appBarTitle() {
    return this.byDescContains('PRATINJAU FOTO');
  }

  get chooseAnotherPhotoButton() {
    return this.byDescContains('PILIH FOTO LAIN');
  }

  get analyzeButton() {
    return this.byDescContains('ANALISIS DAGING');
  }

  async waitForScreenLoaded() {
    await this.waitForVisible(this.appBarTitle);
    await this.waitForVisible(this.analyzeButton);
  }
}

module.exports = new PreviewPage();
