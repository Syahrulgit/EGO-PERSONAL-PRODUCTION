import type { CapacitorConfig } from '@capacitor/cli';

const remoteUrl = process.env.EGO_ANDROID_REMOTE_URL?.trim();

const config: CapacitorConfig = {
  appId: 'id.egopersonal.ai',
  appName: 'EGO Personal AI',
  webDir: 'dist',
  android: {
    // Keep the Android WebView on HTTPS. No cleartext traffic is allowed.
    allowMixedContent: false,
  },
  server: remoteUrl
    ? {
        // Temporary remote-hosted mode for the first Android smoke-test APK.
        // Remove this environment variable for a bundled-web build.
        url: remoteUrl,
        cleartext: false,
      }
    : undefined,
};

export default config;
