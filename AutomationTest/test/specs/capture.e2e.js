const { expect } = require('@wdio/globals');
const HomePage = require('../pageobjects/HomePage');
const CapturePage = require('../pageobjects/CapturePage');

describe('Capture Screen (Pindai) - MeatFresh AI', () => {
  it('harus menampilkan standby, tombol MULAI KAMERA, dan tombol galeri', async () => {
    await HomePage.waitForScreenLoaded();
    await HomePage.openPindai();

    await CapturePage.waitForScreenLoaded();
    await expect(CapturePage.headerSubtitle).toBeDisplayed();
    await expect(CapturePage.headerTitle).toBeDisplayed();
    await expect(CapturePage.cameraStandbyText).toBeDisplayed();
    await expect(CapturePage.startCameraButton).toBeDisplayed();
    await expect(CapturePage.galleryCard).toBeDisplayed();
  });
});
