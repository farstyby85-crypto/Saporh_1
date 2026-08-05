(() => {
  const APK_PATH = "./downloads/sabora.apk";
  const IPA_PATH = "./downloads/sabora.ipa";

  // Optional store links — set when published:
  const TESTFLIGHT_URL = "";
  const APP_STORE_URL = "";

  const isIos = /iPad|iPhone|iPod/.test(navigator.userAgent) ||
    (navigator.platform === "MacIntel" && navigator.maxTouchPoints > 1);

  document.documentElement.dataset.platform = isIos ? "ios" : "other";

  const apkLinks = document.querySelectorAll(
    'a[href="./downloads/sabora.apk"], #download-apk, [data-apk-path]',
  );
  const ipaLinks = document.querySelectorAll(
    'a[href="./downloads/sabora.ipa"], #download-ipa, [data-ipa-path]',
  );

  const probe = (path, key) =>
    fetch(path, { method: "HEAD" })
      .then(async (res) => {
        if (!res.ok) throw new Error(String(res.status));
        // Reject Git LFS pointer / tiny placeholder responses when headers allow.
        const lenHeader = res.headers.get("content-length");
        const len = lenHeader != null ? Number(lenHeader) : NaN;
        const type = (res.headers.get("content-type") || "").toLowerCase();
        if (Number.isFinite(len) && len > 0 && len < 1024 * 1024) {
          throw new Error("too-small");
        }
        if (type.includes("text/plain") || type.includes("text/html")) {
          throw new Error("not-binary");
        }
        document.documentElement.dataset[key] = "true";
        return true;
      })
      .catch(() => {
        document.documentElement.dataset[key] = "false";
        return false;
      });

  const setAndroidOptionalVisibility = (ready) => {
    const block = document.getElementById("android-download-block");
    const status = document.getElementById("apk-status");
    apkLinks.forEach((link) => {
      if (ready) {
        link.hidden = false;
        link.setAttribute("href", APK_PATH);
        link.setAttribute("download", "sabora.apk");
        link.removeAttribute("aria-disabled");
      } else {
        // Android download is optional — hide CTAs when APK is absent.
        link.hidden = true;
        link.removeAttribute("download");
        link.setAttribute("aria-disabled", "true");
      }
    });
    if (block) block.hidden = !ready;
    if (status) {
      status.textContent = ready
        ? "ملف APK جاهز — التحميل اختياري"
        : "تحميل أندرويد اختياري وغير متوفر حالياً";
    }
  };

  // Default: hidden until probe succeeds (optional download).
  setAndroidOptionalVisibility(false);
  probe(APK_PATH, "apkReady").then(setAndroidOptionalVisibility);

  probe(IPA_PATH, "ipaReady").then((ready) => {
    const missingNote = document.getElementById("ipa-missing-note");
    ipaLinks.forEach((link) => {
      link.setAttribute("href", IPA_PATH);
      link.setAttribute("download", "sabora.ipa");
      if (ready) {
        link.hidden = false;
        link.removeAttribute("aria-disabled");
      } else if (link.dataset.fallback === "ios-page") {
        link.setAttribute("href", "./ios-install.html");
        link.removeAttribute("download");
        link.hidden = false;
      } else if (link.id === "download-ipa") {
        link.hidden = true;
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
  }
})();
