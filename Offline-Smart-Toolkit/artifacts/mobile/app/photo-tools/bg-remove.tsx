import React, { useState } from 'react';
import { View, Text, TouchableOpacity, Image, StyleSheet, Platform } from 'react-native';
import { useColors } from '@/hooks/useColors';
import { ToolScaffold } from '@/components/ToolScaffold';
import { ImageUploadWidget } from '@/components/ImageUploadWidget';
import { replaceBackgroundWeb, downloadImageWeb } from '@/services/imageProcessing';

const BG_OPTIONS = [
  { value: 'transparent', label: 'Transparent', r: 0,   g: 0,   b: 0,   a: 0,   preview: '#ffffff00' },
  { value: 'white',       label: 'White',       r: 255, g: 255, b: 255, a: 255, preview: '#FFFFFF' },
  { value: 'blue',        label: 'Blue',        r: 0,   g: 112, b: 192, a: 255, preview: '#0070C0' },
  { value: 'red',         label: 'Red',         r: 220, g: 20,  b: 20,  a: 255, preview: '#DC1414' },
];

export default function BgRemoveScreen() {
  const colors = useColors();
  const [uri, setUri] = useState<string | null>(null);
  const [result, setResult] = useState<string | null>(null);
  const [processing, setProcessing] = useState(false);
  const [bgOption, setBgOption] = useState('transparent');
  const [error, setError] = useState<string | null>(null);
  const [success, setSuccess] = useState<string | null>(null);

  const process = async () => {
    if (!uri) { setError('Please select an image first.'); return; }
    setProcessing(true); setError(null); setSuccess(null); setResult(null);
    try {
      const opt = BG_OPTIONS.find(o => o.value === bgOption)!;
      const out = await replaceBackgroundWeb(uri, opt.r, opt.g, opt.b, opt.a);
      setResult(out);
      setSuccess('Background removed! Tap Download to save.');
    } catch (e: any) {
      setError('Processing failed. Try a different image.');
    } finally {
      setProcessing(false);
    }
  };

  return (
    <ToolScaffold
      title="Background Remove"
      onProcess={process}
      onDownload={result ? () => downloadImageWeb(result, 'bg_removed.png') : undefined}
      onReset={() => { setUri(null); setResult(null); setError(null); setSuccess(null); }}
      processing={processing}
      hasResult={!!result}
      errorMessage={error}
      successMessage={success}
    >
      <ImageUploadWidget
        onImageSelected={v => { setUri(v); setResult(null); }}
        currentUri={uri}
        label="Select photo to remove background"
      />

      <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>
        Output Background
      </Text>
      <View style={styles.optionRow}>
        {BG_OPTIONS.map(opt => {
          const sel = bgOption === opt.value;
          return (
            <TouchableOpacity
              key={opt.value}
              style={[styles.optionBtn, {
                borderColor: sel ? colors.primary : colors.border,
                backgroundColor: sel ? colors.primary + '12' : colors.card,
                borderWidth: sel ? 2 : 1,
              }]}
              onPress={() => { setBgOption(opt.value); setResult(null); }}
              activeOpacity={0.8}
            >
              <View style={[styles.colorDot, {
                backgroundColor: opt.preview,
                borderColor: colors.border,
              }]} />
              <Text style={[styles.optionTxt, {
                color: sel ? colors.primary : colors.foreground,
                fontFamily: sel ? 'Inter_600SemiBold' : 'Inter_400Regular',
              }]}>{opt.label}</Text>
            </TouchableOpacity>
          );
        })}
      </View>

      <View style={[styles.infoCard, { backgroundColor: colors.accent }]}>
        <Text style={[styles.infoTxt, { color: colors.foreground, fontFamily: 'Inter_400Regular' }]}>
          ℹ️ Uses edge-detection on the corner pixels to remove solid-color backgrounds. Best on photos with a plain background.
        </Text>
      </View>

      {result && (
        <View style={styles.resultWrap}>
          <Text style={[styles.label, { color: colors.foreground, fontFamily: 'Inter_600SemiBold' }]}>Result Preview</Text>
          <Image source={{ uri: result }} style={styles.resultImg} resizeMode="contain" />
        </View>
      )}
    </ToolScaffold>
  );
}

const styles = StyleSheet.create({
  label: { fontSize: 14, marginTop: 20, marginBottom: 10 },
  optionRow: { flexDirection: 'row', flexWrap: 'wrap', gap: 8 },
  optionBtn: {
    flexDirection: 'row', alignItems: 'center', gap: 8,
    paddingHorizontal: 14, paddingVertical: 10, borderRadius: 10,
  },
  colorDot: { width: 16, height: 16, borderRadius: 8, borderWidth: 1 },
  optionTxt: { fontSize: 13 },
  infoCard: { marginTop: 16, padding: 12, borderRadius: 10 },
  infoTxt: { fontSize: 12, lineHeight: 18 },
  resultWrap: { marginTop: 16 },
  resultImg: { width: '100%', height: 220, borderRadius: 12, marginTop: 8 },
});
