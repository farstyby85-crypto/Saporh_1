(() => {
  const APK_PATH = "./downloads/sabora.apk";
  const IPA_PATH = "./downloads/sabora.ipa";

  // Optional store links — set when published:
  const TESTFLIGHT_URL = "";
  const APP_STORE_URL = "";

  const isIos = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
    (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);

  document.documentElement.dataset.platform = isIos ? "ios" : "other";

  document.querySelectorAll(
    'a[href="./downloads/sabora.apk"], #download-apk, [data-apk-path]',
  ).forEach((link) => {
    link.setAttribute("href", APK_PATH);
    link.setAttribute("download", "sabora.apk");
  });

  const ipaLinks = document.querySelectorAll(
    'a[href="./downloads/sabora.ipa"], #download-ipa, [data-ipa-path]',
  );

  const probe = (path, key) =>
    fetch(path, { method: "HEAD" })
      .then((res) => {
        if (!res.ok) throw new Error(String(res.status));
        document.documentElement.dataset[key] = "true";
        return true;
      })
      .catch(() => {
        document.documentElement.dataset[key] = "false";
        return false;
      });

  probe(APK_PATH, "apkReady").then((ok) => {
    if (!ok) console.warn("APK missing at", APK_PATH);
  });

  probe(IPA_PATH, "ipaReady").then((ready) => {
    const missingNote = document.getElementById("ipa-missing-note");
    ipaLinks.forEach((link) => {
      link.setAttribute("href", IPA_PATH);
      link.setAttribute("download", "sabora.ipa");
      if (ready) {
        link.hidden = false;
        link.removeAttribute("aria-disabled");
      } else {
        // Keep visible on landing as guide link when IPA absent.
        if (link.dataset.fallback === "ios-page") {
          link.setAttribute("href", "./ios-install.html");
          link.removeAttribute("download");
          link.hidden = false;
        } else if (link.id === "download-ipa") {
          link.hidden = true;
        }
      }
    });
    if (missingNote) missingNote.hidden = ready;
    const landingIpaStatus = document.getElementById("ipa-status");
    if (landingIpaStatus) {
      landingIpaStatus.textContent = ready
        ? "ملف IPA جاهز للتنزيل المباشر"
        : "ثبّت من Safari الآن · IPA عند توفر بناء Mac";
    }
  });

  const tfBlock = document.getElementById("testflight-block");
  const tfLink = document.getElementById("testflight-link");
  const storeUrl = TESTFLIGHT_URL || APP_STORE_URL;
  if (tfBlock && tfLink && storeUrl) {
    tfBlock.hidden = false;
    tfLink.href = storeUrl;
    tfLink.textContent = TESTFLIGHT_URL ? "افتح TestFlight" : "افتح App Store";
  }

  // Hero: prioritize iOS CTA on iPhone/iPad.
  const iosHero = document.getElementById("download-ios");
  if (iosHero && isIos) {
    iosHero.classList.add("btn--primary");
    iosHero.classList.remove("btn--ghost");
    const apkHero = document.getElementById("download-apk");
    if (apkHero) {
      apkHero.classList.add("btn--ghost");
      apkHero.classList.remove("btn--primary");
    }
  }
})();
