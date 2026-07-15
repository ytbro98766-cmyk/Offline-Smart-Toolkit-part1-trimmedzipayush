import * as ImageManipulator from 'expo-image-manipulator';
import { Platform } from 'react-native';

export type ImageResult = { uri: string; width: number; height: number };

// ── Resize ────────────────────────────────────────────────────────────────────
export async function resizeImage(
  uri: string,
  width: number,
  height: number,
  maintainRatio = true,
): Promise<ImageResult> {
  const actions: ImageManipulator.Action[] = [
    maintainRatio ? { resize: { width } } : { resize: { width, height } },
  ];
  return ImageManipulator.manipulateAsync(uri, actions, {
    compress: 0.9,
    format: ImageManipulator.SaveFormat.JPEG,
  });
}

// ── Compress ──────────────────────────────────────────────────────────────────
export async function compressImage(uri: string, quality: number): Promise<ImageResult> {
  return ImageManipulator.manipulateAsync(uri, [], {
    compress: quality / 100,
    format: ImageManipulator.SaveFormat.JPEG,
  });
}

// ── Rotate ────────────────────────────────────────────────────────────────────
export async function rotateImage(uri: string, degrees: number): Promise<ImageResult> {
  return ImageManipulator.manipulateAsync(
    uri,
    [{ rotate: degrees }],
    { compress: 0.95, format: ImageManipulator.SaveFormat.PNG },
  );
}

// ── Flip ──────────────────────────────────────────────────────────────────────
export async function flipImage(uri: string, direction: 'horizontal' | 'vertical'): Promise<ImageResult> {
  return ImageManipulator.manipulateAsync(
    uri,
    [{ flip: direction === 'horizontal' ? ImageManipulator.FlipType.Horizontal : ImageManipulator.FlipType.Vertical }],
    { compress: 0.95, format: ImageManipulator.SaveFormat.PNG },
  );
}

// ── Crop ──────────────────────────────────────────────────────────────────────
export async function cropImage(
  uri: string,
  originX: number, originY: number,
  width: number, height: number,
): Promise<ImageResult> {
  return ImageManipulator.manipulateAsync(
    uri,
    [{ crop: { originX, originY, width, height } }],
    { compress: 0.95, format: ImageManipulator.SaveFormat.PNG },
  );
}

// ── Convert Format ────────────────────────────────────────────────────────────
export async function convertFormat(
  uri: string,
  format: 'jpeg' | 'png' | 'webp',
  quality = 90,
): Promise<ImageResult> {
  const fmt =
    format === 'png' ? ImageManipulator.SaveFormat.PNG :
    format === 'webp' ? ImageManipulator.SaveFormat.WEBP :
    ImageManipulator.SaveFormat.JPEG;
  return ImageManipulator.manipulateAsync(uri, [], { compress: quality / 100, format: fmt });
}

// ── Passport resize ───────────────────────────────────────────────────────────
export async function makePassportPhoto(
  uri: string,
  widthPx = 413,
  heightPx = 531,
): Promise<ImageResult> {
  return ImageManipulator.manipulateAsync(
    uri,
    [{ resize: { width: widthPx, height: heightPx } }],
    { compress: 0.95, format: ImageManipulator.SaveFormat.JPEG },
  );
}

// ── Download helper (web) ─────────────────────────────────────────────────────
export async function downloadImageWeb(uri: string, filename = 'output.png') {
  if (Platform.OS !== 'web') return;
  const a = document.createElement('a');
  a.href = uri;
  a.download = filename;
  a.click();
}

// ── Canvas-based background replacement (web-only) ────────────────────────────
export async function replaceBackgroundWeb(
  uri: string,
  r: number, g: number, b: number, a: number,
): Promise<string> {
  return new Promise((resolve) => {
    const img = new window.Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => {
      const canvas = document.createElement('canvas');
      canvas.width = img.width;
      canvas.height = img.height;
      const ctx = canvas.getContext('2d')!;
      ctx.drawImage(img, 0, 0);
      const imageData = ctx.getImageData(0, 0, canvas.width, canvas.height);
      const data = imageData.data;

      // Sample corner pixel as background color
      const bgR = data[0], bgG = data[1], bgB = data[2];
      const threshold = 50;

      for (let i = 0; i < data.length; i += 4) {
        const dr = Math.abs(data[i] - bgR);
        const dg = Math.abs(data[i + 1] - bgG);
        const db = Math.abs(data[i + 2] - bgB);
        if (dr + dg + db < threshold * 3) {
          data[i] = r; data[i + 1] = g; data[i + 2] = b; data[i + 3] = a;
        }
      }
      ctx.putImageData(imageData, 0, 0);
      resolve(canvas.toDataURL('image/png'));
    };
    img.src = uri;
  });
}

// ── Canvas-based enhance (web-only) ──────────────────────────────────────────
export async function enhanceImageWeb(
  uri: string,
  brightness = 0,
  contrast = 0,
  saturation = 0,
): Promise<string> {
  return new Promise((resolve) => {
    const img = new window.Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => {
      const canvas = document.createElement('canvas');
      canvas.width = img.width;
      canvas.height = img.height;
      const ctx = canvas.getContext('2d')!;
      const b = 1 + brightness;
      const c = 1 + contrast;
      const s = 1 + saturation;
      ctx.filter = `brightness(${b}) contrast(${c}) saturate(${s})`;
      ctx.drawImage(img, 0, 0);
      resolve(canvas.toDataURL('image/jpeg', 0.92));
    };
    img.src = uri;
  });
}

// ── Canvas watermark (web-only) ───────────────────────────────────────────────
export async function addWatermarkWeb(
  uri: string,
  text: string,
  opacity = 0.5,
): Promise<string> {
  return new Promise((resolve) => {
    const img = new window.Image();
    img.crossOrigin = 'anonymous';
    img.onload = () => {
      const canvas = document.createElement('canvas');
      canvas.width = img.width;
      canvas.height = img.height;
      const ctx = canvas.getContext('2d')!;
      ctx.drawImage(img, 0, 0);
      ctx.globalAlpha = opacity;
      ctx.fillStyle = 'white';
      ctx.font = `bold ${Math.max(24, img.width / 20)}px Arial`;
      ctx.textAlign = 'center';
      ctx.textBaseline = 'middle';
      ctx.fillText(text, img.width / 2, img.height / 2);
      resolve(canvas.toDataURL('image/jpeg', 0.92));
    };
    img.src = uri;
  });
}
