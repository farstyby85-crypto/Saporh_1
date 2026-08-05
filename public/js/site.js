(() => {
  const APK_PATH = "./downloads/sabora.apk";

  const downloadLinks = document.querySelectorAll(
    'a[href="./downloads/sabora.apk"], #download-apk, [data-apk-path]',
  );

  downloadLinks.forEach((link) => {
    link.setAttribute("href", APK_PATH);
    link.setAttribute("download", "sabora.apk");
  });

  // Soft confirm the APK is reachable (helps catch missing public file).
  fetch(APK_PATH, { method: "HEAD" })
    .then((res) => {
      if (!res.ok) throw new Error(String(res.status));
      document.documentElement.dataset.apkReady = "true";
    })
    .catch(() => {
      document.documentElement.dataset.apkReady = "false";
      console.warn("APK missing at", APK_PATH);
    });
})();
