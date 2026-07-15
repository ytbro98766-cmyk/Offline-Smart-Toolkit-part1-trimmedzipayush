import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet } from 'react-native';
import { RangeSlider } from '@/components/RangeSlider';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { compressImage, downloadImageWeb } from '@/services/imageProcessing';

export default function CompressScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);
  const [quality, setQuality] = useState(80);

  const process = async () => {
    if (!uri) { setError('Please select an image.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const out = await compressImage(uri, quality);
      setResult(out.uri);
      setSuccess(`Compressed at ${quality}% quality!`);
    } catch { setError('Processing failed.'); }
    finally { setProcessing(false); }
  };

  return (
    <ToolScaffold
      title="Photo Compress"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result!, 'compressed.jpg') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing} hasResult={!!result} errorMessage={error} successMessage={success}
    >
      <ImageUploadWidget onImageSelected={v => { setUri(v); setResult(null); }} currentUri={uri} />

      <RangeSlider
        label="Quality"
        value={quality}
        min={10} max={100} step={10}
        displayValue={`${quality}%`}
        onValueChange={v => { setQuality(Math.round(v)); setResult(null); }}
      />

      <View style={styles.presets}>
        {[20, 40, 60, 80].map(q => {
          const sel = quality === q;
          return (
            <TouchableOpacity key={q}
              style={[styles.preset, {
                borderColor: sel ? colors.primary : colors.border,
                backgroundColor: sel ? colors.primary + '12' : colors.muted,
              }]}
              onPress={() => { setQuality(q); setResult(null); }}>
              <Text style={[styles.presetTxt, { color: sel ? colors.primary : colors.foreground, fontFamily: sel ? 'Inter_600SemiBold' : 'Inter_400Regular' }]}>
                {q}%
              </Text>
            </TouchableOpacity>
          );
        })}
      </View>

      {result && <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  qualityRow: { flexDirection: 'row', justifyContent: 'space-between', alignItems: 'center', marginTop: 20 },
  label: { fontSize: 14 },
  qualityBadge: { paddingHorizontal: 12, paddingVertical: 4, borderRadius: 20 },
  qualityVal: { fontSize: 15 },
  slider: { marginVertical: 8 },
  sliderLabels: { flexDirection: 'row', justifyContent: 'space-between' },
  sliderLbl: { fontSize: 11 },
  presets: { flexDirection: 'row', gap: 8, marginTop: 12 },
  preset: { flex: 1, paddingVertical: 9, borderRadius: 20, borderWidth: 1, alignItems: 'center' },
  presetTxt: { fontSize: 13 },
  resultImg: { width: '100%', height: 200, borderRadius: 12, marginTop: 16 },
});
