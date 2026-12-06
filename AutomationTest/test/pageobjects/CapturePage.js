const BasePage = require('./BasePage');

class CapturePage extends BasePage {
  get headerSubtitle() {
    return this.byDescContains(
      'Arahkan kamera ke permukaan daging dengan pencahayaan merata.'
    );
  }

  get headerTitle() {
    return this.byDescContains('AMBIL ATAU PILIH FOTO');
  }

  get cameraStandbyText() {
    return this.byDescContains('Kamera Belum Aktif');
  }

  get startCameraButton() {
    return this.byDescContains('MULAI KAMERA');
  }

  get galleryCard() {
    return this.byDescContains('Unggah foto dari galeri');
  }

  async waitForScreenLoaded() {
    await this.waitForVisible(this.headerSubtitle);
    await this.waitForVisible(this.headerTitle);
    await this.dismissFtueIfPresent();
  }

  async tapStartCamera() {
    await this.waitAndClick(this.startCameraButton);
  }

  async tapGalleryCard() {
    await this.waitAndClick(this.galleryCard);
  }
}

module.exports = new CapturePage();
