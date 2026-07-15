import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { cropImage, downloadImageWeb } from '@/services/imageProcessing';
import * as ImageManipulator from 'expo-image-manipulator';

const RATIOS = [
  { label: 'Free',     value: 'free',     ratio: null         },
  { label: '1:1',      value: '1:1',      ratio: 1            },
  { label: '4:3',      value: '4:3',      ratio: 4 / 3        },
  { label: '16:9',     value: '16:9',     ratio: 16 / 9       },
  { label: 'Portrait', value: 'portrait', ratio: 3 / 4        },
  { label: 'Passport', value: 'passport', ratio: 413 / 531    },
];

export default function CropScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [ratio, setRatio] = useState(RATIOS[0]);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      // Get image dimensions first
      const info = await ImageManipulator.manipulateAsync(uri, [], { compress: 1, format: ImageManipulator.SaveFormat.JPEG });
      const W = info.width, H = info.height;
      let cropW = W, cropH = H, ox = 0, oy = 0;
      if (ratio.ratio !== null) {
        const r = ratio.ratio;
        if (W / H > r) { cropH = H; cropW = Math.round(H * r); ox = Math.round((W - cropW) / 2); }
        else { cropW = W; cropH = Math.round(W / r); oy = Math.round((H - cropH) / 2); }
      }
      const out = await cropImage(uri, ox, oy, cropW, cropH);
      setResult(out.uri);
      setSuccess(`Cropped to ${out.width}×${out.height}px!`);
    } catch { setError('Crop failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Photo Crop" processLabel="Crop"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'cropped.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />
      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Aspect Ratio</Text>
      <View style={styles.chipRow}>
        {RATIOS.map(r => {
          const sel = ratio.value === r.value;
          return (
            <TouchableOpacity key={r.value}
              style={[styles.chip, { borderColor: sel ? colors.primary : colors.border, backgroundColor: sel ? colors.primary + '12' : colors.card, borderWidth: sel ? 2 : 1 }]}
              onPress={() => { setRatio(r); setResult(null); }}>
              <Text style={[styles.chipTxt, { color: sel ? colors.primary : colors.foreground, fontFamily: sel ? 'Inter_600SemiBold' : 'Inter_400Regular' }]}>{r.label}</Text>
            </TouchableOpacity>
          );
        })}
      </View>
      <View style={[styles.infoBox, { backgroundColor: colors.muted }]}>
        <Text style={[styles.infoTxt, { color: colors.mutedForeground }]}>
          Center-crops the image to the selected ratio. For free-form cropping, select "Free" to keep original dimensions.
        </Text>
      </View>
      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  chipRow: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  chip: { paddingHorizontal: 16, paddingVertical: 9, borderRadius: 20 },
  chipTxt: { fontSize: 13 },
  infoBox: { marginTop: 14, padding: 12, borderRadius: 10 },
  infoTxt: { fontSize: 12, lineHeight: 18 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
